# Bộ sinh mã RISC-V của kplc

Tài liệu này mô tả cách `kplc` (thư mục `kplc-complete/`) dịch KPL sang hợp ngữ **RISC-V RV32IM** chạy trên RARS:
vai trò thanh ghi, frame, cách gọi chương trình con và cất ngữ cảnh, mã cho từng câu lệnh.
Phần cuối đánh giá lệnh giả (`mv`, `li`…) so với lệnh cơ sở, kèm số đo trên RARS.

Mã nguồn: `rvgen.c` / `rvgen.h` (sinh lệnh), `ast.c` / `ast.h` (cây biểu thức, tối ưu, sinh mã từ cây), `parser.c` (dựng cây cho biểu thức, gọi `rvXxx` / `astGenXxx` cho câu lệnh).

## 1. Tổng thể

- **Câu lệnh một lượt, biểu thức qua AST:** parser vừa phân tích cú pháp, vừa kiểm tra ngữ nghĩa.
  - Câu lệnh được sinh mã ngay.
  - Biểu thức được dựng thành cây, sau đó mới sinh mã từ cây (mục 8).
  - Hợp ngữ được ghi vào bộ đệm và chỉ ghi ra file khi dịch xong không có lỗi.
- **Biểu thức nằm trong thanh ghi.** Mỗi hàm sinh mã của biểu thức đẩy *thanh ghi* chứa kết quả lên một "ngăn xếp thanh ghi" tồn tại lúc dịch. Toán tử lấy hai thanh ghi ra, sinh một lệnh (`add t0, t0, t1`) rồi đẩy lại một thanh ghi. Lúc chạy không có ngăn xếp toán hạng nào.
- **Biến nằm trong bộ nhớ**, trong frame của khối khai báo nó, trên stack thật của RISC-V.
- **Bố cục file `.s`:**

  ```asm
  .text
      j    main          # RARS chạy từ lệnh đầu tiên của .text
  # PROCEDURE ...        # các chương trình con, mỗi cái liền một khối
  TEN_n:  ...
  # PROGRAM ...
  main:   ...
      li   a7, 10
      ecall              # kết thúc
  ```

  Chương trình con lồng bên trong được dịch xong *trước* thân của khối bao nó, nên nhãn của mỗi chương trình con được đặt ngay trước thân nó, không cần lệnh nhảy vượt qua.
  Nhãn chương trình con là `TÊN_số` (số thứ tự để không trùng khi hai khối có chương trình con cùng tên); nhãn rẽ nhánh là `L số`.

## 2. Vai trò thanh ghi

| Thanh ghi | Vai trò trong mã kplc | Quy ước chuẩn RISC-V |
|---|---|---|
| `zero` | Hằng 0 làm toán hạng đọc: `bne t0, zero, …`, `sw zero, …`, `mv s11, zero` | Luôn bằng 0 |
| `sp` | Đỉnh stack: chỉ dùng khi cấp frame (khối cần frame, mục 10) hoặc khi cất thanh ghi quanh lời gọi | Giống chuẩn |
| `s0` | **Con trỏ frame (fp)** của khối đang chạy; biến/tham số nằm trong bộ nhớ là `offset(s0)` | Giống chuẩn (`s0/fp`) |
| `ra` | Địa chỉ trả về (`jal ra, …` / `ret`) | Giống chuẩn |
| `a0`–`a6` | Đối số thứ 1–7 | Giống chuẩn (chuẩn có tới `a7`) |
| `a0` | Giá trị trả về của hàm; đối số/kết quả của `ecall` | Giống chuẩn |
| `a7` | Mã dịch vụ `ecall`; **thanh ghi nháp** khi hằng/offset vượt 12 bit | Chuẩn: đối số thứ 8 |
| `t2` | **Static link** truyền cho chương trình con được gọi | Riêng (giống "static chain" của GCC) |
| `t0 t1 t3–t6 s1–s11` | **Bể 17 thanh ghi**: thanh ghi tạm (giá trị trung gian, địa chỉ phần tử mảng, base của frame ngoài) cấp từ đầu bể; tối đa 8 **biến** của khối đang chạy giữ ở cuối bể (`s11` … `s4`, mục 10) | Chuẩn: `s1–s11` do bên được gọi cất |
| `gp`, `tp` | Không dùng | |

Thanh ghi tạm được cấp lần lượt từ đầu bể (`t0`, `t1`, `t3`, …) và trả lại ngay khi dùng xong, nên biểu thức thường chỉ dùng vài thanh ghi `t`.
Thanh ghi `s1`… chỉ được dùng khi có hơn 6 giá trị cùng sống, ví dụ biểu thức lồng sâu hoặc gán đồng thời nhiều biến.
Nếu cần hơn 17 thanh ghi, `kplc` báo `Expression too complex: out of registers.`

## 3. Frame

Mỗi khối (chương trình chính, hàm, thủ tục) **cần frame** (mục 10) thì có một frame. `s0` trỏ vào đầu frame; stack mọc xuống, nên frame nằm từ `s0` đến `s0 + 4·frameSize`.

```
   0(s0)   giá trị trả về (hàm)
   4(s0)   s0 của bên gọi            (dynamic link)
   8(s0)   ra                        (địa chỉ trả về)
  12(s0)   static link               (s0 của khối bao ngoài theo mã nguồn)
  16(s0)…  tham số, rồi biến cục bộ  (offset = 4 × localOffset trong symtab)
```

Bố cục này giống frame của máy ảo cũ (ô 0–3 dành riêng), nên lấy thẳng `localOffset` của bảng ký hiệu rồi nhân 4.
Mảng `ARRAY(.n.) OF T` chiếm `n × kích thước T` word liên tiếp.

**Truy cập biến:**

| Trường hợp | Mã |
|---|---|
| Biến của khối hiện tại | `lw t0, off(s0)` / `sw t0, off(s0)` |
| Biến của khối ngoài *p* tầng | `lw t1, 12(s0)`, rồi `p−1` lần `lw t1, 12(t1)`; sau đó `lw t0, off(t1)` |
| Tham số `VAR` | ô tham số chứa **địa chỉ** biến thật: `lw t1, off(s0)` rồi `lw t0, 0(t1)` |
| Phần tử mảng `A(.i.)(.j.)` | địa chỉ = `s0 + off + i·4·size(A[i]) + j·4·size(A[i][j])`; nhân bằng `slli` nếu là lũy thừa của 2, không thì `li a7, k` + `mul` |
| Giá trị trả về `F := e` (kể cả từ chương trình con lồng trong `F`) | ô `0` của frame của `F`, đi theo static link nếu cần |
| Offset > 2047 (ví dụ example8: mảng 1000 phần tử) | `li a7, off` · `add a7, a7, base` · `lw t0, 0(a7)` |

## 4. Gọi chương trình con và cất ngữ cảnh

### 4.1 Trình tự một lời gọi

```asm
    <tính đối số vào thanh ghi tạm>
    mv   a0, t?            # đối số → a0..a6
    addi sp, sp, -4k       # (1) bên gọi cất k thanh ghi tạm còn đang dùng
    sw   t0, 0(sp)
    ...
    mv   t2, s0            # (2) static link (hoặc lw t2, 12(s0) ... nếu khai báo ở khối ngoài)
    jal  ra, TEN_n         # (3) gọi; ra = địa chỉ quay về
    lw   t0, 0(sp)         # (4) nạp lại thanh ghi tạm
    ...
    addi sp, sp, 4k
    mv   t?, a0            # (5) hàm: lấy giá trị trả về
```

Thân chương trình con:

```asm
TEN_n:
    addi sp, sp, -4F       # cấp frame F word
    sw   s0, 4(sp)         # cất fp của bên gọi
    sw   ra, 8(sp)         # cất địa chỉ trả về
    sw   t2, 12(sp)        # cất static link
    mv   s0, sp            # fp mới
    sw   a0, 16(s0)        # cất tham số vào frame
    ...                    # thân
    lw   a0, 0(s0)         # (hàm) giá trị trả về
    lw   ra, 8(s0)         # khôi phục ra
    addi sp, s0, 4F        # huỷ frame
    lw   s0, 4(s0)         # khôi phục fp của bên gọi
    ret
```

### 4.2 Ngữ cảnh nào được cất, ai cất

| Thành phần ngữ cảnh | Ai cất | Ở đâu |
|---|---|---|
| `ra` (địa chỉ trả về) | Bên được gọi (prologue) | `8(s0)` |
| `s0` của bên gọi (fp) | Bên được gọi | `4(s0)` |
| Static link | Bên gọi tính vào `t2`, bên được gọi cất | `12(s0)` |
| Tham số | Bên được gọi chép từ `a0..a6` vào thanh ghi biến, hoặc vào frame nếu phải nằm trong bộ nhớ | `s4–s11`, hoặc `16(s0)…` |
| Thanh ghi tạm đang giữ giá trị, và thanh ghi biến còn được đọc sau lời gọi | **Bên gọi** | đỉnh stack, ngay trước `jal` |
| `sp` | Tự khôi phục: `addi sp, s0, 4F` | – |
| Biến, giá trị trả về nằm trong bộ nhớ | Nằm sẵn trong frame, không cần cất | – |

Vì sao không giữ tham số trong `a0..`: lời gọi tiếp theo sẽ ghi đè `a0..`. Tham số được chép sang thanh ghi biến; đệ quy vẫn có bản riêng vì bên gọi cất thanh ghi biến còn sống quanh `jal`. Tham số bị chương trình con lồng bên trong truy cập thì phải nằm trong frame, vì nó được đọc qua static link, tức là qua bộ nhớ.

### 4.3 Kiểm tra trên RARS

Test `tests/context.kpl` (nay đã bỏ khỏi bộ test, xem `MO_TA_DU_AN.md` mục 12.2; file còn trong commit `a1d9892`) ép bên gọi giữ nhiều giá trị qua lời gọi:

```pascal
x := 100+(200+(300+(...(1000+DEEP(3) - DEEP(3))...)));   (* 10 giá trị đang chờ khi gọi DEEP *)
```

`DEEP` đệ quy và gọi hàm lồng `LEAF`, cả hai đều tính biểu thức lồng 10 tầng. Trong mã sinh ra, các thanh ghi `s1`–`s7` đều được dùng, và một lời gọi phải cất 11 thanh ghi:

```asm
    li   s5, 3
    mv   a0, s5
    addi sp, sp, -40
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    ...
    sw   s4, 36(sp)
    mv   t2, s0
    jal  ra, DEEP_1
    lw   t0, 0(sp)
    ...
```

(Đoạn mã trên và các con số dưới đây đo trên bản **trước** khi có AST. Sau khi có AST, các hằng trở thành số tức thời (`addi`), nên không còn giá trị nào nằm chờ qua lời gọi: 241 → 123 lệnh, 0 thanh ghi `s*`. Test được giữ để kiểm tra kết quả cho tới khi bỏ khỏi bộ test.)

Kết quả:
- In ra `5500` và `336`, đúng với giá trị tính tay và với máy ảo gốc.
- Chèn thêm `sub a0, sp, s0` + in ra ở cuối `main`, sau 200 vòng lặp với hàng nghìn lời gọi: kết quả `0`, nghĩa là mọi lời gọi trả lại stack đúng bằng phần đã lấy.

Ngoài ra `tests/calls.kpl` kiểm tra gọi hàm giữa biểu thức, chuyền tiếp tham số `VAR`, static link 3 tầng; `example9` kiểm tra gán giá trị trả về cho hàm bao ngoài từ thủ tục lồng trong.

### 4.4 So với quy ước gọi hàm chuẩn của RISC-V

Quy ước chuẩn chia thanh ghi thành hai loại: `t*`/`a*` do **bên gọi** cất nếu cần, còn `s*` do **bên được gọi** cất nếu nó dùng. kplc khác ở chỗ coi cả `s1–s11` là thanh ghi tạm do bên gọi cất.

| | kplc | Quy ước chuẩn |
|---|---|---|
| Cất `s*` | Bên gọi cất nếu đang dùng | Bên được gọi cất nếu sẽ dùng |
| Thường gặp | Biểu thức ngắn chỉ dùng `t0`–`t6` → không cất `s*` nào, prologue gọn | Như nhau khi không dùng `s*` |
| Code C chuẩn gọi vào hàm do kplc sinh | Không an toàn: hàm kplc có thể ghi đè `s1–s11` mà không khôi phục | An toàn |

Với chương trình KPL (chỉ gọi lẫn nhau), cách của kplc đúng và đơn giản: mỗi lời gọi chỉ cất đúng các thanh ghi đang có giá trị cần giữ, không cần biết hàm được gọi dùng những thanh ghi nào.

## 5. Mã cho câu lệnh

| KPL | RISC-V |
|---|---|
| `x := e` | `<e>` vào `t0` · `sw t0, off(s0)` |
| `x1, x2 := e1, e2` | địa chỉ vế trái · `<e1>` vào `t0`, `<e2>` vào `t1` · `sw t0, …x1` · `sw t1, …x2` (tính hết vế phải rồi mới ghi, nên `a, b := b, a` hoán đổi đúng; ghi trái sang phải, vế trái trùng thì vế sau thắng) |
| `SUM e1, …, en` | `<e1>` · `<e2>` · `add` · … |
| `-e` | `<e>` · `neg t0, t0` |
| `a op b` (`+ - * /`) | `add` / `sub` / `mul` / `div` |
| `a ± hằng` (12 bit), `hằng + a` | `addi` |
| `a * 2^k`, `2^k * a` | `slli` |
| `0 - a` | `neg` |
| biểu thức hằng | gấp lúc dịch, `li` một lần |
| `IF c THEN S1 ELSE S2` | `<nhánh khi c sai> Lelse` · S1 · `j Lend` · `Lelse:` S2 · `Lend:` |
| `WHILE c DO S` | `Lbeg:` · `<nhánh khi c sai> Lend` · S · `j Lbeg` · `Lend:` |
| `FOR v := e1 TO e2 DO S` | `v := e1` · `Lbeg:` · `lw v` · `<e2>` · `blt e2, v, Lend` · S · `lw v` · `addi 1` · `sw v` · `j Lbeg` · `Lend:` (địa chỉ `v` tính một lần, `e2` tính lại mỗi vòng như bản máy ảo) |
| `CALL WRITEI(e)` / `WRITEC(e)` | `mv a0, t0` · `li a7, 1` / `11` · `ecall` |
| `CALL WRITELN` | `li a0, 10` · `li a7, 11` · `ecall` |
| `READI` / `READC` | `li a7, 5` / `12` · `ecall` · `mv t0, a0` |

Điều kiện dịch thành **một lệnh rẽ nhánh nhảy khi điều kiện sai**:

| Điều kiện | Lệnh | Điều kiện | Lệnh |
|---|---|---|---|
| `a = b` | `bne a, b, L` | `a >= b` | `blt a, b, L` |
| `a != b` | `beq a, b, L` | `a > b` | `bge b, a, L` |
| `a < b` | `bge a, b, L` | `a <= b` | `blt b, a, L` |

## 6. Lệnh giả có cần thiết không? So sánh với lệnh cơ sở

kplc sinh các lệnh giả (bảng B.7): `mv`, `li`, `neg`, `j`, `ret`. Lệnh giả **không phải lệnh máy**: trình hợp dịch (RARS) thay mỗi lệnh giả bằng một hoặc hai lệnh cơ sở.

| Lệnh giả | Lệnh cơ sở (theo PDF) | RARS thực sự dịch thành |
|---|---|---|
| `mv rd, rs` | `addi rd, rs, 0` | `add rd, x0, rs` |
| `li rd, imm` (−2048..2047) | `addi rd, x0, imm` | giống PDF |
| `li rd, imm` (lớn hơn) | `lui rd, hi` + `addi rd, rd, lo` | giống PDF (2 lệnh) |
| `neg rd, rs` | `sub rd, x0, rs` | giống PDF |
| `j L` | `jal x0, L` | giống PDF |
| `ret` | `jalr x0, ra, 0` | giống PDF |

### 6.1 Đo trên RARS

(Đo trên bản trước khi có AST.) Mình viết một script đổi mọi lệnh giả trong file `.s` sang lệnh cơ sở theo cột 2, rồi dùng RARS để (1) xuất mã máy của đoạn `.text` (`a dump .text HexText`) và (2) đếm số lệnh thực thi (`ic`):

| Chương trình | Dòng lệnh trong `.s` (giả / cơ sở) | Mã máy (word) | Word khác nhau | Lệnh thực thi (giả / cơ sở) |
|---|---|---|---|---|
| calls | 409 / 409 | 409 / 409 | 68 (đều là `mv`) | 6132 / 6132 |
| example8 | 188 / 223 | 223 / 223 | 6 (đều là `mv`) | 1148 / 1148 |
| example3 | 130 / 130 | 130 / 130 | 19 (đều là `mv`) | 2479 / 2479 |

- **Số lệnh máy và số lệnh thực thi bằng nhau tuyệt đối.** Những word khác nhau đều là `mv`: RARS mã hoá nó là `add rd, x0, rs`, còn bản tay theo PDF là `addi rd, rs, 0`. Cả hai đều là một lệnh, tốn một chu kỳ.
- example8 có 188 dòng nhưng 223 lệnh máy vì `li` với hằng lớn (như `li a7, 4004` để truy cập biến sau mảng 1000 phần tử) bung thành `lui` + `addi`. Viết tay bằng lệnh cơ sở cũng phải dùng đúng 2 lệnh đó.

### 6.2 Kết luận

- **Về hiệu năng: lệnh giả không tốn thêm gì.** Chúng chỉ là cách viết tắt; mã máy sinh ra giống hệt (hoặc tương đương 1:1) lệnh cơ sở.
- **Về sự cần thiết:** lệnh giả giúp mã dễ đọc (`mv s0, sp` rõ nghĩa hơn `addi s0, sp, 0`), và `li` tự xử lý hằng 32 bit: tự tách phần cao/thấp, kể cả trường hợp bit 11 của phần thấp bằng 1 phải cộng 1 vào phần cao. Bộ sinh mã vì thế không phải tự làm việc đó. Không dùng lệnh giả thì mã chạy y hệt, chỉ khó đọc hơn.
- **Hiệu năng thật nằm ở chỗ khác:** số lệnh *thực thi*. Bảng dưới là những chỗ mã kplc còn dư. Hai dòng đầu đã được tối ưu nhờ AST (mục 8):

  | Hiện tại | Có thể thay bằng | Tiết kiệm |
  |---|---|---|
  | ~~`li t1, 1` · `sub t0, t0, t1`~~ | `addi t0, t0, -1` (**đã làm**) | 1 lệnh |
  | ~~`li t1, 0` · `bne t0, t1, L`~~ | `bne t0, zero, L` (**đã làm**) | 1 lệnh |
  | `sw t0, 16(s0)` · `lw t0, 16(s0)` (gán rồi đọc ngay) | bỏ `lw` | 1 lệnh truy cập bộ nhớ |
  | `lw t0, …` · `mv a0, t0` | `lw a0, …` | 1 lệnh |
  | Biến luôn nằm trong bộ nhớ | Giữ biến hay dùng trong thanh ghi `s*` | nhiều `lw`/`sw` |

  Những tối ưu này giảm số lệnh thực thi, khác với việc đổi lệnh giả sang lệnh cơ sở (không giảm gì).

## 7. Giới hạn

- Tối đa 7 tham số (`a0`–`a6`; `a7` dành cho `ecall` và làm thanh ghi nháp).
- Tối đa 17 thanh ghi tạm cùng sống. Nhờ Sethi–Ullman, lồng sâu kiểu `1+(2+(…))` chỉ cần 2 thanh ghi. Tối đa 64 biến trong một lệnh gán đồng thời.
- Lệnh rẽ nhánh nhảy được ±4 KiB: thân `IF`/`WHILE`/`FOR` quá dài thì RARS báo lỗi khi assemble.
- Chia cho **biến** bằng 0: RISC-V không báo lỗi, `div` trả về −1 (máy ảo cũ báo `Divide by zero`). Chia cho **hằng** 0 thì báo lỗi lúc dịch (`Division by constant zero.`).
- Chỉ số mảng là hằng `< 0` hoặc `> n` báo lỗi lúc dịch. Chỉ số là biến thì không kiểm tra, giống máy ảo.
- RARS đọc mỗi `READI`/`READC` một dòng; `READC` cần dòng đúng 1 ký tự.
- Code viết theo quy ước chuẩn (ví dụ C) không gọi an toàn vào hàm do kplc sinh (xem 4.4).

## 8. Cây cú pháp cho biểu thức (`ast.c`)

Parser không sinh mã cho biểu thức ngay, mà dựng một cây gồm các nút `N_CONST`, `N_VAR` (kèm chỉ số mảng), `N_NEG`, `N_BIN`, `N_CALL`. Câu lệnh chứa biểu thức gọi `astGenExpr` / `astGenOperand`. Hàm này duyệt cây, sinh lệnh, và đẩy **đúng một thanh ghi** kết quả lên ngăn xếp thanh ghi (mục 1). Nhờ vậy phần câu lệnh và `rvgen` giữ nguyên cách làm cũ.

| Bước | Nội dung |
|---|---|
| Dựng cây | gấp hằng ngay khi tạo nút; bỏ `x + 0`, `x * 1`…; không gấp `x / 0` (báo lỗi lúc dịch) và `INT_MIN / -1` |
| Đánh số | mỗi nút có `need` (Sethi–Ullman) và `hasCall` (cây con có lời gọi hàm) |
| Chọn lệnh | hằng nhỏ thành `addi`; nhân lũy thừa 2 thành `slli`; `0 - x` thành `neg`; hằng 0 khi đọc thành `zero`; chỉ số mảng hằng cộng vào offset; điều kiện hằng bỏ nhánh |
| Thứ tự tính | nhánh có `need` lớn hơn được tính trước (`rvBinary(op, 1)`, hoặc đảo toán tử so sánh). **Chỉ đổi thứ tự khi cả hai nhánh không có lời gọi hàm, hoặc một nhánh là hằng**, để giữ thứ tự trái → phải của máy ảo khi hàm có hiệu ứng phụ (tham số `VAR`, biến ngoài, `READI`) |

Kết quả: `context` 241 → 123 lệnh, `assign` 96 → 70, `sum` 123 → 104, `calls` 409 → 363. Test `deep.kpl` có biểu thức lồng 30 tầng: bản trước báo hết thanh ghi, bản này chỉ dùng `t0`, `t1`. Test `order.kpl` kiểm tra thứ tự tính khi có hiệu ứng phụ.

Mô tả chi tiết kèm ví dụ cây và bảng `need`: `docs/MO_TA_DU_AN.md`, mục 9.

## 9. Peephole khi ghi lệnh (`rvgen.c`)

`rvgen` nhớ vị trí lệnh vừa ghi (`lastInstr`, xoá khi ghi nhãn) và sửa lệnh đó khi lệnh tiếp theo chỉ chuyển giá trị của một thanh ghi tạm sắp được giải phóng:

| Hàm | Trước | Sau |
|---|---|---|
| `moveFromDying` (đối số, WRITEI/WRITEC) | `addi t1, t1, -1` · `mv a0, t1` | `addi a0, t1, -1` |
| `moveFromDying` | `mv t0, a0` · `mv a0, t0` | *(bỏ cả hai)* |
| `readDying` (`rvStore`, `rvBinary`) | `mv t1, a0` · `mul t0, t0, t1` | `mul t0, t0, a0` |

Thêm luật gộp hằng trong `astBin`: `(x ± c1) ± c2` → `x + (c1 ± c2)` (module 2³²). Test: `peep.kpl`. Số lệnh thực thi giảm thêm khoảng 5%.

## 10. Biến trong thanh ghi, frame chỉ khi cần (`rvgen.c`, hai lượt)

Các mẫu mã ở mục 3–5 là cho biến **nằm trong bộ nhớ**. Từ bản này, biến đơn (`INTEGER`/`CHAR`), tham số và giá trị trả về của hàm được giữ trong `s11, s10, …, s4` (tối đa 8 mỗi khối), trừ khi bị chương trình con lồng truy cập hoặc bị truyền làm tham số `VAR`. Khi đó đọc biến không sinh lệnh nào, còn gán biến là `mv` hoặc được ghi thẳng vào thanh ghi đích.

| Khối | Cần frame (và mới dùng `sp`) khi |
|---|---|
| chương trình chính | còn biến phải nằm trong bộ nhớ |
| hàm / thủ tục | còn biến trong bộ nhớ, có chương trình con lồng, có lời gọi (cất `ra`), hoặc truy cập khối ngoài (static link) |

`kplc` dịch hai lượt: lượt 1 tìm biến bị lộ ra ngoài, phạm vi có lời gọi, và ghi chuỗi sự kiện đọc/ghi/gọi/nhãn/nhảy; lượt 2 sinh mã. Quanh mỗi lời gọi, bên gọi chỉ cất thanh ghi biến còn được đọc sau đó.

```asm
# swap.kpl: main không cần frame
main:
    li   s11, 10           # a := 10
    li   s10, 20           # b := 20
    mv   t0, s11           # a, b := b, a
    mv   s11, s10
    mv   s10, t0
```

Số lệnh thực thi giảm thêm 13% (13 test: 10 649 → 9 247). Chi tiết: `RVGEN.md` mục 4.12, `MO_TA_DU_AN.md` mục 9.8. Test: `regvar.kpl`.
