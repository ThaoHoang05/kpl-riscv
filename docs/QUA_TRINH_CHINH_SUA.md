# Quá trình chỉnh sửa và tối ưu `kplc` (RISC-V)

Tài liệu này ghi lại **từng lần chỉnh sửa** sau bản RISC-V đầu tiên (commit `6b4b63a`, "Hoan thanh phan code"), theo đúng thứ tự đã làm. Mỗi lần ghi:
- vấn đề và lý do sửa;
- ý tưởng;
- cách làm (file, hàm);
- cách kiểm tra;
- kết quả;
- những chỗ đã vấp.

Tài liệu chi tiết từng phần:
- [RVGEN.md](RVGEN.md): bộ sinh hợp ngữ.
- [AST.md](AST.md): cây biểu thức.
- [MO_TA_DU_AN.md](MO_TA_DU_AN.md): mô tả toàn dự án, có số liệu đầy đủ.
- [SINH_MA_RISCV.md](SINH_MA_RISCV.md): mẫu mã cho từng cấu trúc.

---

## Tóm tắt

| # | Chỉnh sửa | Commit | 14 test (có `context`)* | 13 test** |
|---|---|---|---:|---:|
| 0 | Bản RISC-V đầu tiên: dịch một lượt, mọi biến trong bộ nhớ | `6b4b63a` | 191 802 | 11 970 |
| 1 | Cây cú pháp (AST) cho biểu thức | `cfcee73` | 102 960 | 11 323 |
| 2 | Lỗi lúc dịch: chia cho hằng 0, chỉ số hằng vượt phạm vi | `cfcee73` | – | – |
| 3 | Đo số lệnh thực thi, `make bench` | `a8da918` | – | – |
| 4 | Gán đồng thời ghi từ trái sang phải | `a8da918` | – | – |
| 5 | Peephole trong `rvgen`, gộp chuỗi hằng trong AST | `a8da918` | 98 073 | 10 649 |
| 6 | Gọn `rvgen.c` | `a8da918` | – | – |
| 7 | Tài liệu `RVGEN.md`, `AST.md` | `a1d9892` | – | – |
| 8 | Biến trong thanh ghi, `sp` chỉ dùng khi cần (dịch hai lượt) | *chưa commit* | 84 235 | **9 247** |
| 9 | Bỏ test `context.kpl`, phân tích lại so sánh với máy ảo | *chưa commit* | – | – |
| | *Máy ảo gốc* | | *105 609* | *8 364* |

\* Tổng số lệnh thực thi trên RARS của 14 test có đáp án lúc đo (không tính `deep`). Các tài liệu cũ ghi nhầm là "15 test". Bản ở bước 8 bằng 0,80 lần máy ảo trên tập này.

\*\* Cùng tập nhưng bỏ `context` (bước 9). Bản ở bước 8 bằng **1,11 lần** máy ảo và **0,77 lần** bản RISC-V đầu tiên. `context` một mình chiếm 92% số lệnh máy ảo của tập 14 test, nên làm lệch tổng (xem bước 9).

**Cách làm chung cho mọi lần sửa:**
1. Chép `kplc-complete` sang một thư mục tạm, sửa và build ở đó.
2. Chạy `make test` (so đầu ra trên RARS với đáp án) và đo số lệnh.
3. Chỉ khi tất cả OK mới chép các file đã sửa vào repo, build và chạy `make test` lại trong repo.

Với những lần sửa không được phép đổi mã sinh ra (bước 6), mình còn so từng byte các file `tests/*.s` trước và sau.

---

## 0. Điểm xuất phát (`6b4b63a`)

**Cách sinh mã lúc đó:**
- Parser dịch **một lượt**: đọc tới đâu sinh mã tới đó.
- Biểu thức dùng "ngăn xếp thanh ghi lúc dịch". Mỗi giá trị trung gian nằm trong một thanh ghi tạm, lấy từ bể 17 thanh ghi `t0 t1 t3–t6 s1–s11`.
- Mọi biến nằm trong frame trên stack: mỗi lần đọc là một `lw`, mỗi lần gán là một `sw`.
- Khối nào (kể cả `main`) cũng cấp frame bằng `sp`.

**Ba điểm yếu đã nhận ra khi trả lời câu hỏi "dự án có dựng cây cú pháp không":**
1. **Không gấp hằng được.** Ví dụ `2 * 3` sinh ra `li`, `li`, `mul`.
2. **Không dùng được số tức thời.** Ví dụ `x + 1` thành `li` + `add`, thay vì một lệnh `addi`.
3. **Luôn tính trái trước phải.** Mọi vế trái phải nằm chờ trong thanh ghi. Biểu thức lồng sâu như `1+(2+(3+…))` làm hết 17 thanh ghi và báo lỗi *Expression too complex*.

---

## 1. Cây cú pháp (AST) cho biểu thức (`cfcee73`)

**Ý tưởng.** Tách biểu thức thành hai bước: **dựng cây** trong lúc parse, rồi mới **duyệt cây để sinh mã** khi câu lệnh cần giá trị. Khi đã có cả cây thì chọn được dạng lệnh và thứ tự tính tốt nhất. Câu lệnh (`IF`, `WHILE`, gán…) vẫn dịch một lượt như cũ.

**Cách làm:**
- **File mới `ast.h`, `ast.c`.**
  - Nút `Node` có 5 loại: `N_CONST`, `N_VAR`, `N_NEG`, `N_BIN`, `N_CALL`.
  - Mỗi nút có `need` (số thanh ghi cần, Sethi–Ullman) và `hasCall` (cây con có lời gọi).
- **`parser.c`:** các hàm biểu thức (`compileExpression`, `compileTerm`, `compileFactor`, `compileLValue`, `compileIndexes`, `compileArguments`) đổi sang nhận `Node**` và chỉ dựng cây, không sinh mã. Câu lệnh gọi `astGenExpr`, `astGenOperand`, `astGenLValue`, `astGenCall`, `astGenCondition`, rồi `astFree`.
- **Tối ưu lúc dựng cây (`astBin`, `astNeg`):**
  - gấp hằng, tính bằng `unsigned` để tràn số giống máy;
  - không gấp `x / 0` (để báo lỗi) và `INT_MIN / -1`;
  - bỏ phần tử trung hoà: `x + 0`, `x * 1`…
- **Tối ưu lúc sinh mã:**
  - hằng làm số tức thời (`immForm`): `addi`, `slli` cho nhân luỹ thừa 2, `neg` cho `0 - x`;
  - hằng 0 dùng thẳng thanh ghi `zero`;
  - chỉ số mảng hằng cộng thẳng vào offset;
  - điều kiện hằng thì quyết định luôn lúc dịch.
- **Sethi–Ullman:** nhánh cần nhiều thanh ghi hơn được tính trước.
- **Giữ đúng ngữ nghĩa:** chỉ đổi thứ tự khi cả hai nhánh không có lời gọi, hoặc một nhánh là hằng (`canSwap`). Hàm KPL có thể sửa biến qua `VAR` hoặc biến ngoài, và `READI` đọc dữ liệu, nên khi có lời gọi phải giữ thứ tự trái trước phải như máy ảo.
- **`rvgen.c`:** thêm `rvBinarySwapped` (toán hạng trái nằm trên đỉnh), `rvPushZero`, `rvAddImm`, `rvShiftLeft`. Hàm `R()` hiểu `REG_ZERO`.
- **Hợp đồng giữa hai tầng:** `astGenExpr` đẩy **đúng một** thanh ghi, giống hệt kiểu cũ. Nhờ vậy phần câu lệnh không phải sửa.

**Kiểm tra:**
- **Test mới `order.kpl`:**
  - thứ tự tính khi hàm có hiệu ứng phụ: `BUMP(VAR v)` sửa `v`, `G` sửa biến của chương trình chính;
  - gấp hằng, số tức thời, so sánh đảo, chỉ số hằng.

  Đáp án lấy từ bản RISC-V trước AST, vì bản đó đã khớp máy ảo ở mọi test khác.
- **Test mới `deep.kpl`:** biểu thức lồng 30 tầng. Đáp án tính tay: `61`, `211`.
- Kết quả: 15/15 OK.

**Kết quả:**
- Số lệnh trong file: context 241 → 123, assign 96 → 70, calls 409 → 363.
- `deep`: bản cũ báo hết thanh ghi, bản mới chỉ dùng `t0`, `t1`.
- Số lệnh thực thi (đo ở bước 3): 191 802 → 102 960 (−46%) trên 14 test. Phần lớn mức giảm đến từ `context` (179 832 → 91 637); bỏ `context` thì 11 970 → 11 323 (−5%).

**Vấp:** viết `G()` cho hàm không tham số là sai cú pháp KPL; phải viết `G`.

---

## 2. Lỗi lúc dịch mới (`cfcee73`)

**Vấn đề.** Có AST thì biết được giá trị hằng **sau khi gấp**, nên bắt được thêm lỗi ngay lúc dịch.

**Cách làm** (`error.h/c`, `parser.c`):
- **`ERR_DIVISION_BY_ZERO`** ("Division by constant zero."): trong `compileTerm2`, kiểm tra nếu vế phải của `/` là `N_CONST` bằng 0. Bắt được cả `x / (2 - 2)`.
- **`ERR_INDEX_OUT_OF_RANGE`** ("Constant array index out of range."): trong `compileIndexes`, kiểm tra nếu chỉ số là hằng `< 0` hoặc `> n`.

  Chỉ bắt `> n` chứ không bắt `≥ n`, vì bài mẫu của môn học dùng cả kiểu chỉ số 0..n−1 lẫn 1..n.

**Kiểm tra:** `make test` chỉ chạy chương trình hợp lệ, nên mình thử bằng tay:
- `div.kpl` → `4-18:Division by constant zero.`
- `idx.kpl` → `4-6:Constant array index out of range.`
- Chia cho biến vẫn dịch bình thường.

---

## 3. Đo số lệnh thực thi, `make bench` (`a8da918`)

**Vấn đề.** Slide chỉ so **số lệnh trong file**, nên chưa nói được bản nào chạy nhanh hơn.

**Cách làm:**
- **RARS:** chạy với tuỳ chọn `ic`, RARS sẽ đếm số lệnh đã thực thi.
- **`make bench`** trong `Makefile`: in số lệnh của từng test có đáp án, kèm dòng TONG.
  - Không dùng `rm`.
  - `kplc` không in gì khi dịch thành công, nên nếu nó in ra gì đó thì coi là lỗi dịch.
- **Máy ảo:** build bản gốc trong thư mục tạm, thêm một biến đếm vào vòng lặp `run()` của `interpreter/VM_duongnn.c`, in ra stderr dạng `ICOUNT n`.
- **Bản trước AST:** build lại commit `6b4b63a` trong thư mục tạm.

**Vấp:**
- Khi có tuỳ chọn `me`, RARS in số lệnh ra **stderr** chứ không phải stdout. Phải lấy dòng số cuối cùng của stderr, sau khi bỏ ký tự `\r`.
- example3 bị báo "SAI" trên máy ảo. Lý do: máy ảo đọc `READC` theo từng ký tự, còn file nhập ghi mỗi giá trị một dòng cho RARS. Nhập `abcd` thì đầu ra khớp, và số lệnh vẫn là 1 748.
- Máy không có `valgrind`/`perf`, nên chưa đo được số lệnh x86 thật của `kplrun`.

**Kết quả (lúc đó):** máy ảo 105 609, RISC-V trước AST 191 802, sau AST 102 960. RISC-V có AST xấp xỉ bằng máy ảo (0,97 lần), trong khi mỗi lệnh máy ảo còn phải qua một trình thông dịch C.

---

## 4. Gán đồng thời ghi từ trái sang phải (`a8da918`)

**Vấn đề.** Với `a, b := b, a`, mã cũ ghi `b` trước `a`, tức là từ phải sang trái, giống máy ảo. Câu hỏi đặt ra: vì sao không hoàn thành swap theo thứ tự đọc tự nhiên?

**Máy ảo làm thế nào:**
- đẩy địa chỉ các vế trái bằng `LA`;
- đưa giá trị vế phải vào các ô tạm của frame;
- rồi `for i = n-1..0: LV temp_i; ST`, tức là ghi phải sang trái.

Hệ quả: khi vế trái trùng nhau, **vế đầu thắng** (`x, x := 1, 2` cho `x = 1`).

**Ý tưởng.** Mọi giá trị vế phải đã nằm sẵn trong thanh ghi, nên thứ tự ghi là tuỳ ý. Ghi trái sang phải (`x1 := e1` trước) cho thứ tự đọc tự nhiên.

**Cách làm:**
- Hàm mới `rvStoreMany(lvs, n)` trong `rvgen.c`: ghi n giá trị trên cùng ngăn xếp thanh ghi vào `lvs[0..n-1]` theo thứ tự.
- `compileAssignSt` gọi hàm này thay cho vòng `rvStore` cũ.

**Khác máy ảo:** vế trái trùng thì **vế sau thắng**: `x, x := 1, 2` cho `x = 2`. Khi các vế trái khác nhau, hai cách cho cùng kết quả.

**Kiểm tra:**
- Thử trong thư mục tạm trước, rồi mới áp dụng vào repo.
- Test mới `dup.kpl`, đáp án tính tay: `2`, `95` (máy ảo in `1`, `75`).
- 16/16 OK.

**Tài liệu:** trong slide, gán đồng thời và `SUM` được trình bày là phần **nhóm tự thêm vào bản máy ảo trước đó** (bài 5), không phải phần có sẵn trong mã HEDSPI 2008. `MO_TA_DU_AN.md` ghi rõ "máy ảo gốc" là bản máy ảo đó của nhóm.

---

## 5. Peephole và gộp chuỗi hằng (`a8da918`)

**Vấn đề.** Sau AST, phần thừa còn lại chủ yếu là lệnh `mv` chuyển giá trị qua lại ở chỗ giao với quy ước gọi:

```
lw t1, 16(s0) ; addi t1, t1, -1 ; mv a0, t1      # đối số tính vào t1 rồi mới chép sang a0
jal F_1 ; mv t0, a0 ; mv a0, t0                  # WRITEI(F(i)): hai mv triệt tiêu nhau
mv t1, a0 ; mul t0, t0, t1                       # kết quả hàm chép sang t1 rồi mới dùng
```

**Ý tưởng.** Không cần một lượt tối ưu riêng. Hợp ngữ đang nằm trong bộ đệm, nên `rvgen` có thể **sửa lại lệnh vừa ghi** ngay lúc sinh.

**Cách làm** (`rvgen.c`):
- `lastInstr`: vị trí đầu dòng của lệnh vừa ghi.
  - `emit` đặt giá trị này.
  - `out` (ghi nhãn, chú thích) xoá nó. Lệnh đứng trước một nhãn có thể không phải lệnh chạy ngay trước, vì có thể nhảy tới nhãn từ chỗ khác.
- **`moveFromDying(rd, rs)`:** thay cho `mv rd, rs` khi `rs` là thanh ghi tạm được trả về bể ngay sau đó.
  - Nếu lệnh liền trước ghi vào `rs` (`writesRd`), thì đổi đích của lệnh đó thành `rd`.
  - Riêng cặp `mv rs, rd ; mv rd, rs` thì bỏ cả hai.
- **`readDying(r)`:** trước khi đọc `r` lần cuối, nếu lệnh liền trước là `mv r, X` thì xoá nó và đọc thẳng `X`.
- **AST, luật mới trong `astBin`:** `(x ± c1) ± c2` → `x + (c1 ± c2)`, tính theo module 2³². Ví dụ `a(.x + 2 - 1.)` thành `a(.x + 1.)`.

**Vì sao đúng:** chỉ sửa khi thanh ghi tạm chết ngay tại đó (không ai đọc lại), và chỉ sửa lệnh liền trước, không vượt qua nhãn.

**Kiểm tra:**
- Test mới `peep.kpl`:
  - gộp hằng;
  - tràn số khi gộp (`x + 2147483647 + 1`);
  - chỉ số gộp được;
  - kết quả hàm dùng thẳng.

  Đáp án tính tay: `9 0 -2147483638 7 9`.
- 17/17 OK.

**Kết quả:** 102 960 → 98 073 lệnh thực thi (−5%) trên 14 test, 0,93 lần máy ảo. Trên 13 test (bỏ `context`): 11 323 → 10 649 (−6%).

---

## 6. Gọn `rvgen.c` (`a8da918`)

**Câu hỏi:** đã có AST rồi thì có cần hết các hàm trong `rvgen.c` không?

**Trả lời sau khi kiểm tra:** cả 32 hàm khai báo trong `rvgen.h` lúc đó đều đang được `parser.c`, `ast.c` hoặc `main.c` gọi. AST quyết định **sinh cái gì**; `rvgen` lo **sinh thế nào** (thanh ghi, frame, static link, offset 12 bit, cất ngữ cảnh, `ecall`), nên không thay được.

**Chỉ bỏ những chỗ trùng thật:**
- `rvIncrement()` giống hệt `rvAddImm(1)`: bỏ hàm này, vòng `FOR` gọi `rvAddImm(1)`.
- `rvBinarySwapped` gộp vào `rvBinary(op, swapped)`.

**Kiểm tra:** mọi `tests/*.s` **giống từng byte** trước và sau khi sửa; 17/17 OK.

---

## 7. Tài liệu `RVGEN.md`, `AST.md` (`a1d9892`)

Giải thích từng nhóm hàm: vai trò, ý tưởng, kèm ví dụ hợp ngữ sinh thật từ `kplc`. Hai tài liệu này được viết lại ở bước 8.

Kèm theo là sửa một chú thích bị lệch trong `rvgen.h`: chú thích của `rvStore` nằm nhầm sang dòng `rvStoreMany`.

---

## 8. Biến trong thanh ghi, `sp` chỉ dùng khi cần (*chưa commit*)

**Vấn đề.** Phép swap không dùng `sp`. Thế nhưng `swap.kpl` vẫn bắt đầu bằng `addi sp, sp, -24; mv s0, sp`, chỉ để xin chỗ cho hai biến `a`, `b`. Yêu cầu đặt ra là: chỉ dùng `sp` khi thật sự cần.

**Phân tích: khi nào thật sự cần stack:**
- **Frame của chương trình con:** cần khi có đệ quy (mỗi lần gọi một bản riêng), khi phải cất `ra` vì có gọi chương trình con khác, và khi có static link cho chương trình con lồng.
- **Cất thanh ghi quanh `jal`:** cần.
- **Biến của `main`:** không cần nằm trên stack.
- **Biến không ai cần địa chỉ:** không cần nằm trong bộ nhớ.

### 8.1 Ý tưởng

Giữ biến đơn (`INTEGER`, `CHAR`), tham số và giá trị trả về của hàm **trong thanh ghi** `s11, s10, …, s4` (tối đa 8 mỗi khối). Hai trường hợp phải nằm trong bộ nhớ vì cần địa chỉ:
- bị **chương trình con lồng** bên trong truy cập (đọc qua static link);
- bị **truyền làm tham số `VAR`**.

Mảng luôn nằm trong bộ nhớ. Một khối chỉ cấp frame khi còn thứ cần frame:

| Khối | Cần frame khi |
|---|---|
| chương trình chính | còn biến phải nằm trong bộ nhớ |
| hàm / thủ tục | còn biến trong bộ nhớ, có chương trình con lồng, có lời gọi (cất `ra`), hoặc truy cập khối ngoài (static link) |

### 8.2 Vì sao phải dịch hai lượt

Parser dịch một lượt. Lúc gặp `x` ở câu lệnh đầu, nó chưa biết câu lệnh cuối có truyền `x` làm tham số `VAR` hay không. Vì vậy `main.c` gọi `compile` hai lần:

1. **Lượt 1** (`rvSetAnalysis(1)`): sinh mã kiểu cũ rồi bỏ đi, chỉ ghi lại:
   - biến bị lộ ra ngoài (`markEscape`, trong `rvLValueOf` và `rvPushAddress`);
   - cờ của phạm vi: `FLAG_CALLS` (có `jal`), `FLAG_OUTER` (truy cập khối ngoài);
   - **chuỗi sự kiện**: `READ x`, `WRITE x`, `CALL`, `LABEL n`, `JUMP n`, `BLOCKEND`.
2. **Lượt 2** (`rvSetAnalysis(0)`): sinh mã thật.
   - `placeObject` (gọi trong `rvBlockBegin`) quyết định biến nào giữ trong thanh ghi.
   - `hasFrame` quyết định khối có frame hay không.

Phạm vi được nhận diện bằng số hiệu nhãn `codeAddress`, giống nhau ở hai lượt. Parser và AST gọi `rvgen` theo đúng cùng một thứ tự ở hai lượt, nên `event()` chỉ cần đếm lại vị trí. Nó còn kiểm tra loại sự kiện khớp với lượt 1; nếu lệch thì báo lỗi nội bộ *pass 1 and pass 2 differ*.

Lỗi trong chương trình KPL được báo ngay ở lượt 1, chỉ một lần, và không ghi file `.s`.

### 8.3 Những thay đổi trong `rvgen`

- **`LValue` có thêm hai trường:**
  - `reg`: biến nằm trong thanh ghi nào (`-1` nếu nằm trong bộ nhớ);
  - `obj`: đối tượng symtab, dùng cho phân tích.
- **`isTemp(r)`:** chỉ thanh ghi tạm mới được ghi đè và giải phóng. Thanh ghi biến chỉ được đọc.
  - `destFor(r)` cấp thanh ghi đích mới khi toán hạng là biến.
  - `rvBinary` ghi kết quả vào một thanh ghi tạm trong hai toán hạng, hoặc cấp mới nếu cả hai là biến.
  - `rvIndex` nhân chỉ số vào một thanh ghi tạm.
- **`rvLoad`:** biến trong thanh ghi thì đẩy thẳng thanh ghi đó, không sinh lệnh.
- **`rvStore`:** gán vào biến trong thanh ghi thì dùng `moveValue`, nên peephole ghi thẳng vào đích: `i := i + 1` thành `addi s11, s11, 1`.
- **Tham số `VAR` không bị lộ:** giữ *địa chỉ* trong thanh ghi.
- **`regStack`** tăng lên 64 ô, vì một thanh ghi biến có thể bị đẩy nhiều lần (`x + x`).

### 8.4 Lần thử đầu bị chậm đi, và cách sửa

Lần thử đầu cất **mọi** thanh ghi biến quanh mỗi lời gọi (quy ước của kplc là bên gọi cất). Kết quả: `swap` không còn dùng `sp`, 17/17 vẫn OK, nhưng các test gọi hàm nhiều lại **chậm đi**:

| Test | Trước bước 8 | Lần thử đầu |
|---|---:|---:|
| calls | 5 505 | 5 892 (+7%) |
| example3 | 2 175 | 2 340 (+8%) |
| context | 87 424 | 87 824 |

Ví dụ trong `F` của example2: thanh ghi giữ giá trị trả về bị cất và nạp lại quanh lời gọi đệ quy, dù ngay sau đó nó bị ghi đè (`F := N * F(N-1)`).

**Sửa: chỉ cất biến còn sống** (`liveAfter(p, obj)`, gọi trong `rvCall`). Hàm dò chuỗi sự kiện của lượt 1 phía sau lời gọi `p`:
1. Gặp `READ obj` → còn sống, phải cất.
2. Gặp `WRITE obj` khi chưa qua nhãn hay lệnh nhảy nào → chết: biến bị ghi đè trên mọi đường đi.
3. Hết khối mà chưa quyết được → xét vòng lặp: nếu có lệnh nhảy ngược về một nhãn đứng trước `p`, thì lần đọc trong đoạn từ nhãn tới `p` cũng tính là còn sống.
4. Còn lại → chết.

Ngoài ra, thanh ghi biến đang nằm trên ngăn xếp thanh ghi (ví dụ `x` trong `x - F(y)`) luôn được cất. Ghi qua tham số `VAR` được tính là **đọc** thanh ghi địa chỉ.

Phân tích này **thận trọng**: không chắc thì vẫn cất.

### 8.5 Gán đồng thời với biến trong thanh ghi

Với `a, b := b, a`, giá trị thứ hai chính là thanh ghi của `a`, mà phép ghi thứ nhất `a := b` sẽ đè lên nó. `rvStoreMany` chép những giá trị như vậy ra thanh ghi tạm **trước khi ghi**:

```asm
    mv   t0, s11           # chép a cũ
    mv   s11, s10          # a := b
    mv   s10, t0           # b := a cũ
```

### 8.6 Kiểm tra

- **Test mới `regvar.kpl`** cho các trường hợp dễ sai:
  - hàm lá không frame (`SQ`);
  - hàm đọc biến ngoài (`ADDG`);
  - tham số `VAR` sống qua lời gọi (`INC`);
  - thủ tục lồng sửa biến của hàm bao ngoài (`OUTER`/`SETK`);
  - đệ quy với biến cục bộ (`FIB`);
  - biến đọc trước lời gọi trong vòng lặp rồi ghi sau;
  - biến bị ghi đè ngay sau lời gọi;
  - xoay vòng 3 biến bằng gán đồng thời;
  - hơn 8 biến;
  - điều kiện có cả lời gọi và biến.

  Đáp án lấy từ **máy ảo gốc** build ở thư mục tạm, và kết quả RISC-V khớp từng dòng.
- **Vấp khi viết test:** trong KPL, `OUTER := OUTER + k` ở thân hàm `OUTER` là **gọi lại** `OUTER`, tức là đệ quy vô hạn (máy ảo báo *Stack overflow*). Phải sửa lại test.
- **Lỗi dịch:** thử `x := 5 / (2 - 2)`: báo lỗi một lần, không tạo file `.s`.
- 18/18 OK, build không cảnh báo.

### 8.7 Kết quả

| Test | Trước bước 8 | Sau | |
|---|---:|---:|---:|
| context | 87 424 | 74 988 | −14% |
| calls | 5 505 | 5 202 | −6% |
| example8 | 1 090 | 341 | −69% |
| example2 | 898 | 775 | −14% |
| example7 | 100 | 75 | −25% |
| swap | 21 | 16 | −24% |
| **14 test** (có `context`) | 98 073 | 84 235 | −14% |
| **13 test** (bỏ `context`) | 10 649 | **9 247** | **−13%** |

Không test nào chậm đi. `swap.kpl`, `main` của example2 và các hàm lá không còn đụng tới `sp`.

**File đã sửa:** `rvgen.c`, `rvgen.h`, `main.c`; thêm `tests/regvar.kpl` và `tests/expected_output/regvar.txt`. Tài liệu: viết lại `RVGEN.md`; cập nhật ví dụ trong `AST.md`; `MO_TA_DU_AN.md` (8.x, mục 9.8 mới, 10.1, 11, 12); `SINH_MA_RISCV.md` (mục 10 mới); `CLAUDE.md`; `README.md`.

---

## 9. Bỏ test `context.kpl` và phân tích lại so sánh với máy ảo (*chưa commit*)

**Vấn đề.** Tổng số lệnh trên 14 test cho RISC-V **0,80 lần** máy ảo. Nhưng `context` một mình chiếm 97 245 trên 105 609 lệnh máy ảo (92%), và lại là test RISC-V thắng đậm nhất (0,77). Test này toàn biểu thức hằng lồng 10 tầng quanh lời gọi đệ quy, nên AST biến các hằng thành `addi`. Kết luận "RISC-V ít lệnh hơn máy ảo" vì vậy chủ yếu đến từ **một test** được viết riêng để thử cơ chế cất ngữ cảnh.

**Cách làm:**
- `git rm` bốn file: `tests/context.kpl`, `context.s`, `context.out`, `expected_output/context.txt`. File vẫn còn trong lịch sử git (commit `a1d9892`).
- Việc cất ngữ cảnh vẫn được `calls`, `regvar`, `example2`, `example3` kiểm tra.
- `make test`: 17/17 OK.

**Kết quả trên 13 test còn lại:** máy ảo 8 364, RISC-V 9 247, tức **1,11 lần**: RISC-V nhiều lệnh hơn.

**Phân tích.** Mình thêm một bộ đếm lệnh `CALL` vào `kplrun` (bản ở thư mục tạm) để đếm số lời gọi của từng test, rồi tách thành hai nhóm:

| Nhóm | Test | Số lời gọi | Máy ảo | RISC-V | RISC-V / máy ảo |
|---|---|---:|---:|---:|---:|
| gọi nhiều | calls, example3, example2, example6 | 235 + 53 + 35 + 2 | 6 438 | 8 141 | 1,26 |
| gọi ít / không gọi | 9 test còn lại | ≤ 5 mỗi test | 1 926 | 1 106 | 0,57 |

Phần RISC-V nhiều hơn nằm **hoàn toàn ở lời gọi chương trình con**. Mỗi lời gọi của một hàm đệ quy như `FIB` tốn khoảng **17 lệnh** RISC-V, so với **6 lệnh** máy ảo (`INT 4`, `DCT 5`, `CALL`, `J`, `INT 5`, `EF`):
- `CALL`/`EF` của máy ảo là lệnh vĩ mô: tự cất dynamic link, địa chỉ trả về, static link và dựng frame. RISC-V cần một `sw`/`lw` riêng cho mỗi việc.
- Giá trị đang chờ qua lời gọi nằm sẵn trên ngăn xếp máy ảo. Ở RISC-V nó nằm trong thanh ghi, nên phải cất và nạp.
- Tham số và giá trị trả về đi qua `a0` (`mv` vào, `mv` ra).

Ở phần tính toán thì RISC-V gọn hơn hẳn: `i := i + 1` là 1 lệnh so với 5, `IF n < 2` là 2 lệnh so với 4.

**Lưu ý khi trình bày:** một lệnh máy ảo được trình thông dịch C chạy bằng nhiều lệnh x86 thật, nên so số lệnh là so có lợi cho máy ảo. Hướng giảm chi phí lời gọi: bỏ `sw t2`/`lw t2` khi không cần static link, hàm lá dùng thẳng `t2`, hoặc để bên được gọi cất các `s*` nó dùng.

**Tài liệu cập nhật:**
- `MO_TA_DU_AN.md`: các mục 9.6–9.8 và 11; viết lại phần nhận xét của 12.2.
- `AST.md`, `RVGEN.md`, `SINH_MA_RISCV.md`, `CLAUDE.md`.

---

## Số liệu qua từng bước

Số lệnh thực thi trên RARS:

| Test | Máy ảo | Bản đầu (0) | AST (1) | Peephole (5) | Biến trong thanh ghi (8) |
|---|---:|---:|---:|---:|---:|
| context *(bỏ ở bước 9)* | 97 245 | 179 832 | 91 637 | 87 424 | 74 988 |
| calls | 3 972 | 6 132 | 5 865 | 5 505 | 5 202 |
| example3 | 1 748 | 2 479 | 2 348 | 2 175 | 2 134 |
| example8 | 841 | 1 148 | 1 091 | 1 090 | 341 |
| example2 | 692 | 1 038 | 975 | 898 | 775 |
| order | 549 | 602 | 519 | 488 | 420 |
| example9 | 180 | 178 | 176 | 170 | 120 |
| assign | 120 | 95 | 69 | 63 | 55 |
| example7 | 118 | 107 | 107 | 100 | 75 |
| sum | 86 | 118 | 100 | 91 | 75 |
| example6 | 26 | 42 | 42 | 40 | 30 |
| swap | 26 | 23 | 23 | 21 | 16 |
| example1, example5 | 3 | 4 | 4 | 4 | 2 |
| **Tổng 14 test** | **105 609** | **191 802** | **102 960** | **98 073** | **84 235** |
| **Tổng 13 test** (bỏ `context`) | **8 364** | **11 970** | **11 323** | **10 649** | **9 247** |

Số lệnh trong file của một vài test:

| Test | Bản đầu | AST | Peephole | Biến trong thanh ghi |
|---|---:|---:|---:|---:|
| context | 241 | 123 | 113 | 102 |
| calls | 409 | 363 | 326 | 303 |
| example8 | 188 | 175 | 174 | 70 |
| example2 | 56 | 54 | 49 | 42 |
| swap | – | 24 | 22 | 17 |

Lưu ý: một lệnh máy ảo do chương trình C `kplrun` thông dịch, tốn nhiều lệnh x86 thật. Một lệnh RISC-V là một lệnh máy. Vì vậy so số lệnh giữa hai bên là so có lợi cho máy ảo.

---

## Còn lại / hướng tiếp theo

- **Lan truyền bản sao:** `t := n * n; SQ := t` còn sinh `mv s9, s10` và `mv a0, s9` thừa.
- **Phân tích "còn sống" chính xác hơn:** biến bị ghi trong cả hai nhánh `IF` sau lời gọi hiện vẫn bị cất.
- **Giảm chi phí lời gọi** (bước 9): hàm lá đọc biến ngoài dùng thẳng `t2` thay vì cấp frame; bỏ `sw t2`/`lw t2` khi không cần static link; cân nhắc để bên được gọi cất `s*`.
- **Loại biểu thức con chung:** `n * F(n - 1)` nạp `n` hai lần (bản trong thanh ghi thì không sao, nhưng phần tử mảng thì có).
- **Giới hạn cũ vẫn còn:**
  - tối đa 7 tham số;
  - lệnh nhánh chỉ nhảy ±4 KiB;
  - chia cho biến bằng 0 không báo lỗi lúc chạy.
