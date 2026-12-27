# `rvgen.h` / `rvgen.c` — bộ sinh hợp ngữ RISC-V

Tài liệu này giải thích `rvgen` dùng để làm gì, nó nằm ở đâu trong trình biên dịch, ý tưởng thiết kế, và từng nhóm hàm làm việc gì. Đọc kèm [AST.md](AST.md) (tầng ngay phía trên `rvgen`) và [SINH_MA_RISCV.md](SINH_MA_RISCV.md) (bảng mẫu mã cho từng cấu trúc KPL).

---

## 1. Vai trò

`rvgen` là **tầng cuối (back-end)** của `kplc`. Đây là phần duy nhất biết đến RISC-V: tên thanh ghi, cú pháp lệnh, frame trên stack, quy ước gọi hàm và mã `ecall` của RARS.

```
reader → scanner → parser ──(câu lệnh)──────────────────────▶ rvgen ──▶ file .s
                     │                                         ▲
                     └──(biểu thức: dựng cây)──▶ ast ──(duyệt cây)─┘
```

Ba nơi gọi `rvgen`:

| Nơi gọi | Gọi gì |
|---|---|
| `main.c` | `rvInit` trước khi dịch; `rvSave` / `rvPrint` (`-dump`) / `rvClean` sau khi dịch |
| `parser.c` | những gì thuộc **câu lệnh**: khung chương trình con (`rvBlockBegin/End`), nhãn và lệnh nhảy của `IF`/`WHILE`/`FOR`, ghi vào biến (`rvStore`, `rvStoreMany`), biến đếm của `FOR` (`rvLoad`, `rvAddImm`) |
| `ast.c` | những gì thuộc **biểu thức**: nạp biến, hằng, phép toán, so sánh, chỉ số mảng, gọi hàm, vào/ra |

Phân công giữa hai tầng:
- `ast` quyết định **sinh cái gì**: gấp hằng, dùng số tức thời, thứ tự tính.
- `rvgen` quyết định **sinh thế nào**: dùng thanh ghi nào, ô nhớ ở đâu, khi nào phải cất thanh ghi, số tức thời vượt 12 bit thì xử lý ra sao.

Vì vậy `rvgen` không bị AST thay thế: cả 32 hàm trong `rvgen.h` đều đang được dùng.

---

## 2. Ý tưởng chính: "ngăn xếp thanh ghi" lúc dịch

Bản gốc của môn học sinh mã cho **máy ảo ngăn xếp**: mọi giá trị trung gian nằm trên stack của máy ảo (`LV` đẩy giá trị, `AD` lấy 2 đẩy 1…).

`rvgen` giữ nguyên **mô hình** đó, nhưng chuyển chiếc stack từ lúc chạy sang **lúc dịch**:
- mỗi lần máy ảo "đẩy" một giá trị, `rvgen` cấp một **thanh ghi tạm** và ghi nhớ nó trên mảng `regStack` (trong bộ nhớ của trình biên dịch, không phải của chương trình đích);
- mỗi lần máy ảo "lấy ra", `rvgen` lấy thanh ghi trên đỉnh `regStack` và dùng tên nó làm toán hạng của lệnh RISC-V.

Kết quả: chương trình RISC-V chạy **không cần stack cho biểu thức**, mọi giá trị trung gian nằm trong thanh ghi. Phía gọi (parser, ast) vẫn nghĩ theo kiểu máy ngăn xếp, rất đơn giản: "đẩy a, đẩy b, cộng".

Ví dụ `x := a + b` (với `a`, `b`, `x` ở frame hiện tại):

| Gọi | `regStack` sau lời gọi | Lệnh sinh ra |
|---|---|---|
| `rvLoad(a)` | `[t0]` | `lw t0, 16(s0)` |
| `rvLoad(b)` | `[t0, t1]` | `lw t1, 20(s0)` |
| `rvBinary(RV_ADD, 0)` | `[t0]` (t1 trả về bể) | `add t0, t0, t1` |
| `rvStore(x)` | `[]` | `sw t0, 24(s0)` |

Bảng đối chiếu với lệnh máy ảo cũ (dùng cho slide):

| Máy ảo | `rvgen` | Lệnh RISC-V tiêu biểu |
|---|---|---|
| `LC n` | `rvPushConst` / `rvPushZero` | `li t0, n` / (dùng thẳng `zero`) |
| `LA` + `LI` | `rvLValueOf` + `rvLoad` | `lw t0, off(s0)` |
| `LA` (tham số VAR) | `rvPushAddress` | `addi t0, s0, off` |
| `ST` | `rvStore` | `sw t0, off(s0)` |
| `AD SB ML DV` | `rvBinary` | `add sub mul div` |
| `NEG` | `rvNeg` | `neg` |
| `EQ…LE` + `FJ` | `rvJumpIfFalse` | **một** lệnh `beq/bne/blt/bge` |
| `J` | `rvJump` | `j L` |
| `INT`, `EP`, `EF` | `rvBlockBegin` / `rvBlockEnd` | prologue / epilogue |
| `CALL` | `rvCall` | `mv a0..`, cất thanh ghi, `jal` |
| `RI RC WRI WRC WLN` | `rvReadI`… | `li a7, n` + `ecall` |

---

## 3. Quy ước thanh ghi và frame

### 3.1 Thanh ghi

| Thanh ghi | Dùng làm |
|---|---|
| `t0 t1 t3–t6 s1–s11` (17 cái) | **bể thanh ghi tạm** cho giá trị biểu thức và địa chỉ |
| `s0` | con trỏ frame (fp) của chương trình con đang chạy |
| `sp` | đỉnh stack thật |
| `ra` | địa chỉ trả về (`jal` ghi vào) |
| `a0–a6` | đối số (tối đa 7); `a0` còn là giá trị trả về |
| `t2` | static link truyền cho chương trình con được gọi |
| `a7` | mã dịch vụ `ecall`, và **thanh ghi nháp** khi số tức thời không vừa 12 bit |
| `zero` | hằng 0, chỉ dùng làm toán hạng đọc |

`t2` và `a7` bị loại khỏi bể vì có vai trò riêng, nên không bao giờ đụng với giá trị đang tính.

### 3.2 Frame

`s0` trỏ vào đầu frame, stack mọc xuống. Offset luôn dương tính từ `s0`:

```
 0(s0)   giá trị trả về (hàm)
 4(s0)   s0 cũ (dynamic link)
 8(s0)   ra
12(s0)   static link (s0 của phạm vi bao ngoài)
16(s0)   tham số, rồi biến cục bộ      offset byte = 4 × localOffset của symtab
```

Bố cục này lấy đúng từ symtab của bản gốc (4 ô đầu frame là `RV, DL, RA, SL`), nên **không phải sửa symtab**: chỉ nhân `localOffset` với 4 để ra byte.

### 3.3 Quy ước gọi riêng của kplc

- **Bên gọi cất mọi thanh ghi tạm đang dùng** (kể cả `s1–s11`) lên stack quanh `jal`, rồi nạp lại.
  Chuẩn ABI RISC-V bắt bên được gọi giữ `s*`. kplc làm khác cho đơn giản: chương trình con không cần biết người gọi đang giữ gì, và chỉ cất đúng những thanh ghi thật sự đang sống.
- Static link qua `t2`, đối số qua `a0..a6`, giá trị trả về qua `a0`.

---

## 4. Các nhóm hàm trong `rvgen.c`

### 4.1 Bộ đệm văn bản (`text`, `append`, `out`, `emit`, `raw`)

Toàn bộ hợp ngữ được ghi vào **một bộ đệm trong bộ nhớ** (`text`, tự nới bằng `realloc`), chỉ ghi ra file khi dịch xong và không có lỗi. Nhờ vậy, khi có lỗi thì không để lại file `.s` dở dang. Bộ đệm cũng cho phép peephole sửa lại lệnh vừa ghi (mục 4.9).

| Hàm | Việc |
|---|---|
| `append(fmt, ap)` | nối chuỗi định dạng vào cuối `text` |
| `emit(fmt, …)` | ghi **một lệnh** (thụt lề 4 dấu cách, xuống dòng) và nhớ vị trí đầu dòng vào `lastInstr` |
| `out(fmt, …)` | ghi nhãn / chú thích / dòng trống; **xoá** `lastInstr` (đặt `-1`) |
| `raw(fmt, …)` | nối chuỗi mà không động tới `lastInstr` (dùng bên trong `emit` và peephole) |

### 4.2 Thanh ghi (`POOL`, `used`, `regStack`, `R`, `allocReg`, `freeReg`, `push`, `pop`)

- `POOL[]`: tên 17 thanh ghi tạm. Thanh ghi được nhắc tới bằng **chỉ số** trong `POOL`; hai giá trị âm đặc biệt: `REG_S0 = -1` (cơ sở là `s0`) và `REG_ZERO = -2` (thanh ghi `zero`).
- `used[i]`: thanh ghi `i` đang giữ một giá trị hay không.
- `allocReg()`: lấy thanh ghi trống **có chỉ số nhỏ nhất**, nên mã sinh ra dùng `t0`, `t1` trước, đọc dễ. Hết thanh ghi thì báo lỗi `Expression too complex: out of registers.` (với AST + Sethi–Ullman gần như không gặp).
- `freeReg(r)`: trả thanh ghi về bể; bỏ qua số âm (`s0`, `zero` không phải trả).
- `push` / `pop`: ngăn xếp thanh ghi lúc dịch (mục 2). `pop` khi rỗng là **lỗi nội bộ**, nghĩa là bug của trình biên dịch.
- `R(r)`: đổi chỉ số ra tên để in vào lệnh.

### 4.3 Số tức thời và ô nhớ xa (`fitsImm12`, `addImm`, `memOp`)

Lệnh `addi`, `lw`, `sw` của RISC-V chỉ chứa được số tức thời 12 bit có dấu (−2048..2047). Frame lớn (example8: mảng 3 chiều, frame > 4 KB) vượt giới hạn này.

- `addImm(rd, rs, imm)`: vừa 12 bit thì `addi`; không thì `li a7, imm` + `add rd, rs, a7`.
- `memOp(op, reg, offset, base)`: vừa thì `lw/sw reg, offset(base)`; không thì tính địa chỉ vào `a7` trước:

```asm
    li   a7, 4028
    add  a7, a7, s0
    sw   zero, 0(a7)
```

Mọi truy cập bộ nhớ và mọi phép cộng hằng đều đi qua hai hàm này, nên giới hạn 12 bit được xử lý **ở một chỗ duy nhất**.

### 4.4 Khởi tạo và ghi file (`rvInit`, `rvSave`, `rvPrint`, `rvClean`)

- `rvInit`: xoá bộ đệm, bộ đếm nhãn, bể thanh ghi; ghi `.text` và `j main` (chương trình con được sinh trước `main`, nên phải nhảy qua chúng).
- `rvSave(file)`: ghi bộ đệm ra file. `rvPrint(f)`: in ra luồng bất kỳ (tuỳ chọn `-dump`). `rvClean`: giải phóng bộ đệm.

### 4.5 Nhãn (`rvNewLabel`, `rvLabel`, `rvJump`, `subLabelName`)

- `rvNewLabel` trả một số mới; `rvLabel(n)` in `Ln:`; `rvJump(n)` in `j Ln`.
- Chương trình con cũng lấy một số từ `rvNewLabel` (lưu vào `codeAddress` của symtab), và nhãn của nó là `TÊN_số` (ví dụ `F_2`). Hậu tố số giúp hai chương trình con cùng tên ở hai phạm vi khác nhau không trùng nhãn.

### 4.6 Khung chương trình con (`rvBlockBegin`, `rvBlockEnd`)

`rvBlockBegin(owner)`:
- **Chương trình chính**: `main:`, cấp frame (`addi sp, sp, -N`), `mv s0, sp`.
- **Hàm / thủ tục**: nhãn, cấp frame, cất `s0` cũ, `ra`, static link (`t2`) vào ô 4/8/12, `mv s0, sp`, rồi cất từng đối số `a0, a1…` vào ô tham số. Quá 7 tham số thì báo lỗi.

`rvBlockEnd(owner)`:
- Kiểm tra `regStack` rỗng và không còn thanh ghi nào bị giữ. Nếu sai thì báo **lỗi nội bộ** (rò thanh ghi). Đây là chốt an toàn: mọi câu lệnh phải trả hết thanh ghi đã mượn.
- Chương trình chính: `li a7, 10` + `ecall` (kết thúc).
- Hàm: nạp giá trị trả về `lw a0, 0(s0)`. Rồi (cả hàm và thủ tục) nạp `ra`, `sp = s0 + N`, nạp `s0` cũ, `ret`.

Ví dụ thực tế (`FUNCTION F(k) : INTEGER; BEGIN F := k * 2 + g END`, `g` là biến của chương trình chính, F lồng trong P):

```asm
F_2:
    addi sp, sp, -20       # frame 5 ô
    sw   s0, 4(sp)         # dynamic link
    sw   ra, 8(sp)
    sw   t2, 12(sp)        # static link do bên gọi đưa qua t2
    mv   s0, sp
    sw   a0, 16(s0)        # tham số k
    lw   t0, 16(s0)        # k
    slli t0, t0, 1         # k * 2  (ast đổi *2 thành slli)
    lw   t1, 12(s0)        # static link → frame của P
    lw   t1, 12(t1)        #             → frame của chương trình chính
    lw   t1, 16(t1)        # g
    add  t0, t0, t1
    sw   t0, 0(s0)         # F := ...
    lw   a0, 0(s0)         # epilogue
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret
```

### 4.7 Ô nhớ: biến, tham số, mảng (`LValue`, `rvLValueOf`, `rvIndex`, `rvLoad`, `rvLoadFree`, `rvStore`, `rvStoreMany`, `rvPushAddress`, `rvFreeLValue`)

**`LValue` = (thanh ghi cơ sở, offset)**: địa chỉ ô nhớ là `base + offset`. Cơ sở là `s0` (`-1`) nếu biến thuộc frame hiện tại, hoặc một thanh ghi tạm đang giữ địa chỉ khác. Nhờ tách riêng offset, ô nhớ thường được truy cập bằng **một** lệnh `lw/sw off(base)`.

| Hàm | Việc |
|---|---|
| `nestedLevel(scope)` | số tầng từ phạm vi hiện tại ra tới `scope` |
| `frameBase(scope)` | cơ sở frame của `scope`: tầng 0 → `s0`; tầng k → cấp thanh ghi, đi theo static link k lần (`lw r, 12(s0)`, `lw r, 12(r)`…) |
| `rvLValueOf(obj, lv)` | ô của biến / tham số / giá trị trả về hàm. **Tham số VAR**: ô tham số chứa *địa chỉ* biến thật, nên nạp địa chỉ đó làm cơ sở mới, offset 0 |
| `rvIndex(lv, size)` | lấy chỉ số trên đỉnh, nhân `4 × size` (`slli` nếu là luỹ thừa 2, không thì `mul`), cộng vào cơ sở. Nếu cơ sở đang là `s0` thì dùng luôn thanh ghi chỉ số làm cơ sở mới (đỡ một thanh ghi) |
| `rvLoad(lv)` | cấp thanh ghi mới, `lw`, đẩy lên. `lv` vẫn dùng được (vòng `FOR` nạp biến đếm nhiều lần) |
| `rvLoadFree(lv)` | như trên, nhưng **nạp đè lên chính thanh ghi cơ sở** (`lw t1, 0(t1)`): tiết kiệm một thanh ghi khi không cần `lv` nữa |
| `rvStore(lv)` | lấy giá trị trên đỉnh, `sw` vào `lv` |
| `rvStoreMany(lvs, n)` | gán đồng thời: n giá trị đã tính xong nằm trong n thanh ghi trên cùng, ghi **trái sang phải** (`x1` trước). Vế trái trùng nhau thì vế sau thắng |
| `rvPushAddress(lv)` | đẩy *địa chỉ* ô nhớ (truyền tham số VAR): `addi r, base, off` |
| `rvFreeLValue(lv)` | trả thanh ghi cơ sở (nếu có) về bể |

Ví dụ trong `PROCEDURE P(VAR v : INTEGER; n : INTEGER)`, câu `a(.n.) := v` với `a` là mảng của chương trình chính:

```asm
    lw   t0, 12(s0)        # frameBase: static link → frame chương trình chính
    lw   t1, 20(s0)        # n
    slli t1, t1, 2         # rvIndex: n × 4
    add  t0, t0, t1        #          cơ sở += n × 4
    lw   t1, 16(s0)        # ô tham số v chứa địa chỉ biến thật
    lw   t1, 0(t1)         # rvLoadFree: nạp giá trị, đè lên thanh ghi địa chỉ
    sw   t1, 20(t0)        # rvStore: offset của a (20) vẫn nằm trong lệnh sw
```

### 4.8 Biểu thức và điều kiện (`rvPushConst`, `rvPushZero`, `rvBinary`, `rvAddImm`, `rvShiftLeft`, `rvNeg`, `rvJumpIfFalse`)

| Hàm | Lệnh | Ghi chú |
|---|---|---|
| `rvPushConst(v)` | `li r, v` | |
| `rvPushZero()` | *(không sinh lệnh)* | đẩy `REG_ZERO`; người dùng tiếp theo đọc thẳng `zero` |
| `rvBinary(op, swapped)` | `add/sub/mul/div` | ghi kết quả vào thanh ghi phía dưới, trả thanh ghi trên đỉnh. `swapped = 1` khi ast tính nhánh phải trước (toán hạng trái nằm trên đỉnh), để `sub`/`div` vẫn đúng thứ tự `trái op phải` |
| `rvAddImm(v)` | `addi r, r, v` | qua `addImm`, nên `v` lớn vẫn đúng |
| `rvShiftLeft(k)` | `slli r, r, k` | nhân với `2^k` |
| `rvNeg()` | `neg r, r` | |
| `rvJumpIfFalse(cmp, L)` | `beq/bne/blt/bge` | lấy 2 giá trị, nhảy tới `L` khi điều kiện **sai** |

`rvJumpIfFalse` gộp so sánh và nhảy thành một lệnh (máy ảo cần 2: `LT` + `FJ`). RISC-V chỉ có `blt` và `bge`, nên `>` và `<=` được viết bằng cách **đảo toán hạng**:

| KPL | Nhảy khi sai |
|---|---|
| `a = b` | `bne a, b` |
| `a != b` | `beq a, b` |
| `a < b` | `bge a, b` |
| `a >= b` | `blt a, b` |
| `a > b` | `bge b, a` |
| `a <= b` | `blt b, a` |

### 4.9 Peephole: sửa lệnh vừa ghi (`lastInstr`, `writesRd`, `moveFromDying`, `readDying`)

Mô hình ngăn xếp thanh ghi để lại nhiều lệnh `mv` thừa ở chỗ giao với quy ước gọi (giá trị phải vào `a0` để truyền đi, kết quả hàm nằm sẵn ở `a0`). Hai hàm sau xoá chúng ngay lúc sinh, không cần lượt tối ưu riêng:

- **`moveFromDying(rd, rs)`**: thay cho `mv rd, rs` khi `rs` là thanh ghi tạm **bị trả về bể ngay sau đó**. Nếu lệnh liền trước ghi vào `rs` (`writesRd` kiểm tra: `lw li mv add sub mul div addi slli neg`) thì đổi đích của lệnh đó thành `rd`:
  ```
  addi t1, t1, -1 ; mv a0, t1      →   addi a0, t1, -1
  mv   t0, a0     ; mv a0, t0      →   (bỏ cả hai)
  ```
  Dùng khi đưa đối số vào `a0..` (`rvCall`) và cho WRITEI/WRITEC.
- **`readDying(r)`**: gọi ngay trước khi đọc `r` lần cuối. Nếu lệnh liền trước là `mv r, X` thì xoá nó và trả về `X`:
  ```
  mv  t1, a0 ; mul t0, t0, t1      →   mul t0, t0, a0
  mv  t1, a0 ; sw  t1, 16(s0)      →   sw  a0, 16(s0)
  ```
  Dùng trong `rvStore` và `rvBinary`.

**Vì sao đúng:**
- chỉ sửa khi thanh ghi tạm được trả về bể ngay tại đó, nên không ai đọc lại giá trị cũ;
- chỉ sửa **lệnh liền trước**, và `lastInstr` bị xoá mỗi khi ghi nhãn: lệnh đứng trước một nhãn có thể không phải lệnh chạy ngay trước (có thể nhảy tới nhãn từ chỗ khác), nên không được đụng tới.

Kết quả: số lệnh thực thi giảm thêm khoảng 5% (`MO_TA_DU_AN.md` mục 9.7).

### 4.10 Gọi chương trình con (`rvCall`)

Thứ tự lệnh:
1. **Đối số**: các đối số nằm trên đỉnh ngăn xếp thanh ghi (đối số cuối trên cùng). Lấy từ cuối về đầu, `moveFromDying("aN", …)`.
2. **Cất thanh ghi tạm còn sống**: những thanh ghi `used` (giá trị đang chờ, ví dụ `x` trong `x + F(y)`): `addi sp, sp, -4k` rồi `sw`.
3. **Static link vào `t2`**: chương trình con khai báo ngay trong phạm vi hiện tại → `mv t2, s0`; khai báo ở ngoài k tầng → đi theo static link k lần.
4. `jal ra, TÊN_n`.
5. Nạp lại các thanh ghi đã cất, trả `sp`.
6. Hàm: cấp thanh ghi, `mv r, a0`, đẩy lên. Lệnh `mv` này thường bị `readDying` xoá ở lệnh dùng tiếp theo.

Ví dụ `v := n + F(n)` trong P (`v` là tham số VAR):

```asm
    lw   t0, 16(s0)        # địa chỉ biến thật của v (LValue)
    lw   t1, 20(s0)        # n (vế trái của +), đang chờ
    lw   a0, 20(s0)        # đối số n, nạp thẳng vào a0 (moveFromDying)
    addi sp, sp, -8        # cất t0, t1 vì chúng đang sống qua lời gọi
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    mv   t2, s0            # F khai báo trong P → static link = s0 của P
    jal  ra, F_2
    lw   t0, 0(sp)
    lw   t1, 4(sp)
    addi sp, sp, 8
    add  t1, t1, a0        # readDying: dùng thẳng a0, không có mv t1, a0
    sw   t1, 0(t0)
```

### 4.11 Vào / ra (`rvWriteI`, `rvWriteC`, `rvWriteLn`, `rvReadI`, `rvReadC`)

Dùng dịch vụ `ecall` của RARS:

| KPL | Dịch vụ | Lệnh |
|---|---|---|
| `WRITEI(e)` | 1 | `mv a0, e` · `li a7, 1` · `ecall` |
| `WRITEC(e)` | 11 | như trên với `a7 = 11` |
| `WRITELN` | 11 | `li a0, 10` (ký tự xuống dòng) · `li a7, 11` · `ecall` |
| `READI` | 5 | `li a7, 5` · `ecall` · kết quả ở `a0` |
| `READC` | 12 | `li a7, 12` · `ecall` · kết quả ở `a0` |

Các hàm này giữ riêng ở `rvgen`, để mã dịch vụ của RARS không lọt lên tầng `ast`.

---

## 5. Bất biến và kiểm tra lỗi

| Bất biến | Ai đảm bảo | Vi phạm thì |
|---|---|---|
| Mỗi biểu thức đẩy đúng 1 thanh ghi | `astGenExpr` | `pop` báo *register stack underflow* |
| Hết câu lệnh, mọi thanh ghi đã trả | parser + ast | `rvBlockEnd` báo *register leaked* |
| Đầu chương trình con, ngăn xếp thanh ghi rỗng | parser | `rvBlockBegin` báo lỗi nội bộ |
| `sp` sau lời gọi bằng `sp` trước | `rvCall` (cất/nạp cân bằng) | test `context.kpl` kiểm tra `sp − s0 = 0` |

Lỗi nội bộ in `kplc: internal error: …` và thoát mã 1: đó là bug của trình biên dịch, không phải lỗi của chương trình KPL.

Lỗi người dùng do `rvgen` báo: *Expression too complex: out of registers* và *Too many parameters (at most 7)*.

---

## 6. Giới hạn đã biết

- Tối đa 7 tham số (`a0–a6`).
- Mọi biến nằm trong bộ nhớ: mỗi lần dùng là một `lw`, mỗi lần gán là một `sw` (chưa cấp phát thanh ghi cho biến).
- Lệnh nhánh chỉ nhảy ±4 KiB: thân `IF`/`WHILE` quá dài thì RARS báo lỗi khi assemble.
- Chia cho biến bằng 0 không báo lỗi (RISC-V trả −1). Chia cho hằng 0 được `parser` bắt lúc dịch.
- Peephole chỉ nhìn **một** lệnh liền trước. Ví dụ `addi t0, s0, 16 ; li a1, 3 ; mv a0, t0` không gộp được vì giữa hai lệnh có `li a1, 3`.
