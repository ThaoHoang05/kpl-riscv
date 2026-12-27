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

Ví dụ: `x := (a + b) * c`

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
| `sp` | đỉnh stack; trừ đi khi cấp frame hoặc khi cất thanh ghi quanh lời gọi |
| `s0` (fp) | con trỏ frame của khối đang chạy; mọi biến là `offset(s0)` |
| `ra` | địa chỉ trả về (`jal ra, …` / `ret`) |
| `a0`–`a6` | 7 đối số; `a0` cũng là giá trị trả về và đối số của `ecall` |
| `a7` | mã dịch vụ `ecall`; thanh ghi nháp khi hằng hoặc offset vượt 12 bit |
| `t2` | **static link** truyền cho chương trình con được gọi |
| `t0 t1 t3–t6 s1–s11` | **bể 17 thanh ghi tạm**, cấp lần lượt từ đầu bể nên thường chỉ dùng vài thanh ghi `t` |

### 8.4 Frame (bản ghi hoạt động)

Mỗi lần gọi một khối, một frame được cấp trên **stack thật** (stack mọc xuống). `s0` trỏ vào đầu frame:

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
| Tham số | bên được gọi chép từ `a0..a6` | `16(s0)…` |
| Thanh ghi tạm đang dùng (kể cả `s1–s11`) | **bên gọi**, chỉ những thanh ghi đang giữ giá trị | đỉnh stack, quanh `jal` |
| `sp` | tự khôi phục bằng `addi sp, s0, 4F` | – |

- **Vì sao phải cất tham số vào frame:** lời gọi tiếp theo sẽ ghi đè `a0..`; mỗi lần đệ quy cần một bản riêng; và chương trình con lồng bên trong đọc tham số của khối ngoài qua bộ nhớ (static link).
- **Khác với quy ước chuẩn RISC-V:** theo chuẩn, `s*` do bên được gọi cất. kplc coi `s1–s11` cũng là thanh ghi tạm do bên gọi cất. Cách này đơn giản và đúng cho chương trình KPL, vì mỗi lời gọi chỉ cất đúng những thanh ghi đang có giá trị cần giữ.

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

### 8.9 Ví dụ đầy đủ: giai thừa (`example2.kpl` → `example2.s`, 54 lệnh)

Hàm `F` (`If n = 0 Then F := 1 Else F := N * F(N - 1)`):

```asm
F_1:
    addi sp, sp, -20       # prologue
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)        # tham số n
    lw   t0, 16(s0)        # IF n = 0
    bne  t0, zero, L2      #   sai → nhánh ELSE (so thẳng với thanh ghi zero)
    li   t0, 1             # F := 1
    sw   t0, 0(s0)
    j    L3
L2:
    lw   t0, 16(s0)        # N (đang chờ, phải giữ qua lời gọi)
    lw   t1, 16(s0)        # N - 1
    addi t1, t1, -1        # hằng 1 làm số tức thời
    mv   a0, t1            # đối số
    addi sp, sp, -4        # cất t0 (giá trị N đang chờ)
    sw   t0, 0(sp)
    lw   t2, 12(s0)        # static link: F khai báo ở khối ngoài
    jal  ra, F_1           # đệ quy
    lw   t0, 0(sp)         # nạp lại N
    addi sp, sp, 4
    mv   t1, a0            # F(N-1)
    mul  t0, t0, t1        # N * F(N-1)
    sw   t0, 0(s0)         # F := ...
L3:
    lw   a0, 0(s0)         # epilogue: trả giá trị
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret
```

Chương trình chính (`For n := 1 To 7 Do … WriteI(F(n))`):

```asm
main:
    addi sp, sp, -20
    mv   s0, sp
    li   t0, 1             # n := 1
    sw   t0, 16(s0)
L4:
    lw   t0, 16(s0)
    li   t1, 7
    blt  t1, t0, L5        # thoát khi 7 < n
    li   a0, 10            # WriteLn
    li   a7, 11
    ecall
    lw   t0, 16(s0)        # F(n)
    mv   a0, t0
    mv   t2, s0
    jal  ra, F_1
    mv   t0, a0
    mv   a0, t0            # WriteI
    li   a7, 1
    ecall
    lw   t0, 16(s0)        # n := n + 1
    addi t0, t0, 1
    sw   t0, 16(s0)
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
| context | 241 | **123** |
| assign | 96 | 70 |
| sum | 123 | 104 |
| calls | 409 | 363 |
| order | 491 | 411 |
| example8 | 188 | 175 |
| example3 | 130 | 125 |
| example2 | 56 | 54 |
| deep (lồng 30 tầng) | **lỗi**: *out of registers* | 111, chỉ dùng `t0`, `t1` |

Ví dụ trong `context.kpl`, biểu thức `1+(2+(…+(10+m)))`:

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

Khi chạy, tổng số lệnh **thực thi** của các test giảm 46% (191 802 → 102 960). Riêng `context` giảm 49%. Số liệu 12.2 là sau cả peephole (mục 9.7).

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
| context | 123 | 113 |
| sum | 104 | 95 |
| assign | 70 | 64 |
| example2 | 54 | 49 |

Số lệnh thực thi (15 test, không tính deep): 102 960 → **98 073** (−5%).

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
    lw   t0, 20(s0)        # b
    lw   t1, 16(s0)        # a
    sw   t0, 16(s0)        # a := b (cũ)
    sw   t1, 20(s0)        # b := a (cũ)
```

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
| example1 | chương trình rỗng | 5 |
| example2 | giai thừa, hàm đệ quy | 49 |
| example3 | tháp Hà Nội (đệ quy, đọc ký tự) | 116 |
| example5 | khai báo hằng, kiểu, hàm rỗng | 16 |
| example6 | phạm vi lồng nhau, tham số `VAR` | 41 |
| example7 | vòng `FOR` | 20 |
| example8 | mảng 3 chiều, frame > 4 KB (offset vượt 12 bit) | 174 |
| example9 | hàm/thủ tục lồng nhau, static link, gán giá trị trả về cho hàm bao ngoài | 117 |
| swap | gán đồng thời `a, b := b, a` | 22 |
| assign *(tự viết)* | gán đồng thời nhiều biến, CHAR, mảng | 64 |
| sum *(tự viết)* | biểu thức `SUM`, lồng nhau, trong điều kiện | 95 |
| calls *(tự viết)* | gọi hàm giữa biểu thức, chuyền tiếp `VAR`, static link 3 tầng, đệ quy | 326 |
| context *(tự viết)* | cất ngữ cảnh khi dùng nhiều thanh ghi quanh lời gọi | 113 |
| order *(tự viết)* | thứ tự tính khi có hiệu ứng phụ, gấp hằng, số tức thời, so sánh đảo, chỉ số hằng | 379 |
| deep *(tự viết)* | biểu thức lồng 30 tầng (cần AST + Sethi–Ullman) | 109 |
| dup *(tự viết)* | gán đồng thời có vế trái trùng (`x, x := 1, 2`; `x, y, x := y, x, 9`): ghi trái sang phải | 31 |
| peep *(tự viết)* | gộp hằng `(x + 1) + 2`, tràn số khi gộp, chỉ số `x + 2 - 1`, kết quả hàm dùng thẳng `a0` | 87 |

**Test cất ngữ cảnh (`context.kpl`)**:

```pascal
x := 100+(200+(300+(...(1000+(DEEP(3) - DEEP(3)))...)));   (* 10 giá trị đang chờ khi gọi DEEP *)
```

- `DEEP` đệ quy và gọi hàm lồng `LEAF`; cả hai đều tính biểu thức lồng 10 tầng.
- Ở bản trước AST, mã sinh ra dùng tới `s1`–`s7`, và một lời gọi phải cất **11 thanh ghi**. Đây là kiểm tra khắt khe cho cơ chế cất ngữ cảnh.
- Sau khi có AST, các hằng thành số tức thời nên không còn giá trị nào chờ qua lời gọi (241 → 123 lệnh), nhưng kết quả vẫn đúng.
- Kết quả `5500` và `336`, đúng với máy ảo.
- Thêm kiểm tra `sp − s0` ở cuối chương trình, sau 200 vòng lặp với hàng nghìn lời gọi: kết quả bằng `0`, tức là stack được trả lại đúng sau mọi lời gọi.

---

## 12. So sánh với bản máy ảo ngăn xếp

### 12.1 Số lệnh trong chương trình (đếm tĩnh)

Đếm số lệnh có trong file, chưa nói được bản nào chạy nhanh hơn (xem 12.2):

| Chương trình | Máy ảo (lệnh) | RISC-V (lệnh) |
|---|---:|---:|
| example1 | 3 | 5 |
| example2 | 49 | 49 |
| example3 | 128 | 116 |
| example5 | 6 | 16 |
| example6 | 26 | 41 |
| example7 | 25 | 20 |
| example8 | 176 | 174 |
| example9 | 104 | 117 |

**Nhận xét**
- Số lệnh **xấp xỉ nhau**, nhưng mỗi lệnh máy ảo là một thao tác phức tạp mà trình thông dịch phải mô phỏng (`CALL` tự dựng cả frame). Mỗi lệnh RISC-V là **một lệnh máy thật**, chạy trực tiếp trên phần cứng hoặc RARS.
- RISC-V tốn thêm lệnh ở prologue/epilogue (cất `s0`, `ra`, static link) và ở việc cất thanh ghi quanh lời gọi, những việc mà máy ảo làm ngầm trong `CALL`/`EP`/`EF`.
- RISC-V tiết kiệm ở điều kiện: phép so sánh và lệnh nhảy gộp thành **một** lệnh rẽ nhánh, trong khi máy ảo cần `LT` + `FJ`.

### 12.2 Số lệnh thực thi (đếm khi chạy)

Đây là số lệnh **thực sự chạy**, trên cùng chương trình và cùng dữ liệu nhập. Đầu ra của mọi lần chạy đều được so với đáp án và đều đúng.

| Bản | Cách đếm |
|---|---|
| RISC-V hiện tại (AST + peephole) | RARS, tuỳ chọn `ic`: `make bench` |
| RISC-V trước AST (commit `6b4b63a`) | như trên, build lại trong thư mục tạm |
| Máy ảo gốc | bản gốc, thêm biến đếm vào vòng lặp thực thi của `kplrun` (`interpreter/VM_duongnn.c`) |

| Test | Máy ảo | RISC-V trước AST | RISC-V hiện tại | Hiện tại so với trước AST | Hiện tại / máy ảo |
|---|---:|---:|---:|---:|---:|
| context | 97 245 | 179 832 | 87 424 | −51% | 0.90 |
| calls | 3 972 | 6 132 | 5 505 | −10% | 1.39 |
| example3 | 1 748 | 2 479 | 2 175 | −12% | 1.24 |
| example8 | 841 | 1 148 | 1 090 | −5% | 1.30 |
| example2 | 692 | 1 038 | 898 | −13% | 1.30 |
| order | 549 | 602 | 488 | −19% | 0.89 |
| example9 | 180 | 178 | 170 | −4% | 0.94 |
| assign | 120 | 95 | 63 | −34% | 0.53 |
| deep | 119 | *không dịch được* | 108 | – | 0.91 |
| example7 | 118 | 107 | 100 | −7% | 0.85 |
| sum | 86 | 118 | 91 | −23% | 1.06 |
| example6 | 26 | 42 | 40 | −5% | 1.54 |
| swap | 26 | 23 | 21 | −9% | 0.81 |
| example1, example5 | 3 | 4 | 4 | 0% | 1.33 |
| **Tổng** (không tính deep) | **105 609** | **191 802** | **98 073** | **−49%** | **0.93** |

Tổng bị `context` chi phối (khoảng 90% số lệnh).

**Nhận xét**
- **AST làm chương trình chạy nhanh hơn.** Đây là so sánh công bằng: cùng máy RISC-V, cùng đơn vị lệnh. Tổng số lệnh thực thi giảm 49% (AST −46%, peephole mục 9.7 thêm −5%), và không test nào chạy chậm đi.
  - Ở `context` (−51%), các hằng thành `addi`, nên không còn giá trị nào nằm chờ khi gọi hàm, và các lệnh cất/nạp thanh ghi quanh `jal` biến mất khỏi mỗi lời gọi.
  - Chương trình chỉ có biến và vòng lặp đơn giản (example6, example7, swap) AST không giảm được; peephole bớt được vài lệnh `mv` (−5% đến −9%).
- **So với máy ảo, số lệnh xấp xỉ bằng nhau (0.93 lần):**
  - RISC-V **ít hơn** ở biểu thức, gán và vòng lặp (assign 0.53, swap 0.81, example7 0.85), nhờ lệnh nhánh gộp so sánh và hằng làm số tức thời.
  - RISC-V **nhiều hơn** ở chương trình gọi hàm nhiều (example6 1.54, calls 1.39, example2 1.30). Theo ước tính từ mã sinh ra, một lời gọi RISC-V tốn khoảng 15 lệnh (đưa đối số vào, `jal`, prologue cất `s0`/`ra`/static link, epilogue). Máy ảo làm việc đó gọn trong vài lệnh `INT`/`CALL`/`EP`/`EF`.
- **Nhưng hai đơn vị lệnh khác nhau.** Mỗi lệnh RISC-V là **một lệnh máy**, chạy thẳng trên CPU RISC-V. Mỗi lệnh máy ảo do chương trình C `kplrun` thông dịch: mỗi vòng lặp phải kiểm tra `debugMode`, chọn nhánh `switch`, gọi `checkStack()` và tăng `pc`; riêng `CALL` còn tự dựng cả frame. Vì vậy mỗi lệnh máy ảo tốn **nhiều** lệnh x86 thật.
  - *Chưa đo:* máy dùng để làm đề tài không có `valgrind`/`perf`, nên chưa có số lệnh x86 thật của `kplrun`. Đây là lập luận, chưa phải số đo.

**Kết luận:** sau AST và peephole, số lệnh thực thi giảm 49%. So với máy ảo, số lệnh gần bằng nhau, nhưng mỗi lệnh RISC-V chạy thẳng trên phần cứng, còn mỗi lệnh máy ảo phải qua một trình thông dịch.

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
- Mọi biến vẫn nằm trong bộ nhớ, chưa cấp phát thanh ghi cho biến.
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
- **Cây cú pháp cho biểu thức** cho phép gấp hằng, dùng số tức thời và đánh số Sethi–Ullman, mà vẫn giữ đúng thứ tự tính khi có hiệu ứng phụ. Mã ngắn hơn tới 49% (context), biểu thức lồng bao sâu cũng không hết thanh ghi.
- Xử lý đầy đủ các điểm khó của ngôn ngữ có chương trình con lồng nhau:
  - static link;
  - tham số `VAR`;
  - đệ quy;
  - cất ngữ cảnh quanh lời gọi;
  - số tức thời vượt 12 bit.
- Sinh mã RISC-V cho hai mở rộng nhóm đã thêm ở bản máy ảo (gán đồng thời, `SUM`), kèm kiểm tra ngữ nghĩa; gán đồng thời đổi sang ghi trái sang phải.
- Kiểm thử tự động bằng RARS: **17/17 chương trình cho kết quả đúng** (giống máy ảo gốc, trừ dup: vế trái trùng thì vế sau thắng).
