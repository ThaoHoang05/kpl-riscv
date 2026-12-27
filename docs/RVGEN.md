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
| `main.c` | dịch **hai lượt**: `rvInit` + `rvSetAnalysis(1)` + `compile` (lượt phân tích), rồi `rvInit` + `rvSetAnalysis(0)` + `compile` (lượt sinh mã); sau đó `rvSave` / `rvPrint` (`-dump`) / `rvClean` |
| `parser.c` | những gì thuộc **câu lệnh**: khung chương trình con (`rvBlockBegin/End`), nhãn và lệnh nhảy của `IF`/`WHILE`/`FOR`, ghi vào biến (`rvStore`, `rvStoreMany`), biến đếm của `FOR` (`rvLoad`, `rvAddImm`) |
| `ast.c` | những gì thuộc **biểu thức**: nạp biến, hằng, phép toán, so sánh, chỉ số mảng, gọi hàm, vào/ra |

Phân công giữa hai tầng:
- `ast` quyết định **sinh cái gì**: gấp hằng, dùng số tức thời, thứ tự tính.
- `rvgen` quyết định **sinh thế nào**:
  - biến nằm trong thanh ghi hay bộ nhớ;
  - dùng thanh ghi nào;
  - khối nào cần frame;
  - khi nào phải cất thanh ghi;
  - số tức thời vượt 12 bit thì xử lý ra sao.

Vì vậy `rvgen` không bị AST thay thế: cả 31 hàm trong `rvgen.h` đều đang được dùng.

---

## 2. Ý tưởng chính: "ngăn xếp thanh ghi" lúc dịch

Bản gốc của môn học sinh mã cho **máy ảo ngăn xếp**: mọi giá trị trung gian nằm trên stack của máy ảo (`LV` đẩy giá trị, `AD` lấy 2 đẩy 1…).

`rvgen` giữ nguyên **mô hình** đó, nhưng chuyển chiếc stack từ lúc chạy sang **lúc dịch**:
- mỗi lần máy ảo "đẩy" một giá trị, `rvgen` cấp một **thanh ghi tạm** và ghi nhớ nó trên mảng `regStack` (trong bộ nhớ của trình biên dịch, không phải của chương trình đích);
- mỗi lần máy ảo "lấy ra", `rvgen` lấy thanh ghi trên đỉnh `regStack` và dùng tên nó làm toán hạng của lệnh RISC-V.

Kết quả: chương trình RISC-V chạy **không cần stack cho biểu thức**, mọi giá trị trung gian nằm trong thanh ghi. Phía gọi (parser, ast) vẫn nghĩ theo kiểu máy ngăn xếp, rất đơn giản: "đẩy a, đẩy b, cộng".

Ví dụ `x := a + b`, khi `a`, `b`, `x` nằm trong bộ nhớ (frame hiện tại):

| Gọi | `regStack` sau lời gọi | Lệnh sinh ra |
|---|---|---|
| `rvLoad(a)` | `[t0]` | `lw t0, 16(s0)` |
| `rvLoad(b)` | `[t0, t1]` | `lw t1, 20(s0)` |
| `rvBinary(RV_ADD, 0)` | `[t0]` (t1 trả về bể) | `add t0, t0, t1` |
| `rvStore(x)` | `[]` | `sw t0, 24(s0)` |

Nếu `a`, `b`, `x` được giữ trong thanh ghi (mục 4.12), cùng chuỗi lời gọi đó chỉ sinh **một lệnh**:
- `rvLoad(a)` đẩy thẳng thanh ghi của `a`, không sinh lệnh;
- `rvBinary` ghi kết quả vào thanh ghi tạm;
- peephole đổi đích lệnh đó thành thanh ghi của `x`.

```asm
    add  s9, s11, s10      # x := a + b
```

Bảng đối chiếu với lệnh máy ảo cũ (dùng cho slide):

| Máy ảo | `rvgen` | Lệnh RISC-V tiêu biểu |
|---|---|---|
| `LC n` | `rvPushConst` / `rvPushZero` | `li t0, n` / (dùng thẳng `zero`) |
| `LA` + `LI` | `rvLValueOf` + `rvLoad` | `lw t0, off(s0)`, hoặc không lệnh nào nếu biến nằm trong thanh ghi |
| `LA` (tham số VAR) | `rvPushAddress` | `addi t0, s0, off` |
| `ST` | `rvStore` | `sw t0, off(s0)`, hoặc `mv`/đổi đích lệnh nếu biến nằm trong thanh ghi |
| `AD SB ML DV` | `rvBinary` | `add sub mul div` |
| `NEG` | `rvNeg` | `neg` |
| `EQ…LE` + `FJ` | `rvJumpIfFalse` | **một** lệnh `beq/bne/blt/bge` |
| `J` | `rvJump` | `j L` |
| `INT`, `EP`, `EF` | `rvBlockBegin` / `rvBlockEnd` | prologue / epilogue (chỉ khi khối cần frame) |
| `CALL` | `rvCall` | `mv a0..`, cất thanh ghi còn sống, `jal` |
| `RI RC WRI WRC WLN` | `rvReadI`… | `li a7, n` + `ecall` |

---

## 3. Quy ước thanh ghi và frame

### 3.1 Thanh ghi

| Thanh ghi | Dùng làm |
|---|---|
| `t0 t1 t3–t6 s1–s11` (17 cái) | **bể thanh ghi**: thanh ghi tạm cho giá trị biểu thức và địa chỉ được cấp **từ đầu bể** (`t0`, `t1`, …); tối đa 8 **biến** của khối đang chạy được giữ **ở cuối bể** (`s11`, `s10`, …, `s4`) |
| `s0` | con trỏ frame (fp) của chương trình con đang chạy, nếu nó có frame |
| `sp` | đỉnh stack thật; chỉ bị đụng tới khi cấp frame hoặc khi cất thanh ghi quanh `jal` |
| `ra` | địa chỉ trả về (`jal` ghi vào) |
| `a0–a6` | đối số (tối đa 7); `a0` còn là giá trị trả về |
| `t2` | static link truyền cho chương trình con được gọi |
| `a7` | mã dịch vụ `ecall`, và **thanh ghi nháp** khi số tức thời không vừa 12 bit |
| `zero` | hằng 0, chỉ dùng làm toán hạng đọc |

`t2` và `a7` bị loại khỏi bể vì có vai trò riêng, nên không bao giờ đụng với giá trị đang tính.

### 3.2 Frame (chỉ khi cần)

Khối nào cần frame (mục 4.12) thì `s0` trỏ vào đầu frame, stack mọc xuống. Offset luôn dương tính từ `s0`:

```
 0(s0)   giá trị trả về (hàm)           ← nếu không giữ trong thanh ghi
 4(s0)   s0 cũ (dynamic link)
 8(s0)   ra
12(s0)   static link (s0 của phạm vi bao ngoài)
16(s0)   tham số, rồi biến cục bộ      offset byte = 4 × localOffset của symtab
```

Bố cục này lấy đúng từ symtab của bản gốc (4 ô đầu frame là `RV, DL, RA, SL`), nên **không phải sửa symtab**: chỉ nhân `localOffset` với 4 để ra byte. Biến được giữ trong thanh ghi vẫn có ô trong frame (symtab đã tính sẵn), chỉ là không dùng tới.

### 3.3 Quy ước gọi riêng của kplc

- **Bên gọi cất** những thanh ghi còn cần giữ qua `jal`:
  - mọi thanh ghi tạm đang giữ giá trị;
  - những thanh ghi biến **còn được đọc sau lời gọi** (mục 4.12).

  Chuẩn ABI RISC-V bắt bên được gọi giữ `s*`. kplc làm khác: nhờ vậy **chương trình con lá không phải cất gì, nên không cần frame và không đụng tới `sp`**.
- Static link qua `t2`, đối số qua `a0..a6`, giá trị trả về qua `a0`.

---

## 4. Các nhóm hàm trong `rvgen.c`

### 4.1 Bộ đệm văn bản (`text`, `append`, `out`, `emit`, `raw`)

Toàn bộ hợp ngữ được ghi vào **một bộ đệm trong bộ nhớ** (`text`, tự nới bằng `realloc`), chỉ ghi ra file khi dịch xong và không có lỗi. Nhờ vậy, khi có lỗi thì không để lại file `.s` dở dang. Bộ đệm cũng cho phép peephole sửa lại lệnh vừa ghi (mục 4.9). Kết quả của lượt phân tích cũng chỉ nằm trong bộ đệm này và bị `rvInit` xoá trước lượt 2.

| Hàm | Việc |
|---|---|
| `append(fmt, ap)` | nối chuỗi định dạng vào cuối `text` |
| `emit(fmt, …)` | ghi **một lệnh** (thụt lề 4 dấu cách, xuống dòng) và nhớ vị trí đầu dòng vào `lastInstr` |
| `out(fmt, …)` | ghi nhãn / chú thích / dòng trống; **xoá** `lastInstr` (đặt `-1`) |
| `raw(fmt, …)` | nối chuỗi mà không động tới `lastInstr` (dùng bên trong `emit` và peephole) |

### 4.2 Thanh ghi (`POOL`, `used`, `isVar`, `regStack`, `R`, `isTemp`, `allocReg`, `freeReg`, `destFor`, `push`, `pop`)

- `POOL[]`: tên 17 thanh ghi. Thanh ghi được nhắc tới bằng **chỉ số** trong `POOL`; hai giá trị âm đặc biệt: `REG_S0 = -1` (cơ sở là `s0`) và `REG_ZERO = -2` (thanh ghi `zero`).
- `used[i]`: thanh ghi `i` đang giữ một giá trị. `isVar[i]`, `varObj[i]`: thanh ghi `i` đang giữ biến nào của khối hiện tại.
- `isTemp(r)`: `r` là thanh ghi tạm. Chỉ thanh ghi tạm mới **được ghi đè** và **hết hạn** khi lấy ra khỏi ngăn xếp. Thanh ghi biến, `zero`, `s0` chỉ được đọc.
- `allocReg()`: lấy thanh ghi trống **có chỉ số nhỏ nhất**, nên mã sinh ra dùng `t0`, `t1` trước, đọc dễ. Hết thanh ghi thì báo lỗi `Expression too complex: out of registers.` (với AST + Sethi–Ullman gần như không gặp).
- `freeReg(r)`: trả thanh ghi tạm về bể; bỏ qua thanh ghi biến, `s0`, `zero`.
- `destFor(r)`: thanh ghi đích cho phép toán một ngôi trên `r`: chính `r` nếu là thanh ghi tạm, không thì cấp thanh ghi mới. Không bao giờ ghi đè lên biến khi chỉ đang tính một biểu thức.
- `push` / `pop`: ngăn xếp thanh ghi lúc dịch (mục 2). `regStack` có 64 ô, vì một thanh ghi biến có thể được đẩy nhiều lần (`x + x`). `pop` khi rỗng là **lỗi nội bộ**, nghĩa là bug của trình biên dịch.
- `R(r)`: đổi chỉ số ra tên để in vào lệnh.

### 4.3 Số tức thời và ô nhớ xa (`fitsImm12`, `addImm`, `memOp`)

Lệnh `addi`, `lw`, `sw` của RISC-V chỉ chứa được số tức thời 12 bit có dấu (−2048..2047). Frame lớn (example8: mảng 3 chiều, frame > 4 KB) vượt giới hạn này.

- `addImm(rd, rs, imm)`: vừa 12 bit thì `addi`; không thì `li a7, imm` + `add rd, rs, a7`.
- `memOp(op, reg, offset, base)`: vừa thì `lw/sw reg, offset(base)`; không thì tính địa chỉ vào `a7` trước: `li a7, 4028` · `add a7, a7, s0` · `sw t0, 0(a7)`.

Ví dụ thật trong example8: cấp frame 4 044 byte (`addImm("sp", "sp", -4044)`):

```asm
    li   a7, -4044
    add  sp, sp, a7
```

Mọi truy cập bộ nhớ và mọi phép cộng hằng đều đi qua hai hàm này, nên giới hạn 12 bit được xử lý **ở một chỗ duy nhất**.

### 4.4 Khởi tạo và ghi file (`rvInit`, `rvSetAnalysis`, `rvSave`, `rvPrint`, `rvClean`)

- `rvInit`: xoá bộ đệm, bộ đếm nhãn, bể thanh ghi, vị trí sự kiện; ghi `.text` và `j main` (chương trình con được sinh trước `main`, nên phải nhảy qua chúng). **Không** xoá thông tin phân tích, vì lượt 2 cần nó.
- `rvSetAnalysis(1)`: bắt đầu lượt phân tích (xoá thông tin cũ). `rvSetAnalysis(0)`: lượt sinh mã.
- `rvSave(file)`: ghi bộ đệm ra file. `rvPrint(f)`: in ra luồng bất kỳ (tuỳ chọn `-dump`). `rvClean`: giải phóng bộ đệm và thông tin phân tích.

### 4.5 Nhãn (`rvNewLabel`, `rvLabel`, `rvJump`, `subLabelName`)

- `rvNewLabel` trả một số mới; `rvLabel(n)` in `Ln:`; `rvJump(n)` in `j Ln`. `rvLabel` và `rvJump` còn ghi một sự kiện (mục 4.12) để phân tích biết đâu là vòng lặp.
- Chương trình con cũng lấy một số từ `rvNewLabel` (lưu vào `codeAddress` của symtab), và nhãn của nó là `TÊN_số` (ví dụ `F_2`). Hậu tố số giúp hai chương trình con cùng tên ở hai phạm vi khác nhau không trùng nhãn. Số này cũng là **mã định danh của phạm vi** giữa hai lượt (chương trình chính là 0).

### 4.6 Khung chương trình con (`rvBlockBegin`, `rvBlockEnd`, `placeObject`)

`rvBlockBegin(owner)`:
1. Duyệt các đối tượng của phạm vi (`scope->objList`). Với mỗi biến, tham số và giá trị trả về của hàm, `placeObject` quyết định giữ nó trong thanh ghi hay để trong bộ nhớ (mục 4.12). Đồng thời ghi nhận xem phạm vi có chương trình con lồng hay không.
2. Quyết định `hasFrame` (bảng ở mục 4.12).
3. Sinh mã:
   - **Chương trình chính**: `main:`. Nếu có frame: `addi sp, sp, -N` + `mv s0, sp`.
   - **Hàm / thủ tục**: nhãn. Nếu có frame: cấp frame, cất `s0` cũ, `ra`, static link (`t2`) vào ô 4/8/12, rồi `mv s0, sp`. Sau đó mỗi đối số `a0, a1…` được chép vào thanh ghi biến (`mv s11, a0`) hoặc cất vào ô tham số (`sw a0, 16(s0)`). Quá 7 tham số thì báo lỗi.

`rvBlockEnd(owner)`:
- Kiểm tra `regStack` rỗng và không còn **thanh ghi tạm** nào bị giữ. Nếu sai thì báo **lỗi nội bộ** (rò thanh ghi). Đây là chốt an toàn: mọi câu lệnh phải trả hết thanh ghi đã mượn.
- Chương trình chính: `li a7, 10` + `ecall` (kết thúc).
- Hàm: đưa giá trị trả về vào `a0`: `mv a0, s10` nếu giữ trong thanh ghi, `lw a0, 0(s0)` nếu trong bộ nhớ.
- Nếu có frame: nạp `ra`, `sp = s0 + N`, nạp `s0` cũ. Rồi `ret`.
- Trả các thanh ghi biến về bể.

Ví dụ (`FUNCTION F(k) : INTEGER; BEGIN F := k * 2 + g END`, `g` là biến của chương trình chính, F lồng trong P). F đọc `g` của khối ngoài nên cần frame (để có static link); `k` và giá trị trả về nằm trong thanh ghi:

```asm
F_2:
    addi sp, sp, -20       # frame 5 ô
    sw   s0, 4(sp)         # dynamic link
    sw   ra, 8(sp)
    sw   t2, 12(sp)        # static link do bên gọi đưa qua t2
    mv   s0, sp
    mv   s11, a0           # tham số k giữ trong s11
    slli t0, s11, 1        # k * 2  (ast đổi *2 thành slli)
    lw   t1, 12(s0)        # static link → frame của P
    lw   t1, 12(t1)        #             → frame của chương trình chính
    lw   t1, 16(t1)        # g (nằm trong bộ nhớ vì F đọc nó)
    add  s10, t0, t1       # F := ...  (giá trị trả về giữ trong s10)
    mv   a0, s10           # epilogue
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret
```

Chương trình con lá thì không có frame nào (test `regvar`):

```asm
SQ_1:                      # FUNCTION SQ(n); VAR t; BEGIN t := n * n; SQ := t END
    mv   s11, a0
    mul  s10, s11, s11
    mv   s9, s10
    mv   a0, s9
    ret
```

### 4.7 Ô nhớ: biến, tham số, mảng (`LValue`, `rvLValueOf`, `rvIndex`, `rvLoad`, `rvLoadFree`, `rvStore`, `rvStoreMany`, `rvPushAddress`, `rvFreeLValue`)

**`LValue`** mô tả một chỗ chứa giá trị, ở một trong hai dạng:
- `reg ≥ 0`: biến nằm trong thanh ghi `reg`;
- `reg = -1`: ô nhớ, địa chỉ = `base + offset`. Cơ sở là `s0` (`-1`) nếu biến thuộc frame hiện tại, hoặc một thanh ghi đang giữ địa chỉ khác. Nhờ tách riêng offset, ô nhớ thường được truy cập bằng **một** lệnh `lw/sw off(base)`.

Ngoài ra `obj` trỏ tới đối tượng symtab, dùng cho phân tích (mục 4.12).

| Hàm | Việc |
|---|---|
| `nestedLevel(scope)` | số tầng từ phạm vi hiện tại ra tới `scope` |
| `frameBase(scope)` | cơ sở frame của `scope`: tầng 0 → `s0` (lỗi nội bộ nếu khối không có frame); tầng k → cấp thanh ghi, đi theo static link k lần (`lw r, 12(s0)`, `lw r, 12(r)`…) |
| `rvLValueOf(obj, lv)` | chỗ của biến / tham số / giá trị trả về hàm. Nếu `obj` có thanh ghi: `lv.reg = thanh ghi`. **Tham số VAR**: ô tham số chứa *địa chỉ* biến thật, nên địa chỉ đó (từ thanh ghi biến, hoặc `lw` từ frame) làm cơ sở, offset 0. Truy cập từ phạm vi lồng thì ghi nhận "bị lộ ra ngoài" |
| `rvIndex(lv, size)` | lấy chỉ số trên đỉnh, nhân `4 × size` (`slli` nếu là luỹ thừa 2, không thì `mul`) vào một thanh ghi tạm, rồi cộng vào cơ sở |
| `rvLoad(lv)` | đẩy giá trị: biến trong thanh ghi → đẩy thẳng thanh ghi đó (**không sinh lệnh**); ô nhớ → cấp thanh ghi, `lw`. `lv` vẫn dùng được (vòng `FOR` nạp biến đếm nhiều lần) |
| `rvLoadFree(lv)` | như trên, nhưng với ô nhớ có cơ sở là thanh ghi tạm thì **nạp đè lên chính thanh ghi cơ sở** (`lw t1, 0(t1)`) để tiết kiệm một thanh ghi |
| `rvStore(lv)` | lấy giá trị trên đỉnh rồi ghi: vào thanh ghi biến (`mv`, hoặc peephole đổi đích lệnh vừa tính), hoặc `sw` vào ô nhớ |
| `rvStoreMany(lvs, n)` | gán đồng thời: n giá trị đã tính xong, ghi **trái sang phải** (`x1` trước). Giá trị nào là thanh ghi của một biến mà phép ghi trước sẽ đè lên thì được chép ra thanh ghi tạm trước. Vế trái trùng nhau thì vế sau thắng |
| `rvPushAddress(lv)` | đẩy *địa chỉ* ô nhớ (truyền tham số VAR): `addi r, base, off`. Biến bị lấy địa chỉ được ghi nhận "bị lộ ra ngoài" |
| `rvFreeLValue(lv)` | trả thanh ghi cơ sở (nếu là thanh ghi tạm) về bể |

Ví dụ trong `PROCEDURE P(VAR v : INTEGER; n : INTEGER)`, câu `a(.n.) := v` với `a` là mảng của chương trình chính. `v` (địa chỉ) nằm trong `s11`, `n` nằm trong `s10`:

```asm
    lw   t0, 12(s0)        # frameBase: static link → frame chương trình chính
    slli t1, s10, 2        # rvIndex: n × 4 (đọc thẳng s10, ghi vào thanh ghi tạm)
    add  t0, t0, t1        #          cơ sở += n × 4
    lw   t1, 0(s11)        # đọc v: s11 giữ địa chỉ biến thật
    sw   t1, 20(t0)        # rvStore: offset của a (20) vẫn nằm trong lệnh sw
```

### 4.8 Biểu thức và điều kiện (`rvPushConst`, `rvPushZero`, `rvBinary`, `rvAddImm`, `rvShiftLeft`, `rvNeg`, `rvJumpIfFalse`)

| Hàm | Lệnh | Ghi chú |
|---|---|---|
| `rvPushConst(v)` | `li r, v` | |
| `rvPushZero()` | *(không sinh lệnh)* | đẩy `REG_ZERO`; người dùng tiếp theo đọc thẳng `zero` |
| `rvBinary(op, swapped)` | `add/sub/mul/div` | kết quả ghi vào **một thanh ghi tạm trong hai toán hạng** (cấp mới nếu cả hai đều là biến). `swapped = 1` khi ast tính nhánh phải trước (toán hạng trái nằm trên đỉnh), để `sub`/`div` vẫn đúng thứ tự `trái op phải` |
| `rvAddImm(v)` | `addi d, r, v` | `d = destFor(r)`; qua `addImm`, nên `v` lớn vẫn đúng |
| `rvShiftLeft(k)` | `slli d, r, k` | nhân với `2^k` |
| `rvNeg()` | `neg d, r` | |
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

### 4.9 Peephole: sửa lệnh vừa ghi (`lastInstr`, `writesRd`, `moveFromDying`, `readDying`, `moveValue`)

Mô hình ngăn xếp thanh ghi để lại nhiều lệnh `mv` thừa ở chỗ giao với quy ước gọi (giá trị phải vào `a0` để truyền đi, kết quả hàm nằm sẵn ở `a0`) và với biến trong thanh ghi. Các hàm sau xoá chúng ngay lúc sinh, không cần lượt tối ưu riêng:

- **`moveFromDying(rd, rs)`**: thay cho `mv rd, rs` khi `rs` là thanh ghi tạm **bị trả về bể ngay sau đó**. Nếu lệnh liền trước ghi vào `rs` (`writesRd` kiểm tra: `lw li mv add sub mul div addi slli neg`) thì đổi đích của lệnh đó thành `rd`:
  ```
  addi t1, s11, -1 ; mv a0, t1     →   addi a0, s11, -1
  addi t0, s11, 1  ; mv s11, t0    →   addi s11, s11, 1      (i := i + 1, i trong thanh ghi)
  mv   t0, a0      ; mv a0, t0     →   (bỏ cả hai)
  ```
- **`moveValue(rd, r)`**: chép giá trị `r` vào `rd`. Dùng `moveFromDying` nếu `r` là thanh ghi tạm, `mv` thường nếu `r` là biến hoặc `zero`, và không sinh gì nếu `rd` chính là `r`. Dùng khi đưa đối số vào `a0..`, cho WRITEI/WRITEC, và khi gán vào biến trong thanh ghi.
- **`readDying(r)`**: gọi ngay trước khi đọc thanh ghi tạm `r` lần cuối. Nếu lệnh liền trước là `mv r, X` thì xoá nó và trả về `X`:
  ```
  mv  t1, a0 ; mul t0, t0, t1      →   mul t0, t0, a0
  mv  t1, a0 ; sw  t1, 16(s0)      →   sw  a0, 16(s0)
  ```
  Dùng trong `rvStore` và `rvBinary`.

**Vì sao đúng:**
- chỉ sửa khi thanh ghi tạm được trả về bể ngay tại đó, nên không ai đọc lại giá trị cũ;
- chỉ sửa **lệnh liền trước**, và `lastInstr` bị xoá mỗi khi ghi nhãn: lệnh đứng trước một nhãn có thể không phải lệnh chạy ngay trước (có thể nhảy tới nhãn từ chỗ khác), nên không được đụng tới.

### 4.10 Gọi chương trình con (`rvCall`)

Thứ tự lệnh:
1. **Đối số**: các đối số nằm trên đỉnh ngăn xếp thanh ghi (đối số cuối trên cùng). Lấy từ cuối về đầu, `moveValue("aN", …)`.
2. **Cất thanh ghi còn sống** (`addi sp, sp, -4k` rồi `sw`):
   - mọi thanh ghi tạm đang giữ giá trị (ví dụ kết quả `x + y` trong `(x + y) * F(z)`);
   - thanh ghi biến đang nằm trên ngăn xếp thanh ghi (ví dụ `x` trong `x - F(y)`);
   - thanh ghi biến mà `liveAfter` cho biết còn được đọc sau lời gọi (mục 4.12).
3. **Static link vào `t2`**: chương trình con khai báo ngay trong phạm vi hiện tại → `mv t2, s0`; khai báo ở ngoài k tầng → đi theo static link k lần.
4. `jal ra, TÊN_n`.
5. Nạp lại các thanh ghi đã cất, trả `sp`.
6. Hàm: cấp thanh ghi, `mv r, a0`, đẩy lên. Lệnh `mv` này thường bị peephole xoá ở lệnh dùng tiếp theo.

Ví dụ `v := n + F(n)` trong P (`v` là tham số VAR, địa chỉ trong `s11`; `n` trong `s10`):

```asm
    mv   a0, s10           # đối số n
    addi sp, sp, -8        # cất s10 (n đang nằm trên ngăn xếp thanh ghi, chờ phép +)
    sw   s10, 0(sp)        #   và s11 (địa chỉ v, còn dùng để ghi sau lời gọi)
    sw   s11, 4(sp)
    mv   t2, s0            # F khai báo trong P → static link = s0 của P
    jal  ra, F_2
    lw   s10, 0(sp)
    lw   s11, 4(sp)
    addi sp, sp, 8
    add  t0, s10, a0       # readDying: dùng thẳng a0, không có mv t1, a0
    sw   t0, 0(s11)        # ghi qua địa chỉ v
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

Các hàm này giữ riêng ở `rvgen`, để mã dịch vụ của RARS không lọt lên tầng `ast`. `ecall` không phải lời gọi chương trình con: không cần cất thanh ghi, không cần frame.

### 4.12 Biến trong thanh ghi, frame chỉ khi cần: dịch hai lượt

**Vấn đề.** Muốn giữ biến `x` trong thanh ghi, phải chắc chắn không ai cần *địa chỉ* của nó:
- chương trình con lồng bên trong đọc biến của khối ngoài qua static link, tức là qua bộ nhớ;
- tham số `VAR` cần địa chỉ biến thật.

Parser dịch một lượt, nên lúc gặp `x` ở câu lệnh đầu tiên, nó chưa biết câu lệnh sau có truyền `x` làm tham số `VAR` hay không.

**Giải pháp: dịch hai lượt** (`main.c` gọi `compile` hai lần). `analysing = 1` ở lượt 1: `rvgen` sinh mã như cũ (mọi biến trong bộ nhớ, khối nào cũng có frame), rồi bỏ đi. Trong lúc đó nó ghi lại ba loại thông tin:

| Thông tin | Ghi ở đâu | Dùng để |
|---|---|---|
| biến **bị lộ ra ngoài** (`escapes`, khoá = mã phạm vi + tên; `""` là giá trị trả về) | `rvLValueOf` (truy cập từ phạm vi lồng), `rvPushAddress` (truyền `VAR`) | biến đó phải nằm trong bộ nhớ |
| cờ của phạm vi (`scopeFlags`): `FLAG_CALLS` (có `jal`), `FLAG_OUTER` (truy cập phạm vi ngoài) | `rvCall`, `frameBase` | quyết định cần frame |
| **chuỗi sự kiện** (`events`): `READ x`, `WRITE x`, `CALL`, `LABEL n`, `JUMP n`, `BLOCKEND` | `rvLoad`, `rvLoadFree`, `rvStore`, `rvPushAddress`, `rvCall`, `rvLabel`, `rvJump`, `rvJumpIfFalse`, `rvBlockEnd` | biết thanh ghi biến nào còn sống sau một lời gọi |

Lượt 2 gọi `rvgen` theo **đúng cùng thứ tự** (parser và ast không đổi gì giữa hai lượt), nên `event()` chỉ cần đếm lại vị trí (`evPos`). Nó còn kiểm tra loại sự kiện khớp với lượt 1; nếu lệch thì báo lỗi nội bộ *pass 1 and pass 2 differ*. Mã phạm vi là số hiệu nhãn `codeAddress`, giống nhau ở hai lượt.

**Giữ biến nào trong thanh ghi** (`placeObject`, gọi trong `rvBlockBegin`):
- biến đơn (`INTEGER`/`CHAR`), tham số (tham số `VAR`: giữ *địa chỉ* trong thanh ghi), giá trị trả về của hàm;
- không bị lộ ra ngoài;
- tối đa 8 cái mỗi khối, lấy `s11, s10, …, s4`. Thanh ghi tạm cấp từ đầu bể nên hai loại không đụng nhau trừ khi biểu thức quá phức tạp.

**Khối nào cần frame** (`hasFrame`):

| Khối | Cần frame khi |
|---|---|
| chương trình chính | còn biến phải nằm trong bộ nhớ (mảng, biến bị lộ ra ngoài, quá 8 biến) |
| hàm / thủ tục | như trên, **hoặc** có chương trình con lồng bên trong (chúng cần static link trỏ vào frame này), **hoặc** `FLAG_CALLS` (phải cất `ra`), **hoặc** `FLAG_OUTER` (static link nằm ở `12(s0)`) |

Kết quả: `swap.kpl` và `main` của example2 không cấp frame; hàm lá như `SQ` không đụng tới `sp`.

**Chỉ cất biến còn sống** (`liveAfter(p, obj)`, gọi trong `rvCall` với `p` là vị trí sự kiện `CALL`). Hàm dò chuỗi sự kiện phía sau `p`, tới hết khối:
1. Gặp `READ obj` → **sống**, phải cất.
2. Gặp `WRITE obj` khi **chưa qua nhãn hay lệnh nhảy nào** → **chết**: trên mọi đường đi, biến bị ghi đè trước khi được đọc. Ví dụ `F := N * F(N-1)`, `x := SQ(i)`.
3. Hết khối mà không thấy đọc → xét các vòng lặp chứa `p`: với mỗi `JUMP n` phía sau `p` nhảy ngược về `LABEL n` nằm trước `p`, nếu có `READ obj` trong đoạn `[nhãn, p)` → **sống** (vòng sau quay lại đọc).
4. Còn lại → **chết**, không cất.

Ghi qua tham số `VAR` (`v := …`) được tính là **đọc** thanh ghi địa chỉ chứ không phải ghi đè nó. Epilogue của hàm được tính là một lần đọc giá trị trả về.

Đây là phân tích **thận trọng**: nó chỉ bỏ cất khi chắc chắn biến đã chết. Khi không chắc (ví dụ ghi trong một nhánh `IF`), nó cất.

**Gán đồng thời.** Với `a, b := b, a`, giá trị thứ hai là thanh ghi của `a`, mà phép ghi thứ nhất (`a := b`) sẽ đè lên nó. `rvStoreMany` chép giá trị đó ra thanh ghi tạm trước:

```asm
    mv   t0, s11           # chép a cũ
    mv   s11, s10          # a := b
    mv   s10, t0           # b := a cũ
```

**Hiệu quả:** số lệnh thực thi của 13 test (như `MO_TA_DU_AN.md` 12.2) giảm từ 10 649 xuống 9 247 (−13%). example8 (biến đếm của 3 vòng lặp lồng) giảm 69%. Không test nào chậm đi. Bảng đầy đủ: `MO_TA_DU_AN.md` mục 9.8.

---

## 5. Bất biến và kiểm tra lỗi

| Bất biến | Ai đảm bảo | Vi phạm thì |
|---|---|---|
| Mỗi biểu thức đẩy đúng 1 thanh ghi | `astGenExpr` | `pop` báo *register stack underflow* |
| Hết câu lệnh, mọi thanh ghi tạm đã trả | parser + ast | `rvBlockEnd` báo *register leaked* |
| Đầu chương trình con, ngăn xếp thanh ghi rỗng | parser | `rvBlockBegin` báo lỗi nội bộ |
| Khối không frame không truy cập frame của chính nó | phân tích lượt 1 | `frameBase` báo *frame access in a block without frame* |
| Không lấy địa chỉ biến trong thanh ghi | phân tích lượt 1 | `rvPushAddress` báo lỗi nội bộ |
| Hai lượt gọi `rvgen` cùng thứ tự | parser + ast không phụ thuộc lượt | `event` báo *pass 1 and pass 2 differ* |
| `sp` sau lời gọi bằng `sp` trước | `rvCall` (cất/nạp cân bằng) | đã kiểm tra trên RARS bằng `sub a0, sp, s0` ở cuối chương trình (SINH_MA_RISCV.md mục 4.3) |

Lỗi nội bộ in `kplc: internal error: …` và thoát mã 1: đó là bug của trình biên dịch, không phải lỗi của chương trình KPL.

Lỗi người dùng do `rvgen` báo: *Expression too complex: out of registers* và *Too many parameters (at most 7)*. Lỗi được báo ngay ở lượt 1, nên chỉ in một lần.

---

## 6. Giới hạn đã biết

- Tối đa 7 tham số (`a0–a6`).
- Mảng, biến bị chương trình con lồng truy cập, biến bị truyền `VAR`, và biến thứ 9 trở đi của một khối vẫn nằm trong bộ nhớ.
- Không lan truyền bản sao: `t := n * n; SQ := t` sinh `mv s9, s10` và `mv a0, s9` thừa.
- Khối không có frame vẫn sinh `mv t2, s0` khi gọi chương trình con (giá trị `s0` không được dùng tới).
- Phân tích "còn sống" chỉ nhìn theo thứ tự văn bản và vòng lặp. Biến bị ghi trong cả hai nhánh `IF` sau lời gọi vẫn bị coi là còn sống, nên vẫn được cất.
- Lệnh nhánh chỉ nhảy ±4 KiB: thân `IF`/`WHILE` quá dài thì RARS báo lỗi khi assemble.
- Chia cho biến bằng 0 không báo lỗi (RISC-V trả −1). Chia cho hằng 0 được `parser` bắt lúc dịch.
- Peephole chỉ nhìn **một** lệnh liền trước.
