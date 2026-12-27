# Mô tả dự án: Trình biên dịch KPL sinh mã RISC-V

> Tài liệu nguồn để làm slide báo cáo môn **Chương trình dịch**. Mỗi mục lớn (`##`) tương ứng với một hoặc vài slide. Mục 0 gợi ý dàn slide; các mục sau là nội dung chi tiết, bảng, sơ đồ và ví dụ mã để chép vào slide.
>
> Số liệu lấy từ mã nguồn và kết quả `make test` gần nhất trong repo (ngày 27/12/2026, sau khi thêm AST cho biểu thức).

---

## 0. Dàn slide gợi ý (~23 slide)

| # | Slide | Lấy nội dung từ mục |
|---|---|---|
| 1 | Trang bìa: tên đề tài, thành viên, giảng viên | – |
| 2 | Đặt vấn đề và mục tiêu | 1 |
| 3 | Ngôn ngữ KPL | 2 |
| 4 | Kiến trúc tổng thể của trình biên dịch | 3 |
| 5 | Phân tích từ vựng | 4 |
| 6 | Phân tích cú pháp (đệ quy xuống) | 5 |
| 7 | Bảng ký hiệu và phân tích ngữ nghĩa | 6 |
| 8 | Kiến trúc đích RISC-V RV32IM, RARS | 7 |
| 9 | Ý tưởng sinh mã: biểu thức trong thanh ghi | 8.1–8.2 |
| 10 | Vai trò các thanh ghi | 8.3 |
| 11 | Frame và truy cập biến | 8.4–8.5 |
| 12 | Gọi chương trình con, cất ngữ cảnh | 8.6 |
| 13 | Câu lệnh điều khiển (IF/WHILE/FOR) | 8.7 |
| 14 | Ví dụ đầy đủ: giai thừa (KPL → RISC-V) | 8.9 |
| 15 | Cây cú pháp (AST) cho biểu thức: vì sao, cấu trúc nút | 9.1–9.2 |
| 16 | Tối ưu trên cây: gấp hằng, số tức thời | 9.3 |
| 17 | Sethi–Ullman và quy tắc giữ thứ tự tính | 9.4–9.5 |
| 18 | Kết quả của AST (trước / sau) | 9.6 |
| 19 | Mở rộng 1: gán đồng thời `x, y := e1, e2` | 10.1 |
| 20 | Mở rộng 2: biểu thức `SUM` | 10.2 |
| 21 | Kiểm thử tự động bằng RARS | 11 |
| 22 | So sánh với máy ảo: số lệnh tĩnh và số lệnh thực thi; lệnh giả có làm chậm không | 12.1–12.2, 13 |
| 23 | Giới hạn, hướng phát triển, demo, kết luận | 14, 15, 16 |

---|---|---|
| 1 | Trang bìa: tên đề tài, thành viên, giảng viên | – |
| 2 | Đặt vấn đề và mục tiêu | 1 |
| 3 | Ngôn ngữ KPL | 2 |
| 4 | Kiến trúc tổng thể của trình biên dịch | 3 |
| 5 | Phân tích từ vựng | 4 |
| 6 | Phân tích cú pháp (đệ quy xuống) | 5 |
| 7 | Bảng ký hiệu và phân tích ngữ nghĩa | 6 |
| 8 | Kiến trúc đích RISC-V RV32IM, RARS | 7 |
| 9 | Ý tưởng sinh mã: biểu thức trong thanh ghi | 8.1–8.2 |
| 10 | Vai trò các thanh ghi | 8.3 |
| 11 | Frame và truy cập biến | 8.4–8.5 |
| 12 | Gọi chương trình con, cất ngữ cảnh | 8.6 |
| 13 | Câu lệnh điều khiển (IF/WHILE/FOR) | 8.7 |
| 14 | Ví dụ đầy đủ: giai thừa (KPL → RISC-V) | 8.9 |
| 15 | Mở rộng 1: gán đồng thời `x, y := e1, e2` | 9.1 |
| 16 | Mở rộng 2: biểu thức `SUM` | 9.2 |
| 17 | Kiểm thử tự động bằng RARS | 10 |
| 18 | So sánh với bản máy ảo ngăn xếp cũ | 11 |
| 19 | Lệnh giả có làm chậm không? (đo trên RARS) | 12 |
| 20 | Giới hạn và hướng phát triển | 13 |
| 21 | Demo và kết luận | 14, 15 |

---

## 1. Đặt vấn đề và mục tiêu

**Bối cảnh**
- Môn học cung cấp sẵn trình biên dịch **KPL** (Kid's Programming Language, một ngôn ngữ giống Pascal) viết bằng C, mã gốc của HEDSPI – ĐHBK Hà Nội (2008).
- Bản gốc sinh mã cho một **máy ảo ngăn xếp** tự định nghĩa (30 lệnh như `LA`, `LV`, `ST`, `CALL`…), chạy bằng chương trình `kplrun`. Mã đó không chạy được trên bất kỳ CPU thật nào.
- Ở các bài trước (bài 5), nhóm đã thêm **gán đồng thời** và **`SUM`** vào bản máy ảo này. Trong tài liệu, "máy ảo gốc" là **bản máy ảo đó của nhóm** (đã có hai mở rộng), dùng để tạo đáp án test.

**Mục tiêu đề tài**
1. Thay bộ sinh mã máy ảo bằng bộ sinh mã **hợp ngữ RISC-V RV32IM** thật (file `.s`).
2. Chạy kết quả trên trình mô phỏng **RARS**. RARS assemble file `.s` ra mã máy 32 bit, xem được ở tab *Text Segment*.
3. Chỉ dùng các lệnh có trong tài liệu *RISC-V Instruction Set Summary* của môn học: RV32I, `mul`/`div`, lệnh giả và `ecall`.
4. Giữ hai mở rộng nhóm đã thêm ở bản máy ảo (**gán đồng thời**, **`SUM`**) và sinh mã RISC-V cho chúng; gán đồng thời đổi sang ghi từ trái sang phải.
5. Kiểm thử tự động: kết quả chạy trên RARS phải **giống hệt** kết quả của máy ảo gốc, trừ test `dup` (vế trái trùng, xem mục 10.1).

**Kết quả đạt được**
- `kplc` dịch toàn bộ ngôn ngữ KPL sang RISC-V, gồm đệ quy, chương trình con lồng nhau, tham số `VAR` và mảng nhiều chiều.
- **Biểu thức được dựng thành cây cú pháp (AST)** rồi mới sinh mã: gấp hằng, dùng số tức thời, đánh số Sethi–Ullman. Biểu thức lồng 30 tầng chỉ dùng 2 thanh ghi; trước đây bị báo hết thanh ghi.
- **17/17 chương trình test chạy đúng trên RARS**: 8 ví dụ của môn học và 9 test tự viết.
- Build không có cảnh báo (`gcc -Wall`).

---

## 2. Ngôn ngữ KPL

**Cấu trúc chương trình**

```pascal
PROGRAM Tên;
CONST  ...;          (* hằng số nguyên / ký tự *)
TYPE   ...;          (* đặt tên kiểu, ví dụ mảng *)
VAR    ...;          (* biến *)
FUNCTION / PROCEDURE ...;   (* chương trình con, lồng nhau được *)
BEGIN
  câu lệnh; ...
END.
```

**Thành phần ngôn ngữ**

| Nhóm | Nội dung |
|---|---|
| Kiểu dữ liệu | `INTEGER`, `CHAR`, `ARRAY(. n .) OF T` (mảng nhiều chiều) |
| Câu lệnh | gán `:=`, `CALL`, `BEGIN…END`, `IF…THEN…ELSE`, `WHILE…DO`, `FOR…TO…DO` |
| Biểu thức | `+ - * /`, dấu trừ một ngôi, so sánh `= != < <= > >=` |
| Chương trình con | `FUNCTION` (trả về giá trị qua tên hàm: `F := …`), `PROCEDURE`; tham số trị và tham số `VAR` (tham chiếu); lồng nhau nhiều tầng |
| Vào/ra có sẵn | `READI`, `READC` (hàm); `WRITEI`, `WRITEC`, `WRITELN` (thủ tục) |
| **Mở rộng (đề tài thêm)** | gán đồng thời `x, y := e1, e2`; biểu thức `SUM e1, …, en` |

**Ví dụ** (`tests/example2.kpl`, giai thừa đệ quy):

```pascal
Program Example2;
Var n : Integer;
Function F(n : Integer) : Integer;
  Begin
    If n = 0 Then F := 1 Else F := N * F (N - 1);
  End;
Begin
  For n := 1 To 7 Do
    Begin
      Call WriteLn;
      Call WriteI( F(n));
    End;
End.
```

---

## 3. Kiến trúc tổng thể

**Câu lệnh dịch một lượt, biểu thức đi qua cây cú pháp.** Parser đọc token và kiểm tra ngữ nghĩa ngay. Với **câu lệnh** (gán, IF, WHILE, FOR, CALL), parser sinh mã ngay. Với **biểu thức**, parser dựng một **cây cú pháp (AST)** nhỏ; khi xong câu lệnh, bộ sinh mã duyệt cây để sinh lệnh rồi giải phóng cây (mục 9).

```
  file .kpl
     │
     ▼
 ┌──────────────┐   ký tự    ┌──────────────┐   token   ┌───────────────────────────┐
 │ reader.c     │ ─────────▶ │ scanner.c    │ ────────▶ │ parser.c                  │
 │ charcode.c   │            │ token.c      │           │ (đệ quy xuống)            │
 └──────────────┘            └──────────────┘           │  ├─ symtab.c, semantics.c │
                                                        │  │  (bảng ký hiệu, kiểu)  │
                                                        │  ├─ ast.c                 │
                                                        │  │  (cây biểu thức)       │
                                                        │  └─ rvgen.c               │
                                                        │     (sinh hợp ngữ RISC-V) │
                                                        └─────────────┬─────────────┘
                                                                      │ bộ đệm văn bản
                                                                      ▼
                                                        file .s ──▶ RARS: assemble → mã máy → chạy
```

**Các module** (số dòng mã C tính cả file `.h`)

| Giai đoạn | File | Số dòng | Thay đổi so với bản gốc |
|---|---|---:|---|
| Đọc ký tự | `reader.c`, `charcode.c` | ~150 | giữ nguyên |
| Phân tích từ vựng | `scanner.c`, `token.c` | ~460 | thêm từ khoá `SUM` |
| Phân tích cú pháp | `parser.c` | ~970 | **viết lại phần sinh mã**: câu lệnh gọi `rvgen`, biểu thức dựng AST |
| Bảng ký hiệu, ngữ nghĩa | `symtab.c`, `semantics.c` | ~750 | bỏ phụ thuộc máy ảo |
| Báo lỗi | `error.c` | ~120 | thêm 5 mã lỗi |
| **Cây biểu thức** | **`ast.c`, `ast.h`** | **~420** | **module mới**: dựng cây, gấp hằng, Sethi–Ullman, sinh mã từ cây |
| **Sinh mã RISC-V** | **`rvgen.c`, `rvgen.h`** | **~580** | **module mới** |
| Chương trình chính | `main.c` | 71 | ghi file `.s`, tuỳ chọn `-dump` |
| Build và test | `Makefile` | 52 | `make test`, `make run` gọi RARS |

Các file của bản máy ảo (`codegen.c`, `instructions.c`, `interpreter/`) vẫn giữ trên đĩa để đối chiếu, nhưng không còn được build.

**Cách dùng**

```
make                                   # build kplc
./kplc tests/example2.kpl out.s        # dịch
./kplc tests/example2.kpl out.s -dump  # dịch và in hợp ngữ ra màn hình
make run F=tests/example2.kpl          # dịch và chạy bằng RARS
make test                              # chạy toàn bộ test
```

Khi chương trình nguồn có lỗi, `kplc` in `dòng-cột:thông báo` và **không tạo file `.s`**, vì mã chỉ được ghi ra file khi đã dịch xong.

---

## 4. Phân tích từ vựng (scanner)

- Đọc từng ký tự, phân loại bằng bảng `charcode`, rồi ghép thành **token**:
  - định danh (`TK_IDENT`), số (`TK_NUMBER`), hằng ký tự (`TK_CHAR`);
  - từ khoá (`KW_…`);
  - ký hiệu (`SB_…`): `:=`, `(.`, `.)`, `<=`, `!=`…
- Bỏ qua khoảng trắng và chú thích `(* … *)`. Báo lỗi khi chú thích không đóng, định danh quá dài, hoặc hằng ký tự sai.
- **Từ khoá** (21): `PROGRAM CONST TYPE VAR INTEGER CHAR ARRAY OF FUNCTION PROCEDURE BEGIN END CALL IF THEN ELSE WHILE DO FOR TO` và **`SUM`** (mới thêm).
- Parser dùng **1 token nhìn trước** (`lookAhead`) để chọn nhánh, tức là văn phạm LL(1).

---

## 5. Phân tích cú pháp (parser đệ quy xuống)

Mỗi ký hiệu không kết thúc của văn phạm KPL là một hàm C:

| Hàm | Phân tích |
|---|---|
| `compileProgram`, `compileBlock` | chương trình, khối (CONST → TYPE → VAR → chương trình con → BEGIN…END) |
| `compileFuncDecl`, `compileProcDecl`, `compileParams` | khai báo chương trình con, tham số |
| `compileStatement` | chọn loại câu lệnh theo token nhìn trước |
| `compileAssignSt`, `compileCallSt`, `compileIfSt`, `compileWhileSt`, `compileForSt` | từng loại câu lệnh |
| `compileCondition` | điều kiện `e1 op e2` |
| `compileExpression` → `compileTerm` → `compileFactor` | biểu thức theo độ ưu tiên: `+ -` < `* /` < thừa số |
| `compileLValue`, `compileIndexes` | vế trái phép gán, chỉ số mảng |

**Văn phạm phần biểu thức** (rút gọn):

```
Expression ::= [+|-] Term { (+|-) Term }
Term       ::= Factor { (*|/) Factor }
Factor     ::= number | char | ident | ident(.Expr.)… | ident(Args)
             | ( Expression ) | SUM Expression {, Expression}
```

**Điểm then chốt:** dịch theo cú pháp (syntax-directed translation), ngay trong các hàm này.
- Hàm **câu lệnh** sinh mã ngay. Ví dụ, `compileWhileSt` đặt nhãn, dịch điều kiện, dịch thân, rồi sinh `j`.
- Hàm **biểu thức** trả về một nút cây. Ví dụ, `compileTerm2` phân tích xong `a * b` thì tạo nút `astBin(RV_MUL, a, b)`, chưa sinh lệnh nào. Câu lệnh chứa biểu thức đó mới gọi `astGenExpr` để sinh mã từ cây.

---

## 6. Bảng ký hiệu và phân tích ngữ nghĩa

**Bảng ký hiệu (`symtab.c`)**
- Mỗi khối (chương trình, hàm, thủ tục) có một **Scope**, gồm danh sách đối tượng, con trỏ `outer` trỏ tới khối bao ngoài, và `frameSize`.
- Đối tượng: hằng, kiểu, biến, tham số, hàm, thủ tục. Mỗi biến/tham số có `localOffset`, là vị trí của nó trong frame. Bộ sinh mã nhân `localOffset` với 4 để ra offset byte.
- Hàm/thủ tục có sẵn: `READI READC WRITEI WRITEC WRITELN`.

**Kiểm tra ngữ nghĩa (`semantics.c`)**
- Định danh phải được khai báo, và không được khai báo trùng trong cùng một khối.
- Kiểm tra kiểu: hai vế phép gán cùng kiểu; phép toán số học chỉ áp dụng cho `INTEGER`; chỉ số mảng phải là số nguyên; đối số khớp với tham số về số lượng và kiểu.
- Tham số `VAR` chỉ nhận **vế trái** (biến, phần tử mảng), không nhận biểu thức.

**Mã lỗi mới thêm** (`error.h`/`error.c`)

| Mã lỗi | Thông báo | Khi nào |
|---|---|---|
| `ERR_OUT_OF_REGISTERS` | Expression too complex: out of registers. | biểu thức cần hơn 17 thanh ghi tạm cùng lúc |
| `ERR_TOO_MANY_PARAMETERS` | Too many parameters (at most 7). | chương trình con có hơn 7 tham số |
| `ERR_TOO_MANY_LVALUES` | Too many variables in one assignment. | gán đồng thời hơn 64 biến |
| `ERR_DIVISION_BY_ZERO` | Division by constant zero. | chia cho hằng 0, kể cả sau khi gấp hằng: `x / (3 - 3)` |
| `ERR_INDEX_OUT_OF_RANGE` | Constant array index out of range. | chỉ số mảng là hằng `< 0` hoặc `> n` với mảng `ARRAY(.n.)` |

Với chỉ số mảng, bài mẫu của môn học dùng cả `0..n−1` (example8) lẫn `1..n` (example4), nên chỉ những chỉ số hằng **chắc chắn sai** mới bị báo lỗi.

---

## 7. Kiến trúc đích: RISC-V RV32IM và RARS

- **RISC-V** là kiến trúc tập lệnh mở theo kiểu RISC:
  - mọi lệnh dài 32 bit;
  - chỉ `lw`/`sw` được truy cập bộ nhớ, mọi phép tính làm trên thanh ghi;
  - có 32 thanh ghi `x0`–`x31` (tên ABI: `zero ra sp s0 a0 t0`…).
- **RV32I** là tập lệnh số nguyên cơ bản, **M** bổ sung nhân/chia. KPL chỉ có số nguyên và ký tự nên RV32IM là đủ.
- **6 định dạng lệnh** R/I/S/B/U/J. Các trường `rd`, `rs1`, `rs2` luôn nằm cùng vị trí, giúp phần cứng giải mã đơn giản.
- **Ràng buộc quan trọng với bộ sinh mã:**
  - Số tức thời chỉ có **12 bit** (−2048…2047) với `addi`, `lw`, `sw`.
  - Lệnh rẽ nhánh nhảy được **±4 KiB**; `jal` nhảy được ±1 MiB.
  - RV32I **không có** `bgt`/`ble` là lệnh máy (chúng chỉ là lệnh giả), nên phải đảo toán hạng của `blt`/`bge`.
- **RARS** (RISC-V Assembler and Runtime Simulator) assemble file `.s`, hiển thị mã máy và chạy được cả từ dòng lệnh. Vào/ra dùng `ecall`:

| `a7` | Dịch vụ | Dùng cho |
|---|---|---|
| 1 | in số nguyên `a0` | `WRITEI` |
| 11 | in ký tự `a0` | `WRITEC`, `WRITELN` (ký tự 10) |
| 5 | đọc số nguyên vào `a0` | `READI` |
| 12 | đọc ký tự vào `a0` | `READC` |
| 10 | kết thúc chương trình | cuối `main` |

**Các lệnh kplc sinh ra:**
- Lệnh cơ sở: `add sub mul div addi slli lw sw beq bne blt bge jal ecall`.
- Lệnh giả: `li mv neg j ret`.

---

## 8. Thiết kế bộ sinh mã (`rvgen.c`)

### 8.1 So sánh hai mô hình máy

| | Máy ảo ngăn xếp (cũ) | RISC-V (mới) |
|---|---|---|
| Toán hạng | luôn trên đỉnh stack lúc chạy | trong thanh ghi |
| `a + b` | `LV a` · `LV b` · `AD` | `lw t0,a` · `lw t1,b` · `add t0,t0,t1` |
| Địa chỉ | chỉ số trong mảng `stack[]` | địa chỉ byte thật |
| Gọi hàm | `CALL p, q` tự dựng frame | `jal ra, F` + prologue/epilogue tự sinh |
| Vào/ra | lệnh riêng `WRI`, `WRC`… | `ecall` |

### 8.2 Ý tưởng chính: "ngăn xếp thanh ghi" lúc dịch

Parser gốc được viết cho máy ngăn xếp: mỗi biểu thức "đẩy" kết quả lên stack. Đề tài **giữ nguyên tư duy đó, nhưng chuyển ngăn xếp từ lúc chạy sang lúc dịch**:
- Mỗi hàm sinh mã biểu thức cấp một thanh ghi tạm, sinh lệnh tính giá trị vào thanh ghi đó, rồi **đẩy số hiệu thanh ghi** lên một ngăn xếp trong bộ nhớ của trình biên dịch (`regStack`).
- Toán tử lấy 2 thanh ghi ra, sinh **một lệnh** RISC-V, trả lại thanh ghi thứ hai và đẩy thanh ghi kết quả lên.
- Khi chạy chương trình, **không còn ngăn xếp toán hạng nào**: mọi giá trị trung gian đều nằm trong thanh ghi.

Ví dụ: `x := (a + b) * c` (giả sử các biến nằm trong bộ nhớ; biến đơn giữ trong thanh ghi thì không cần `lw`/`sw`, xem mục 9.8)

| Bước dịch | Lệnh sinh ra | Ngăn xếp thanh ghi (lúc dịch) |
|---|---|---|
| đọc `a` | `lw t0, 16(s0)` | `[t0]` |
| đọc `b` | `lw t1, 20(s0)` | `[t0, t1]` |
| `+` | `add t0, t0, t1` (trả `t1`) | `[t0]` |
| đọc `c` | `lw t1, 24(s0)` | `[t0, t1]` |
| `*` | `mul t0, t0, t1` | `[t0]` |
| gán `x` | `sw t0, 28(s0)` (trả `t0`) | `[]` |

**Tự kiểm tra:** khi kết thúc mỗi khối, `rvBlockEnd` kiểm tra ngăn xếp thanh ghi rỗng và không thanh ghi nào bị "rò". Nếu có, trình biên dịch dừng với lỗi nội bộ. Nhờ vậy, lỗi trong bộ sinh mã bị phát hiện ngay khi dịch, không phải đợi đến lúc chạy.

### 8.3 Vai trò các thanh ghi

| Thanh ghi | Vai trò trong mã kplc |
|---|---|
| `sp` | đỉnh stack; **chỉ dùng khi cần**: cấp frame (nếu khối cần frame) hoặc cất thanh ghi quanh lời gọi (mục 9.8) |
| `s0` (fp) | con trỏ frame của khối đang chạy; biến nằm trong bộ nhớ là `offset(s0)` |
| `ra` | địa chỉ trả về (`jal ra, …` / `ret`) |
| `a0`–`a6` | 7 đối số; `a0` cũng là giá trị trả về và đối số của `ecall` |
| `a7` | mã dịch vụ `ecall`; thanh ghi nháp khi hằng hoặc offset vượt 12 bit |
| `t2` | **static link** truyền cho chương trình con được gọi |
| `t0 t1 t3–t6 s1–s11` | **bể 17 thanh ghi**: thanh ghi tạm cấp từ đầu bể (thường chỉ dùng vài thanh ghi `t`); tối đa 8 biến đơn của khối đang chạy được giữ ở cuối bể, `s11, s10, …, s4` (mục 9.8) |

### 8.4 Frame (bản ghi hoạt động)

Mỗi lần gọi một khối **cần frame** (mục 9.8), một frame được cấp trên **stack thật** (stack mọc xuống). `s0` trỏ vào đầu frame:

```
            ┌───────────────────────────┐ ◀── s0 (= sp sau prologue)
   0(s0)    │ giá trị trả về (hàm)       │
   4(s0)    │ s0 của bên gọi (dyn. link) │
   8(s0)    │ ra (địa chỉ trả về)        │
  12(s0)    │ static link                │  s0 của khối bao ngoài theo mã nguồn
  16(s0)    │ tham số 1, 2, …            │
     …      │ biến cục bộ, mảng          │  offset = 4 × localOffset (symtab)
            └───────────────────────────┘ ◀── s0 + 4 × frameSize
```

Bố cục 4 ô đầu giống frame của máy ảo cũ, nên **dùng lại được nguyên offset mà bảng ký hiệu đã tính**. Chỉ cần nhân 4 để đổi từ word sang byte.

### 8.5 Truy cập biến (LValue = thanh ghi cơ sở + offset)

| Trường hợp | Mã sinh ra |
|---|---|
| Biến của khối hiện tại | `lw t0, 16(s0)` |
| Biến của khối ngoài *p* tầng | `lw t1, 12(s0)` rồi `p−1` lần `lw t1, 12(t1)` (đi theo static link), sau đó `lw t0, off(t1)` |
| Tham số `VAR` | ô tham số chứa **địa chỉ**: `lw t1, off(s0)` rồi `lw t0, 0(t1)` |
| Phần tử mảng `A(.i.)` | địa chỉ = cơ sở + `i × 4 × kích thước phần tử`; nhân bằng `slli` nếu kích thước là lũy thừa của 2, nếu không thì `li a7, k` + `mul` |
| Offset > 2047 (mảng lớn, example8) | `li a7, off` · `add a7, a7, s0` · `lw t0, 0(a7)` |

### 8.6 Gọi chương trình con và cất ngữ cảnh

**Bên gọi:**

```asm
    mv   a0, t?            # đối số → a0..a6
    addi sp, sp, -4k       # cất k thanh ghi tạm đang giữ giá trị
    sw   t0, 0(sp)
    mv   t2, s0            # static link (hoặc đi theo static link nếu hàm khai báo ở khối ngoài)
    jal  ra, F_1           # gọi
    lw   t0, 0(sp)         # nạp lại thanh ghi tạm
    addi sp, sp, 4k
    mv   t?, a0            # (hàm) lấy kết quả
```

**Bên được gọi:**

```asm
F_1:
    addi sp, sp, -4F       # cấp frame F word
    sw   s0, 4(sp)         # dynamic link
    sw   ra, 8(sp)         # địa chỉ trả về
    sw   t2, 12(sp)        # static link
    mv   s0, sp
    sw   a0, 16(s0)        # cất tham số vào frame
    ...                    # thân
    lw   a0, 0(s0)         # (hàm) giá trị trả về
    lw   ra, 8(s0)
    addi sp, s0, 4F        # huỷ frame
    lw   s0, 4(s0)
    ret
```

**Ai cất cái gì**

| Ngữ cảnh | Ai cất | Ở đâu |
|---|---|---|
| `ra`, `s0` cũ, static link | bên được gọi | `8(s0)`, `4(s0)`, `12(s0)` |
| Tham số | bên được gọi chép từ `a0..a6` | thanh ghi biến `s4–s11`, hoặc `16(s0)…` nếu phải nằm trong bộ nhớ |
| Thanh ghi tạm đang dùng, và thanh ghi biến **còn được đọc sau lời gọi** | **bên gọi** | đỉnh stack, quanh `jal` |
| `sp` | tự khôi phục bằng `addi sp, s0, 4F` | – |

- **Tham số nằm ở đâu:** `a0..` bị lời gọi tiếp theo ghi đè, nên tham số được chép sang thanh ghi biến (`s4–s11`). Mỗi lần đệ quy vẫn có bản riêng, vì bên gọi cất thanh ghi biến còn sống quanh `jal`. Tham số bị chương trình con lồng bên trong đọc thì phải nằm trong frame (`16(s0)…`), vì chương trình con đó đọc qua static link.
- **Khác với quy ước chuẩn RISC-V:** theo chuẩn, `s*` do bên được gọi cất. kplc để **bên gọi** cất mọi thanh ghi (kể cả `s1–s11`). Nhờ vậy chương trình con lá không phải cất gì và không cần frame, và mỗi lời gọi chỉ cất đúng những thanh ghi còn cần giữ.

### 8.7 Câu lệnh điều khiển

Điều kiện được dịch thành **một lệnh rẽ nhánh, nhảy khi điều kiện SAI**:

| Điều kiện | Lệnh | Điều kiện | Lệnh |
|---|---|---|---|
| `a = b` | `bne a, b, L` | `a >= b` | `blt a, b, L` |
| `a != b` | `beq a, b, L` | `a > b` | `bge b, a, L` (đảo toán hạng) |
| `a < b` | `bge a, b, L` | `a <= b` | `blt b, a, L` (đảo toán hạng) |

| Câu lệnh | Khung mã |
|---|---|
| `IF c THEN S1 ELSE S2` | `<nhánh nếu c sai> Lelse` · S1 · `j Lend` · `Lelse:` · S2 · `Lend:` |
| `WHILE c DO S` | `Lbeg:` · `<nhánh nếu c sai> Lend` · S · `j Lbeg` · `Lend:` |
| `FOR v := e1 TO e2 DO S` | `v := e1` · `Lbeg:` · `blt e2, v, Lend` · S · `v := v + 1` · `j Lbeg` · `Lend:` |

### 8.8 Bố cục file `.s`

```asm
.text
    j    main              # RARS chạy từ lệnh đầu tiên của .text
# FUNCTION F               # các chương trình con: con lồng trong được sinh trước
F_1:   ...                 # nhãn = TÊN_số (không trùng khi 2 khối có CTC cùng tên)
# PROGRAM EXAMPLE2
main:  ...
    li   a7, 10
    ecall                  # kết thúc
```

Chương trình con lồng bên trong được dịch xong **trước** thân của khối bao nó, nên mã của mỗi chương trình con nằm liền một khối, không cần lệnh nhảy vượt qua.

### 8.9 Ví dụ đầy đủ: giai thừa (`example2.kpl` → `example2.s`, 42 lệnh)

Hàm `F` (`If n = 0 Then F := 1 Else F := N * F(N - 1)`). Tham số `n` và giá trị trả về `F` đều nằm trong thanh ghi (`s11`, `s10`). `F` có lời gọi (đệ quy) nên vẫn cần frame để cất `ra`:

```asm
F_1:
    addi sp, sp, -20       # prologue
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    mv   s11, a0           # tham số n giữ trong s11
    bne  s11, zero, L2     # IF n = 0, sai → nhánh ELSE (so thẳng với zero)
    li   s10, 1            # F := 1   (giá trị trả về giữ trong s10)
    j    L3
L2:
    addi a0, s11, -1       # đối số N - 1, tính thẳng vào a0
    addi sp, sp, -4        # cất s11: N còn được đọc sau lời gọi
    sw   s11, 0(sp)        #   (s10 không cất: bị ghi đè ngay sau lời gọi)
    lw   t2, 12(s0)        # static link: F khai báo ở khối ngoài
    jal  ra, F_1           # đệ quy
    lw   s11, 0(sp)
    addi sp, sp, 4
    mul  s10, s11, a0      # F := N * F(N-1), dùng thẳng a0
L3:
    mv   a0, s10           # epilogue: trả giá trị
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret
```

Chương trình chính (`For n := 1 To 7 Do … WriteI(F(n))`). Biến `n` nằm trong `s11` nên `main` **không cần frame, không đụng tới `sp`** ngoài lúc cất `s11` quanh lời gọi:

```asm
main:
    li   s11, 1            # n := 1
L4:
    li   t0, 7
    blt  t0, s11, L5       # thoát khi 7 < n
    li   a0, 10            # WriteLn
    li   a7, 11
    ecall
    mv   a0, s11           # F(n)
    addi sp, sp, -4        # n còn dùng sau lời gọi: cất
    sw   s11, 0(sp)
    mv   t2, s0            # static link (main không có frame nên s0 không dùng tới)
    jal  ra, F_1
    lw   s11, 0(sp)
    addi sp, sp, 4
    li   a7, 1             # WriteI: kết quả đã nằm sẵn trong a0
    ecall
    addi s11, s11, 1       # n := n + 1
    j    L4
L5:
    li   a7, 10
    ecall
```

Kết quả trên RARS: `1 2 6 24 120 720 5040`, mỗi số một dòng.

---

## 9. Cây cú pháp (AST) cho biểu thức

### 9.1 Vì sao cần cây

Bản đầu tiên sinh mã ngay trong lúc phân tích. Lệnh đã sinh ra thì không sửa được, và thứ tự tính luôn là trái → phải. Hệ quả:
- `N - 1` sinh `li t3, 1` + `sub`, vì lúc gặp `N` chưa biết vế phải là hằng.
- `1+(2+(3+(…+(20+x))))`: mỗi hằng bên trái phải nằm chờ trong một thanh ghi, nên lồng khoảng 17 tầng là **hết thanh ghi** và trình biên dịch báo lỗi.

Có cây thì nhìn được cả biểu thức trước khi sinh lệnh nào, nên chọn được cách tính tốt hơn.

**Phạm vi:** chỉ biểu thức được dựng thành cây; câu lệnh vẫn sinh mã một lượt. Chỗ cần tối ưu và chỗ hết thanh ghi đều nằm trong biểu thức.

### 9.2 Cấu trúc nút (`ast.h`)

| Loại nút | Ý nghĩa | Trường dùng |
|---|---|---|
| `N_CONST` | hằng số, hằng ký tự, hằng đặt tên (`CONST K = 5`) | `value` |
| `N_VAR` | biến, tham số, giá trị trả về hàm; mảng có các con là chỉ số | `obj`, `kids` (chỉ số), `kidInfo` (kích thước phần tử) |
| `N_NEG` | `-e` | `left` |
| `N_BIN` | `e1 op e2`, op ∈ `+ - * /` | `op`, `left`, `right` |
| `N_CALL` | gọi hàm (cả `READI`, `READC`) hoặc thủ tục | `obj`, `kids` (đối số), `kidInfo` (1 nếu là tham số `VAR`) |

Mỗi nút có thêm hai trường tính sẵn khi dựng:
- `need`: số thanh ghi cần để tính nút (Sethi–Ullman).
- `hasCall`: cây con có lời gọi hàm (có hiệu ứng phụ) hay không.

Ví dụ: `y := x * (x + 1) - K` (với `K = 5`) dựng thành

```
          N_BIN(-)
         /        \
    N_BIN(*)     N_CONST 5
    /      \
 N_VAR x  N_BIN(+)
          /      \
       N_VAR x  N_CONST 1
```

`SUM e1, e2, e3` dựng thành `((e1 + e2) + e3)`, nên mọi tối ưu cho `+` áp dụng luôn cho `SUM`.

**Ranh giới với bộ sinh mã:** `astGenExpr(cây)` sinh mã và đẩy **đúng một thanh ghi** kết quả lên ngăn xếp thanh ghi của `rvgen` (mục 8.2). Nhờ vậy phần câu lệnh dùng lại nguyên `rvStore`, `rvJumpIfFalse`, `rvCall`.

### 9.3 Tối ưu trên cây

| Tối ưu | Ví dụ | Mã sinh ra |
|---|---|---|
| **Gấp hằng** ngay khi dựng nút | `2 * 3 + 4 * K - 100 / 7` | `li t0, 12` |
| Bỏ phép thừa | `x + 0`, `x - 0`, `x * 1`, `x / 1`, `0 + x`, `1 * x` | chỉ còn `x` |
| Hằng nhỏ làm số tức thời | `N - 1`, `x + 10`, `10 + x` | `addi t0, t0, -1` |
| Nhân với lũy thừa của 2 | `x * 8`, `4 * x` | `slli t0, t0, 3` |
| `0 - x` | | `neg t0, t0` |
| So sánh, ghi, đối số với hằng 0 | `n = 0`, `x := 0` | `bne t0, zero, L`, `sw zero, 16(s0)` |
| Chỉ số mảng là hằng | `a(.2.)`, `m(.1.)(.2.)` (order.kpl) | cộng thẳng vào offset: `sw t0, 36(s0)`, `sw t0, 64(s0)` |
| Điều kiện hằng | `IF 3 < 2 THEN …` | chỉ còn `j` sang nhánh ELSE |

Có hai trường hợp không gấp hằng:
- `x / 0`: báo lỗi lúc dịch.
- `INT_MIN / -1`: phép chia này tràn số.

Phép chia được gấp theo kiểu làm tròn về 0, giống lệnh `div` của RISC-V.

### 9.4 Đánh số Sethi–Ullman

Trước khi sinh mã, mỗi nút có `need` = số thanh ghi tối thiểu để tính nó:

| Nút | `need` |
|---|---|
| lá (hằng, biến đơn) | 1 |
| `e op hằng` (dùng số tức thời) | `need(e)` |
| `l op r`, được phép đổi thứ tự | `need(l) + 1` nếu `need(l) = need(r)`, ngược lại `max(need(l), need(r))` |
| `l op r`, phải giữ trái → phải | `max(need(l), need(r) + 1)` |

Khi sinh mã, **nhánh có `need` lớn hơn được tính trước**. Kết quả của nó chỉ chiếm 1 thanh ghi trong lúc tính nhánh còn lại. Khi tính nhánh phải trước:
- `rvBinary(op, 1)` (toán hạng trái nằm trên đỉnh) sinh lệnh với toán hạng đúng thứ tự (`sub đích, trái, phải`).
- Với phép so sánh thì đảo toán tử (`a < b` ⇔ `b > a`).

### 9.5 Quy tắc giữ đúng ngữ nghĩa khi đổi thứ tự

Hàm KPL có thể sửa biến qua tham số `VAR` hoặc qua biến của khối ngoài; `READI`/`READC` đọc dữ liệu vào. Máy ảo gốc luôn tính **trái → phải**. Ví dụ, với `FUNCTION G` làm `x := x * 2`:

```pascal
x := 3; y := x * (x + G);    (* trái → phải: 3 * (3 + 1) = 12 *)
```

Nếu tính `(x + G)` trước, `x` đã bị đổi thành 6 rồi mới được đọc ở vế trái, nên kết quả thành 6 * 4 = 24, sai. Vì vậy:

> **Chỉ đổi thứ tự hai nhánh khi cả hai đều không có lời gọi hàm, hoặc một nhánh là hằng** (hằng không đọc hay ghi gì).

Test `order.kpl` kiểm tra đúng các trường hợp này, và cho kết quả giống hệt bản chưa có AST.

### 9.6 Kết quả

| Test | Trước AST (lệnh) | Sau AST (lệnh) |
|---|---:|---:|
| assign | 96 | 70 |
| sum | 123 | 104 |
| calls | 409 | 363 |
| order | 491 | 411 |
| example8 | 188 | 175 |
| example3 | 130 | 125 |
| example2 | 56 | 54 |
| deep (lồng 30 tầng) | **lỗi**: *out of registers* | 111, chỉ dùng `t0`, `t1` |

Ví dụ biểu thức `1+(2+(…+(10+m)))` (từ test `context.kpl` cũ, đã bỏ khỏi bộ test, xem mục 12.2):

```asm
# Trước AST: 10 hằng nằm chờ trong 10 thanh ghi    # Sau AST: hằng làm số tức thời
    li   t0, 1                                         lw   t0, 16(s0)
    li   t1, 2                                         addi t0, t0, 10
    ...                                                addi t0, t0, 9
    li   s4, 10                                        ...
    lw   s5, 16(s0)                                    addi t0, t0, 1
    add  s4, s4, s5
    ...  (10 lệnh add)
```

Vì không còn giá trị nào nằm chờ khi gọi `DEEP`, các lệnh cất thanh ghi quanh `jal` cũng biến mất: số lệnh `sw s*` giảm từ 20 xuống 0.

Khi chạy, trên 13 test ở mục 12.2, tổng số lệnh **thực thi** giảm 5% (11 970 → 11 323). Test `context` cũ (toàn biểu thức hằng lồng quanh lời gọi) giảm 49% (179 832 → 91 637). Số liệu 12.2 là sau cả peephole (mục 9.7) và biến trong thanh ghi (mục 9.8).

---

### 9.7 Peephole khi ghi lệnh (`rvgen.c`)

Sau AST, phần thừa còn lại chủ yếu là lệnh `mv` chuyển giá trị qua lại. `rvgen` nhớ vị trí lệnh vừa ghi (xoá khi gặp nhãn, vì có thể nhảy tới nhãn từ chỗ khác) và sửa ngay lệnh đó:

| Trường hợp | Trước | Sau |
|---|---|---|
| đối số / WRITEI: đổi đích lệnh vừa tính (`moveFromDying`) | `addi t1, t1, -1` · `mv a0, t1` | `addi a0, t1, -1` |
| WRITEI(F(x)): hai `mv` triệt tiêu | `mv t0, a0` · `mv a0, t0` | *(không còn lệnh nào)* |
| kết quả hàm dùng ngay (`readDying`, trong `rvStore`, `rvBinary`) | `mv t1, a0` · `mul t0, t0, t1` | `mul t0, t0, a0` |

Đúng vì thanh ghi tạm (`t1` ở trên) được giải phóng ngay tại lệnh đó, không ai đọc lại.

Trên AST thêm một luật gộp hằng: `(x ± c1) ± c2` → `x + (c1 ± c2)`, tính theo module 2³², nên kết quả giống hệt khi có tràn số. Ví dụ `a(.x + 2 - 1.)` thành `x + 1`. Test `peep.kpl` kiểm tra cả hai phần.

| Test | Trước (lệnh trong file) | Sau |
|---|---:|---:|
| calls | 363 | 326 |
| order | 411 | 379 |
| example3 | 125 | 116 |
| sum | 104 | 95 |
| assign | 70 | 64 |
| example2 | 54 | 49 |

Số lệnh thực thi (13 test, như 12.2): 11 323 → **10 649** (−6%).

### 9.8 Biến trong thanh ghi, `sp` chỉ dùng khi cần (`rvgen.c`, hai lượt)

Trước bước này, mọi biến nằm trong frame trên stack, nên mỗi lần đọc là một `lw`, mỗi lần gán là một `sw`, và khối nào cũng cấp frame bằng `sp`. Ngay cả `swap.kpl` (không có chương trình con) cũng phải xin 24 byte stack.

**Ý tưởng:** biến đơn (`INTEGER`, `CHAR`) được giữ trong thanh ghi `s4–s11`, trừ khi nó *bị lộ ra ngoài*:
- bị chương trình con lồng bên trong truy cập: chương trình con đó đọc qua static link, tức là qua bộ nhớ;
- bị truyền làm tham số `VAR`: cần có địa chỉ.

Mảng luôn nằm trong bộ nhớ. Mỗi khối giữ tối đa 8 biến trong thanh ghi; nếu có nhiều hơn, phần còn lại nằm trong frame.

**Frame chỉ khi cần.** Khối không còn gì phải nằm trong bộ nhớ thì không cấp frame:

| Khối | Cần frame khi |
|---|---|
| chương trình chính | còn biến phải nằm trong bộ nhớ |
| hàm / thủ tục | còn biến trong bộ nhớ, **hoặc** có chương trình con lồng bên trong, **hoặc** gọi chương trình con khác (phải cất `ra`), **hoặc** truy cập biến của khối ngoài (cần static link trong frame) |

Chương trình con lá (không gọi ai, không truy cập khối ngoài) chỉ còn là một đoạn mã kết thúc bằng `ret`:

```asm
# FUNCTION SQ(n) : INTEGER;  VAR t;  BEGIN t := n * n; SQ := t END   (test regvar)
SQ_1:
    mv   s11, a0
    mul  s10, s11, s11
    mv   s9, s10
    mv   a0, s9
    ret
```

**Vì sao cần dịch hai lượt.** Parser dịch một lượt, nên khi gặp biến `x` ở câu lệnh đầu, nó chưa biết câu lệnh sau có truyền `x` làm tham số `VAR` hay không. `main.c` vì vậy gọi `compile` hai lần:
1. **Lượt 1** (`rvSetAnalysis(1)`): sinh mã như cũ (mọi biến trong bộ nhớ, khối nào cũng có frame) rồi bỏ kết quả, chỉ ghi lại thông tin:
   - biến nào bị lộ ra ngoài;
   - khối nào có lời gọi, khối nào truy cập khối ngoài;
   - một **chuỗi sự kiện**: đọc/ghi biến, lời gọi, nhãn, lệnh nhảy.
2. **Lượt 2**: sinh mã thật theo thông tin đó.

Lỗi cú pháp và ngữ nghĩa được báo ngay ở lượt 1, như trước. Hai lượt gọi `rvgen` theo cùng một thứ tự, và lượt 2 kiểm tra từng sự kiện khớp với lượt 1; nếu lệch thì báo lỗi nội bộ.

**Chỉ cất biến còn sống quanh lời gọi.** Quy ước của kplc là bên gọi cất thanh ghi. Nếu cất mọi thanh ghi biến ở mọi lời gọi thì các chương trình gọi hàm nhiều lại chậm đi (calls +7%, example3 +8% khi thử). Vì vậy, ở mỗi lời gọi, `rvgen` dò chuỗi sự kiện phía sau và chỉ cất thanh ghi biến khi giá trị của nó còn có thể được đọc:
- nếu có lần **đọc** biến đó phía sau lời gọi: còn sống;
- nếu biến bị **ghi đè trên đường thẳng** (chưa qua nhãn hay lệnh nhảy nào) trước lần đọc đầu tiên: đã chết. Ví dụ `F := N * F(N-1)`: `F` bị ghi ngay sau lời gọi;
- nếu lời gọi nằm trong vòng lặp: lần đọc từ đầu vòng tới lời gọi cũng tính, vì vòng sau sẽ quay lại đó;
- thanh ghi biến đang nằm trên ngăn xếp thanh ghi (ví dụ `x` trong `x + F(y)`) luôn được cất.

**Gán đồng thời với biến trong thanh ghi.** Giá trị của vế phải có thể chính là thanh ghi của một biến ở vế trái (`a, b := b, a`). `rvStoreMany` chép sang thanh ghi tạm những giá trị sẽ bị một phép ghi trước đó đè lên, nên swap thành đúng 3 lệnh `mv` (mục 10.1).

**Kết quả** (số lệnh thực thi trên RARS):

| Test | Trước (9.7) | Sau | |
|---|---:|---:|---:|
| calls | 5 505 | 5 202 | −6% |
| example3 | 2 175 | 2 134 | −2% |
| example8 | 1 090 | **341** | **−69%** |
| example2 | 898 | 775 | −14% |
| example7 | 100 | 75 | −25% |
| swap | 21 | 16 | −24% |
| **13 test** (như 12.2) | 10 649 | **9 247** | **−13%** |

Không test nào chạy chậm đi. Test mới `regvar.kpl` kiểm tra các trường hợp dễ sai: hàm lá không frame, hàm đọc biến ngoài, tham số `VAR` sống qua lời gọi, thủ tục lồng sửa biến và giá trị trả về của hàm bao ngoài, đệ quy, biến đọc trước lời gọi trong vòng lặp, xoay vòng 3 biến bằng gán đồng thời, hơn 8 biến. Đáp án lấy từ máy ảo gốc.

## 10. Mở rộng ngôn ngữ

### 10.1 Gán đồng thời `x1, x2, …, xn := e1, e2, …, en`

**Ngữ nghĩa:** mọi vế phải được tính **trước**, rồi mới ghi vào các vế trái. Nhờ đó `a, b := b, a` hoán đổi được hai biến mà không cần biến tạm.

**Cài đặt** (`compileAssignSt`):
1. Phân tích lần lượt các vế trái, tính sẵn địa chỉ (LValue) của từng vế.
2. Phân tích các vế phải, mỗi giá trị nằm trong một thanh ghi (đẩy lên ngăn xếp thanh ghi). Kiểm tra kiểu từng cặp.
3. Kiểm tra số vế trái bằng số vế phải; nếu không, báo `Invalid statement`.
4. Ghi **từ trái sang phải** (`rvStoreMany`): `x1 := e1` trước, `xn := en` sau. Nếu một biến xuất hiện nhiều lần ở vế trái thì vế sau thắng: `x, x := 1, 2` cho `x = 2`. Máy ảo gốc ghi phải sang trái nên cho `x = 1`; khi các vế trái khác nhau, hai cách cho cùng kết quả.

```pascal
a := 10; b := 20;
a, b := b, a;
```
```asm
    li   s11, 10           # a := 10   (a, b giữ trong thanh ghi; main không cần frame)
    li   s10, 20           # b := 20
    mv   t0, s11           # a, b := b, a: chép a cũ vì phép ghi a := b sẽ đè lên nó
    mv   s11, s10          # a := b
    mv   s10, t0           # b := a (cũ)
```

Khi biến nằm trong bộ nhớ (ví dụ phần tử mảng), mẫu mã vẫn là nạp hết rồi ghi: `lw t0, …b` · `lw t1, …a` · `sw t0, …a` · `sw t1, …b`.

Test `assign.kpl` kiểm tra: 4 biến cùng lúc, kiểu `CHAR`, phần tử mảng, và hoán đổi hai phần tử mảng.

### 10.2 Biểu thức `SUM e1, e2, …, en`

- `SUM` là **từ khoá mới** (`KW_SUM`), là một thừa số (`Factor`), trả về tổng các biểu thức nguyên.
- Cài đặt trong `compileFactor`: tính `e1`, rồi với mỗi `, ei` thì tính `ei` và sinh một lệnh `add`. Mọi `ei` phải có kiểu `INTEGER`.

```pascal
CALL WRITEI(sum x * 3, y - 1, -x);    (* x = 2, y = 5  →  6 + 4 - 2 = 8 *)
```

- **Lưu ý cú pháp:** `SUM` lấy hết mọi dấu phẩy phía sau. Vì vậy trong danh sách đối số hoặc trong gán đồng thời phải đặt trong ngoặc, ví dụ `(SUM a, b)`.
- Vì `SUM` là từ khoá, `example4.kpl` của môn học (có `FUNCTION SUM`) không còn dịch được. Test này được đánh dấu SKIP.

---

## 11. Kiểm thử

**Quy trình tự động** (`make test`), với mỗi `tests/<tên>.kpl`:

```
<tên>.kpl ──kplc──▶ <tên>.s ──RARS (input/<tên>.txt)──▶ <tên>.out ──so sánh──▶ expected_output/<tên>.txt
```

- **Đáp án** được tạo bằng máy ảo gốc `kplrun`. Như vậy bản RISC-V phải cho **kết quả giống hệt** bản máy ảo, trừ `dup`.
- Với `order` và `deep`: đáp án của `order` lấy từ bản RISC-V trước AST (đã khớp máy ảo ở mọi test khác), còn `deep` tính tay (`30·2 + 1 = 61`, `1 + … + 20 + 1 = 211`). `dup` cũng tính tay (`2`, `95`), vì máy ảo ghi phải sang trái nên in `1`, `75`.
- Các lỗi lúc dịch mới (chia cho hằng 0, chỉ số hằng vượt phạm vi) được kiểm tra bằng tay, vì `make test` chỉ so đầu ra của chương trình chạy được.
- RARS đọc mỗi lần `READI`/`READC` một dòng, nên file nhập ghi mỗi giá trị một dòng.

**Kết quả: 17/17 OK** (example4 SKIP)

| Test | Kiểm tra gì | Số lệnh RISC-V |
|---|---|---:|
| example1 | chương trình rỗng | 3 |
| example2 | giai thừa, hàm đệ quy | 42 |
| example3 | tháp Hà Nội (đệ quy, đọc ký tự) | 111 |
| example5 | khai báo hằng, kiểu, hàm rỗng | 6 |
| example6 | phạm vi lồng nhau, tham số `VAR` | 31 |
| example7 | vòng `FOR` | 14 |
| example8 | mảng 3 chiều, frame > 4 KB (offset vượt 12 bit) | 70 |
| example9 | hàm/thủ tục lồng nhau, static link, gán giá trị trả về cho hàm bao ngoài | 99 |
| swap | gán đồng thời `a, b := b, a` | 17 |
| assign *(tự viết)* | gán đồng thời nhiều biến, CHAR, mảng | 56 |
| sum *(tự viết)* | biểu thức `SUM`, lồng nhau, trong điều kiện | 79 |
| calls *(tự viết)* | gọi hàm giữa biểu thức, chuyền tiếp `VAR`, static link 3 tầng, đệ quy | 303 |
| order *(tự viết)* | thứ tự tính khi có hiệu ứng phụ, gấp hằng, số tức thời, so sánh đảo, chỉ số hằng | 344 |
| deep *(tự viết)* | biểu thức lồng 30 tầng (cần AST + Sethi–Ullman) | 67 |
| dup *(tự viết)* | gán đồng thời có vế trái trùng (`x, x := 1, 2`; `x, y, x := y, x, 9`): ghi trái sang phải | 26 |
| peep *(tự viết)* | gộp hằng `(x + 1) + 2`, tràn số khi gộp, chỉ số `x + 2 - 1`, kết quả hàm dùng thẳng `a0` | 74 |
| regvar *(tự viết)* | biến trong thanh ghi: hàm lá không frame, biến bị lộ ra ngoài, biến sống qua lời gọi, gán đồng thời xoay vòng, hơn 8 biến | 448 |

**Test `context.kpl` đã bỏ.** Test này được viết để ép cơ chế cất ngữ cảnh: 10 giá trị nằm chờ quanh mỗi lời gọi đệ quy, 200 vòng lặp, khoảng 2 800 lời gọi. Ở bản trước AST nó dùng tới `s1–s7` và kiểm tra được `sp − s0 = 0` sau mọi lời gọi (SINH_MA_RISCV.md mục 4.3). Nhưng nó chiếm khoảng 90% tổng số lệnh thực thi, nên làm lệch phép so sánh với máy ảo (mục 12.2). Vì vậy nó được bỏ khỏi bộ test; file vẫn còn trong lịch sử git (commit `a1d9892`). Việc cất ngữ cảnh vẫn được `calls`, `regvar`, `example2`, `example3` kiểm tra.

---

## 12. So sánh với bản máy ảo ngăn xếp

### 12.1 Số lệnh trong chương trình (đếm tĩnh)

Đếm số lệnh có trong file, chưa nói được bản nào chạy nhanh hơn (xem 12.2):

| Chương trình | Máy ảo (lệnh) | RISC-V (lệnh) |
|---|---:|---:|
| example1 | 3 | 3 |
| example2 | 49 | 42 |
| example3 | 128 | 111 |
| example5 | 6 | 6 |
| example6 | 26 | 31 |
| example7 | 25 | 14 |
| example8 | 176 | 70 |
| example9 | 104 | 99 |

**Nhận xét**
- Số lệnh **xấp xỉ nhau**, nhưng mỗi lệnh máy ảo là một thao tác phức tạp mà trình thông dịch phải mô phỏng (`CALL` tự dựng cả frame). Mỗi lệnh RISC-V là **một lệnh máy thật**, chạy trực tiếp trên phần cứng hoặc RARS.
- RISC-V tốn thêm lệnh ở prologue/epilogue (cất `s0`, `ra`, static link) và ở việc cất thanh ghi quanh lời gọi, những việc mà máy ảo làm ngầm trong `CALL`/`EP`/`EF`.
- RISC-V tiết kiệm ở điều kiện: phép so sánh và lệnh nhảy gộp thành **một** lệnh rẽ nhánh, trong khi máy ảo cần `LT` + `FJ`.

### 12.2 Số lệnh thực thi (đếm khi chạy)

Đây là số lệnh **thực sự chạy**, trên cùng chương trình và cùng dữ liệu nhập. Đầu ra của mọi lần chạy đều được so với đáp án và đều đúng.

| Bản | Cách đếm |
|---|---|
| RISC-V hiện tại (AST + peephole + biến trong thanh ghi) | RARS, tuỳ chọn `ic`: `make bench` |
| RISC-V trước AST (commit `6b4b63a`) | như trên, build lại trong thư mục tạm |
| Máy ảo gốc | bản gốc, thêm biến đếm vào vòng lặp thực thi của `kplrun` (`interpreter/VM_duongnn.c`) |

| Test | Máy ảo | RISC-V trước AST | RISC-V hiện tại | Hiện tại so với trước AST | Hiện tại / máy ảo |
|---|---:|---:|---:|---:|---:|
| calls | 3 972 | 6 132 | 5 202 | −15% | 1.31 |
| example3 | 1 748 | 2 479 | 2 134 | −14% | 1.22 |
| example8 | 841 | 1 148 | 341 | −70% | 0.41 |
| example2 | 692 | 1 038 | 775 | −25% | 1.12 |
| order | 549 | 602 | 420 | −30% | 0.77 |
| example9 | 180 | 178 | 120 | −33% | 0.67 |
| assign | 120 | 95 | 55 | −42% | 0.46 |
| deep | 119 | *không dịch được* | 66 | – | 0.55 |
| example7 | 118 | 107 | 75 | −30% | 0.64 |
| sum | 86 | 118 | 75 | −36% | 0.87 |
| example6 | 26 | 42 | 30 | −29% | 1.15 |
| swap | 26 | 23 | 16 | −30% | 0.62 |
| example1, example5 | 3 | 4 | 2 | −50% | 0.67 |
| **Tổng 13 test** (không tính deep) | **8 364** | **11 970** | **9 247** | **−23%** | **1.11** |

Bảng không có `dup`, `peep`, `regvar` (viết sau khi đo máy ảo) và `context` (đã bỏ, xem dưới).

**Vì sao bỏ `context` và vì sao tổng 13 test lại nhiều hơn máy ảo**

Trước đây bảng có thêm `context`, và tổng 14 test cho RISC-V **0.80 lần** máy ảo (84 235 / 105 609). Nhưng riêng `context` đã chiếm 97 245 trên 105 609 lệnh máy ảo (92%), và đó lại là test RISC-V thắng đậm nhất (0.77): toàn biểu thức hằng lồng, mà AST biến thành `addi`. Con số 0.80 vì vậy chủ yếu là kết quả của **một test**. Bỏ `context` đi, 13 test còn lại cho kết quả ngược lại: RISC-V **1.11 lần** máy ảo.

Tách 13 test theo số lời gọi chương trình con (đếm lệnh `CALL` trên máy ảo):

| Nhóm | Test | Số lời gọi | Máy ảo | RISC-V | RISC-V / máy ảo |
|---|---|---:|---:|---:|---:|
| gọi nhiều | calls, example3, example2, example6 | 235 + 53 + 35 + 2 | 6 438 | 8 141 | **1.26** |
| gọi ít / không gọi | 9 test còn lại | ≤ 5 mỗi test | 1 926 | 1 106 | **0.57** |

Phần RISC-V nhiều hơn **đều nằm ở lời gọi**. Một lời gọi của hàm đệ quy `FIB` (calls.kpl) tốn:

| | Máy ảo | RISC-V |
|---|---|---|
| bên gọi | `INT 4` (chỗ cho RV/DL/RA/SL), `DCT 5`, `CALL` | `addi sp` · `sw` (cất giá trị còn sống) · `lw t2` (static link) · `jal` · `lw` · `addi sp` |
| bên được gọi | `J` (vào thân), `INT 5` (cấp frame), …, `EF` | `addi sp` · `sw s0` · `sw ra` · `sw t2` · `mv s0, sp` · `mv s11, a0` (tham số), …, `mv a0, s10` · `lw ra` · `addi sp` · `lw s0` · `ret` |
| **tổng phần gọi** | **6 lệnh** | **≈ 17 lệnh** |

Lý do:
- Lệnh `CALL`/`EF` của máy ảo là **lệnh vĩ mô**: một lệnh tự cất dynamic link, địa chỉ trả về, static link và dựng frame. RISC-V phải làm từng việc bằng một `sw`/`lw` riêng.
- Giá trị đang chờ (ví dụ `N` trong `N * F(N-1)`) nằm sẵn trên ngăn xếp của máy ảo, không tốn gì. Ở RISC-V nó nằm trong thanh ghi, nên phải cất và nạp quanh `jal` (2 lệnh + 2 lệnh `addi sp`).
- Tham số và giá trị trả về phải đi qua `a0` (`mv` vào, `mv` ra).

Ngược lại, ở phần không phải lời gọi, RISC-V ít lệnh hơn nhiều:
- `i := i + 1` là 1 lệnh (`addi s11, s11, 1`), máy ảo cần 5 (`LA`, `LV`, `LC`, `AD`, `ST`);
- `IF n < 2` là 2 lệnh (`li`, `bge`), máy ảo cần 4 (`LV`, `LC`, `LT`, `FJ`).

**Nhận xét**
- **Các tối ưu làm chương trình chạy nhanh hơn**, và không test nào chậm đi. Đây là so sánh công bằng: cùng máy RISC-V, cùng đơn vị lệnh. Trên 13 test: 11 970 → 9 247 (−23%). Gồm AST −5%, peephole (mục 9.7) −6%, biến trong thanh ghi (mục 9.8) −13%.
  - Chương trình có vòng lặp và biến (example8, example7, swap, assign) giảm 30% đến 70%, chủ yếu nhờ biến trong thanh ghi.
  - Chương trình gọi hàm nhiều giảm ít hơn (calls −15%, example3 −14%), vì phần lớn chi phí nằm ở khung lời gọi.
- **So với máy ảo, RISC-V ít lệnh hơn ở biểu thức, gán, vòng lặp** (example8 0.41, assign 0.46, swap 0.62, example7 0.64), **nhưng nhiều hơn ở lời gọi** (calls 1.31, example3 1.22, example6 1.15, example2 1.12). Trên 13 test, tổng nhiều hơn 11%.
- **Hai đơn vị lệnh khác nhau.** Mỗi lệnh RISC-V là **một lệnh máy**, chạy thẳng trên CPU RISC-V. Mỗi lệnh máy ảo do chương trình C `kplrun` thông dịch: mỗi vòng lặp phải kiểm tra `debugMode`, chọn nhánh `switch`, gọi `checkStack()` và tăng `pc`; riêng `CALL` còn tự dựng cả frame. Vì vậy một lệnh máy ảo tốn **nhiều** lệnh x86 thật. So số lệnh như bảng trên là so **có lợi cho máy ảo**.
  - *Chưa đo:* máy dùng để làm đề tài không có `valgrind`/`perf`, nên chưa có số lệnh x86 thật của `kplrun`. Đây là lập luận, chưa phải số đo.
- **Hướng giảm chi phí lời gọi:**
  - bỏ `sw t2` / `lw t2` khi chương trình con được gọi không dùng static link;
  - hàm lá đọc biến ngoài dùng thẳng `t2` thay vì cấp frame;
  - để bên được gọi cất các `s*` nó dùng (quy ước chuẩn), thay vì bên gọi cất.

**Kết luận:** sau AST, peephole và biến trong thanh ghi, số lệnh thực thi trên 13 test giảm 23%. So với máy ảo: RISC-V ít lệnh hơn rõ rệt ở tính toán và vòng lặp, nhiều hơn ở lời gọi chương trình con, tổng nhiều hơn 11%. Nhưng mỗi lệnh RISC-V chạy thẳng trên phần cứng, còn mỗi lệnh máy ảo phải qua một trình thông dịch.

---

## 13. Lệnh giả có làm chậm chương trình không?

kplc sinh các lệnh giả `mv`, `li`, `neg`, `j`, `ret`. Trình hợp dịch thay mỗi lệnh giả bằng một hoặc hai lệnh cơ sở:

| Lệnh giả | Lệnh cơ sở |
|---|---|
| `mv rd, rs` | `addi rd, rs, 0` (RARS dùng `add rd, x0, rs`) |
| `li rd, imm` (12 bit) | `addi rd, x0, imm` |
| `li rd, imm` (lớn) | `lui rd, hi` + `addi rd, rd, lo` |
| `neg rd, rs` | `sub rd, x0, rs` |
| `j L` / `ret` | `jal x0, L` / `jalr x0, ra, 0` |

**Thí nghiệm** (đo trên bản trước AST, nên số dòng khác bảng ở mục 11): viết script đổi mọi lệnh giả sang lệnh cơ sở, rồi dùng RARS đếm số word mã máy và số lệnh thực thi.

| Chương trình | Dòng trong `.s` (giả / cơ sở) | Mã máy (word) | Lệnh thực thi (giả / cơ sở) |
|---|---|---|---|
| calls | 409 / 409 | 409 / 409 | 6132 / 6132 |
| example8 | 188 / 223 | 223 / 223 | 1148 / 1148 |
| example3 | 130 / 130 | 130 / 130 | 2479 / 2479 |

**Kết luận:** lệnh giả **không tốn thêm** một lệnh máy hay một chu kỳ nào. Chúng chỉ làm mã dễ đọc hơn, và `li` tự tách hằng 32 bit thành `lui` + `addi`. Muốn chương trình chạy nhanh hơn thì phải giảm số lệnh *thực thi* (xem mục 14).

---

## 14. Giới hạn và hướng phát triển

**Giới hạn hiện tại**
- Tối đa 7 tham số mỗi chương trình con (`a0`–`a6`).
- Tối đa 17 thanh ghi tạm cùng sống. Nhờ Sethi–Ullman, trình biên dịch chỉ báo lỗi khi thật sự cần hơn 17 giá trị cùng lúc; biểu thức lồng sâu kiểu `1+(2+(…))` chỉ cần 2.
- Lệnh rẽ nhánh chỉ nhảy được ±4 KiB: thân `IF`/`WHILE` quá dài khiến RARS báo lỗi khi assemble.
- Chia cho 0:
  - chia cho **biến** bằng 0 không báo lỗi lúc chạy: RISC-V trả về −1, trong khi máy ảo báo `Divide by zero`;
  - chia cho **hằng** 0 thì báo lỗi ngay lúc dịch.
- Chỉ biến đơn không bị lộ ra ngoài được giữ trong thanh ghi (tối đa 8 mỗi khối); mảng và biến bị chương trình con lồng truy cập hoặc truyền `VAR` vẫn nằm trong bộ nhớ. Chưa có loại biểu thức con chung hay lan truyền bản sao (`mv s9, s10` thừa trong `SQ`).
- kplc dùng quy ước cất thanh ghi riêng, nên code C chuẩn không gọi an toàn vào hàm do kplc sinh.

**Đã làm nhờ AST** (mục 9):
- `addi` thay cho `li` + `sub`;
- so sánh thẳng với `zero`;
- gấp hằng, `slli`, chỉ số mảng hằng;
- bỏ giới hạn thanh ghi với biểu thức lồng sâu.

**Hướng phát triển tiếp**

| Hiện tại | Có thể thay bằng | Tiết kiệm |
|---|---|---|
| `lw t0, …` · `mv a0, t0` | `lw a0, …` | 1 lệnh |
| `mv t0, a0` · `mv a0, t0` (in kết quả hàm) | bỏ cả hai | 2 lệnh |
| `sw t0, x` · `lw t0, x` (gán rồi đọc ngay) | bỏ `lw` | 1 truy cập bộ nhớ |
| `addi t0, t0, 10` · `addi t0, t0, 9` … | gộp hằng theo tính kết hợp: `addi t0, t0, 55` | nhiều lệnh |
| biến luôn ở bộ nhớ | cấp phát thanh ghi `s*` cho biến hay dùng | nhiều `lw`/`sw` |
| nhánh ±4 KiB | đổi thành "nhánh ngược + `j`" khi thân dài | bỏ giới hạn |
| chia cho biến bằng 0 | sinh kiểm tra `beq t1, zero, __divzero` | giống máy ảo |

---

## 15. Demo gợi ý

1. `./kplc tests/swap.kpl out.s -dump`: cho thấy phép hoán đổi được dịch thành 2 `lw` + 2 `sw`.
2. Mở `out.s` trong RARS → **Assemble** → tab *Text Segment* hiển thị mã máy 32 bit (cột *Code*) cạnh lệnh nguồn (cột *Source*).
3. **Run**: cửa sổ *Run I/O* in `20` rồi `10`.
4. `make test`: 17 dòng `OK`. `make bench`: số lệnh thực thi của từng test (mục 12.2).
5. `./kplc tests/deep.kpl out.s -dump`: biểu thức lồng 30 tầng chỉ dùng `t0`, `t1`. Có thể so với bản trước AST, bản đó báo `Expression too complex`.
6. (Tuỳ chọn) Cho một chương trình có lỗi, ví dụ gán `CHAR` vào `INTEGER`: `kplc` in `dòng-cột: Type inconsistency.` và không tạo file `.s`.

---

## 16. Kết luận

- Đã xây dựng **bộ sinh mã RISC-V RV32IM hoàn chỉnh** cho KPL, thay cho máy ảo ngăn xếp. Mã sinh ra là hợp ngữ thật, chạy trên RARS và xem được mã máy.
- Thiết kế **"ngăn xếp thanh ghi lúc dịch"** cho phép giữ nguyên cấu trúc parser đệ quy xuống của bản gốc, mà vẫn sinh mã dùng thanh ghi đúng kiểu RISC.
- **Cây cú pháp cho biểu thức** cho phép gấp hằng, dùng số tức thời và đánh số Sethi–Ullman, mà vẫn giữ đúng thứ tự tính khi có hiệu ứng phụ. Mã ngắn hơn, và biểu thức lồng bao sâu cũng không hết thanh ghi.
- Xử lý đầy đủ các điểm khó của ngôn ngữ có chương trình con lồng nhau:
  - static link;
  - tham số `VAR`;
  - đệ quy;
  - cất ngữ cảnh quanh lời gọi;
  - số tức thời vượt 12 bit.
- Sinh mã RISC-V cho hai mở rộng nhóm đã thêm ở bản máy ảo (gán đồng thời, `SUM`), kèm kiểm tra ngữ nghĩa; gán đồng thời đổi sang ghi trái sang phải.
- Kiểm thử tự động bằng RARS: **17/17 chương trình cho kết quả đúng** (giống máy ảo gốc, trừ dup: vế trái trùng thì vế sau thắng).
