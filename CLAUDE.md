# CLAUDE.md – kpl-riscv

Ghi chú cho Claude Code: bối cảnh dự án, trạng thái hiện tại và nhật ký phát triển.
Cập nhật mục **Nhật ký** mỗi khi có thay đổi đáng kể.

## RULE BẮT BUỘC

- **Không sửa, tạo, xoá hay build bất cứ thứ gì cho đến khi người dùng yêu cầu rõ ràng.**
  Chỉ được đọc. Kể cả `make`, `make test` cũng không được chạy trong thư mục dự án nếu chưa được yêu cầu, vì chúng ghi đè `.o`, `kplc` và tạo `tests/*.s`, `tests/*.out`.
  Nếu cần build/chạy thử để kiểm tra, hỏi trước hoặc chỉ làm trên bản sao ở thư mục tạm.

## Tổng quan

- Môn Chương trình dịch (CTD). Mã gốc: HEDSPI/ĐHBK Hà Nội 2008 (Huu-Duc Nguyen).
- `kplc-complete/` chứa trình biên dịch KPL (ngôn ngữ kiểu Pascal) viết bằng C.
  **Từ 2026-12-12, `kplc` sinh hợp ngữ RISC-V RV32IM (file `.s`) để chạy trên RARS**, không còn sinh mã máy ảo ngăn xếp.
- Chỉ dùng lệnh trong `docs/RISC-V Instruction Set Summary (1).pdf`: RV32I, `mul`/`div`, lệnh giả, `ecall`. Tóm tắt: `docs/RISCV_TONG_QUAN.md`.
- Bản máy ảo gốc (đã bỏ khỏi build, file vẫn còn trên đĩa): `codegen.c/h`, `instructions.c/h`, `interpreter/`, `tests/expected/` (mã máy ảo chuẩn), `kplrun`.
  Bản gốc nguyên vẹn: `C:\Users\HP\Downloads\kplc-complete (1)\kplc-complete`.
- `~/CTD/riscv/kplc-complete` là một lần thử RISC-V cũ. Người dùng yêu cầu **không dùng/không tham khảo** bản đó.
- Tài liệu: `kplc-complete/README.md` (build/chạy/test), `docs/SINH_MA_RISCV.md` (thiết kế sinh mã, thanh ghi, cất ngữ cảnh, đánh giá lệnh giả, AST), `docs/MO_TA_DU_AN.md` (mô tả chi tiết toàn dự án để làm slide báo cáo), `docs/RVGEN.md` và `docs/AST.md` (giải thích từng nhóm hàm của `rvgen.c` và `ast.c`: vai trò, ý tưởng, ví dụ mã thật), `docs/QUA_TRINH_CHINH_SUA.md` (từng lần chỉnh sửa sau bản RISC-V đầu: vấn đề, ý tưởng, cách làm, kiểm tra, số liệu; cập nhật khi có thay đổi mới).
  `HUONG_DAN.md/.pdf` vẫn là hướng dẫn bản máy ảo (chỉ thêm ghi chú đầu file ở bản `.md`; máy không có `pandoc` nên `.pdf` chưa tạo lại).

## Lệnh thường dùng (trong `kplc-complete/`)

```
make                                  # build kplc (Makefile tự dịch lại khi sửa .h)
make test                             # dịch tests/*.kpl → tests/*.s, chạy RARS, so với tests/expected_output/
make bench                            # số lệnh thực thi trên RARS (tuỳ chọn ic) của từng test có đáp án
make run F=tests/example2.kpl         # dịch ra out.s và chạy bằng RARS
./kplc tests/swap.kpl out.s -dump     # dịch, -dump in hợp ngữ ra màn hình
```

- RARS: `rars1_6.jar` ở `C:\Users\HP\Downloads`, chạy bằng `java.exe` của Windows (JDK 25) gọi từ WSL. Đổi bằng `make test JAVA=... RARS=...`.
  Lệnh: `java -jar rars.jar nc me file.s` (`nc`: bỏ dòng bản quyền, `me`: thông báo RARS ra stderr). `java.exe` cần đường dẫn Windows (`wslpath -w`).
- **RARS đọc mỗi lần `READI`/`READC` một dòng** (`READC`: dòng đúng 1 ký tự), nên `tests/input/<tên>.txt` ghi mỗi giá trị một dòng.
- `tests/expected_output/<tên>.txt` được tạo bằng `kplrun` gốc (đã bỏ `\nPress any key to exit...` ở cuối). Test mới: tạo đáp án bằng bản máy ảo gốc build ở thư mục tạm, hoặc tính tay.
- `kplc` trả về mã thoát 0 kể cả khi có lỗi; khi lỗi thì không ghi file `.s`.

## Kiến trúc kplc

Pipeline: `reader/charcode` → `scanner/token` → `parser` (đệ quy xuống, gọi luôn kiểm tra ngữ nghĩa và sinh mã) → `symtab/semantics` → `ast` (cây biểu thức) → `rvgen` (sinh hợp ngữ vào bộ đệm, ghi file khi dịch xong).

- **Peephole trong `rvgen.c`:** `lastInstr` = vị trí lệnh vừa ghi (đặt `-1` khi `out()` ghi nhãn/chú thích). `moveFromDying(rd, rs)` thay `mv aN, tX` bằng cách đổi đích lệnh trước (hoặc bỏ cặp `mv t0,a0`/`mv a0,t0`); `readDying(r)` bỏ `mv tX, a0` ngay trước và đọc thẳng `a0` (dùng trong `rvStore`, `rvBinary`). Chỉ áp dụng khi thanh ghi tạm được giải phóng ngay sau đó.

- **AST cho biểu thức (`ast.c/h`, từ 2026-12-27):** các hàm `compileExpression/Term/Factor/LValue/Indexes/Arguments` dựng cây `Node` (N_CONST, N_VAR, N_NEG, N_BIN, N_CALL), không sinh mã. Câu lệnh vẫn một lượt: gọi `astGenExpr`/`astGenOperand` (đẩy đúng 1 thanh ghi), `astGenLValue`, `astGenCall`, `astGenCondition`, rồi `astFree`.
  - Gấp hằng lúc dựng cây (không gấp `/0`, `INT_MIN/-1`); bỏ `x+0`, `x*1`…; hằng làm số tức thời (`addi`, `slli`, `neg`, `zero`); chỉ số mảng hằng cộng thẳng vào offset; điều kiện hằng bỏ nhánh.
  - Sethi–Ullman (`need`): nhánh cần nhiều thanh ghi hơn tính trước. **Chỉ đổi thứ tự khi hai nhánh đều không có `N_CALL` (kể cả READI/READC) hoặc một nhánh là hằng** — giữ thứ tự trái → phải của máy ảo khi có hiệu ứng phụ.

- **Biến trong thanh ghi, frame chỉ khi cần (từ 2026-12-27, `docs/RVGEN.md` mục 4.12):** `main.c` dịch **hai lượt** (`rvSetAnalysis(1)` rồi `0`). Lượt 1 sinh mã kiểu cũ rồi bỏ, ghi lại: biến bị lộ ra ngoài (chương trình con lồng truy cập, truyền `VAR`), cờ phạm vi `FLAG_CALLS`/`FLAG_OUTER`, chuỗi sự kiện đọc/ghi/gọi/nhãn/nhảy. Lượt 2: biến đơn, tham số, giá trị trả về không bị lộ → thanh ghi `s11…s4` (tối đa 8/khối, `placeObject`). Frame chỉ khi cần: `main` khi còn biến trong bộ nhớ; CTC khi còn biến trong bộ nhớ, có CTC lồng, có gọi, hoặc truy cập khối ngoài. Quanh `jal` chỉ cất thanh ghi biến còn sống (`liveAfter`) hoặc đang nằm trên `regStack`. Hai lượt phải gọi rvgen cùng thứ tự (`event` kiểm tra, lệch → lỗi nội bộ).
- **Biểu thức (tầng rvgen):** mỗi hàm sinh mã đẩy thanh ghi chứa kết quả lên "ngăn xếp thanh ghi" lúc dịch (`push`/`pop` trong `rvgen.c`); toán tử lấy 2 thanh ghi, đẩy lại 1.
  Bể 17 thanh ghi `t0 t1 t3–t6 s1–s11`: tạm cấp từ đầu bể, biến từ cuối bể; `isTemp(r)` = được ghi đè/giải phóng, thanh ghi biến chỉ đọc (`destFor` cấp đích mới). Hết thanh ghi → lỗi `Expression too complex` (với AST hầu như không gặp: lồng 30 tầng chỉ dùng 2 thanh ghi). `REG_ZERO` (-2) = thanh ghi `zero`, chỉ dùng làm toán hạng đọc.
- **Thanh ghi dành riêng:** `s0` = fp, `sp`, `ra`; `a0–a6` đối số (tối đa 7 tham số), `a0` giá trị trả về; `t2` static link khi gọi; `a7` mã `ecall` và thanh ghi nháp cho số tức thời > 12 bit.
- **Frame** (stack thật, mọc xuống; `s0` trỏ đầu frame): `0` giá trị trả về, `4` s0 cũ, `8` ra, `12` static link, từ `16` tham số rồi biến. Offset byte = `4 × localOffset` của symtab (không sửa symtab).
- **LValue** = (thanh ghi cơ sở, offset). Biến ở phạm vi ngoài: đi theo static link `lw r, 12(r)`. Tham số `VAR`: ô nhớ chứa địa chỉ biến thật. Mảng: `địa chỉ += chỉ số × 4 × kích thước phần tử` (`slli` nếu lũy thừa 2, không thì `mul`).
- **Gọi:** đối số vào `a0..`, **bên gọi cất** thanh ghi tạm đang dùng và thanh ghi biến còn sống lên stack quanh `jal` (kể cả `s1–s11`; quy ước riêng của kplc, nhờ vậy CTC lá không cần frame), static link vào `t2`, `jal ra, TÊN_n`.
- **Điều kiện:** một lệnh nhánh nhảy khi điều kiện **sai** (`=`→`bne`, `<`→`bge`, `>`/`<=` đảo toán hạng).
- **Bố cục file `.s`:** `.text`, `j main`, rồi các chương trình con (con lồng trong được sinh trước, nên mã mỗi CTC liền một khối), cuối cùng `main:`; kết thúc bằng `ecall` 10.
- Vào/ra: `ecall` của RARS 1 (WRITEI), 11 (WRITEC/WRITELN), 5 (READI), 12 (READC).
- `rvBlockEnd` tự kiểm tra không rò thanh ghi (lỗi nội bộ → exit 1).

## Mở rộng ngôn ngữ đã thêm (so với bản gốc)

1. **Gán đồng thời** `x, y := e1, e2;` (`compileAssignSt`): tính địa chỉ các vế trái, rồi tất cả vế phải vào thanh ghi, rồi mới ghi **từ trái sang phải** (`rvStoreMany`; vế trái trùng nhau thì vế sau thắng: `x, x := 1, 2` cho x = 2, khác máy ảo ghi phải sang trái cho x = 1). Kiểm tra số lượng (`Invalid statement.`) và kiểu từng cặp. Tối đa 64 vế trái (`ERR_TOO_MANY_LVALUES`).
2. **`SUM e1, e2, ...`** (`compileFactor`, từ khoá `KW_SUM`): chuỗi lệnh `add`; mọi biểu thức phải là số nguyên.
   - `SUM` là từ khoá cố định (người dùng chốt) ⇒ `tests/example4.kpl` (có `FUNCTION SUM`) không dịch được → `make test` báo SKIP.
   - `SUM` nuốt mọi dấu phẩy phía sau: trong đối số / gán đồng thời phải viết `(SUM a, b)`.
   - Dấu trừ một ngôi của KPL áp dụng cho cả biểu thức: `- a + 8` = `-(a + 8)`.

## Trạng thái hiện tại (2026-12-27)

- Build không warning. `make test`: 17/17 OK trên RARS (assign, calls, deep, dup, example1–3, 5–9, order, peep, regvar, sum, swap); example4 SKIP.
- Giới hạn đã biết: tối đa 7 tham số; 17 thanh ghi tạm; lệnh nhánh chỉ nhảy ±4 KiB (thân IF/WHILE quá dài → RARS báo lỗi khi assemble);
  chia cho **biến** bằng 0 không báo lỗi (RISC-V trả −1, máy ảo cũ báo `Divide by zero`); chia cho **hằng** 0 và chỉ số mảng hằng `< 0` hoặc `> n` báo lỗi lúc dịch (`ERR_DIVISION_BY_ZERO`, `ERR_INDEX_OUT_OF_RANGE`; chỉ bắt `> n` vì bài mẫu dùng cả 0..n−1 lẫn 1..n). Mảng, biến bị CTC lồng truy cập / truyền `VAR`, biến thứ 9+ của một khối vẫn nằm trong bộ nhớ.

## Vệ sinh repo

- Đã commit (2026-12-18, "Hoan thanh phan code"), kể cả file sinh ra (`.o`, `kplc`, `tests/*.s`, `tests/*.out`) và `*:Zone.Identifier`.
- File rác từ Windows: `*:Zone.Identifier`, `.o`, `kplc`, `kplrun`, `swap.bin`, `tests/result2.bin`. `make test` tạo `tests/*.s`, `tests/*.out`.
  Nên thêm `.gitignore` (`*.o`, `*:Zone.Identifier`, `kplc`, `kplrun`, `*.bin`, `tests/*.s`, `tests/*.out`, `out.s`) trước khi commit.

## Nhật ký

- **2026-12-03** – Nhập `kplc-complete` (bản hoàn chỉnh bài 5) từ Windows; đã có sẵn gán song song, `SUM`, test `swap.kpl`, tài liệu `HUONG_DAN`.
- **2026-12-12** – Tạo repo `kpl-riscv`. Rà soát mã nguồn, viết CLAUDE.md. Thêm rule "không sửa khi chưa được yêu cầu" (sau khi lỡ chạy `make test`, đã khôi phục).
  Kiểm tra bài gán đồng thời và `SUM` (đã có sẵn, đúng). Viết `docs/RISCV_TONG_QUAN.md`.
- **2026-12-12** – Viết mới bộ sinh mã RISC-V cho RARS: `rvgen.c/h`; sửa `parser.c/h`, `main.c`, `symtab.c/h` (bỏ phụ thuộc máy ảo), `error.c/h` (3 lỗi mới),
  `scanner.c` (thêm `KW_SUM` vào `printToken`), `Makefile` (`make test`/`make run` chạy RARS). Thêm `tests/input/`, `tests/expected_output/` (đáp án từ `kplrun` gốc), test `assign.kpl`, `sum.kpl`, `calls.kpl`.
- **2026-12-12** – Kiểm tra cất ngữ cảnh (test mới `tests/context.kpl`: dùng tới `s1–s7` quanh lời gọi; `sp − s0 = 0` sau hàng nghìn lời gọi).
  Đo lệnh giả so với lệnh cơ sở trên RARS: số lệnh máy và số lệnh thực thi bằng nhau; chỉ `mv` mã hoá khác (RARS: `add rd, x0, rs`).
  Cập nhật `README.md`, viết `docs/SINH_MA_RISCV.md`, thay mục 9 của `docs/RISCV_TONG_QUAN.md`, thêm ghi chú đầu `HUONG_DAN.md`.
- **2026-12-27** – Thêm AST cho biểu thức (`ast.c/h`), Sethi–Ullman, gấp hằng, số tức thời; parser dựng cây thay vì sinh mã ngay; `rvgen` thêm `rvBinarySwapped`, `rvPushZero`, `rvAddImm`, `rvShiftLeft`. Làm và test trên bản sao trước rồi mới chép vào repo.
  Test mới `order.kpl` (thứ tự tính có hiệu ứng phụ, gấp hằng, so sánh đảo; đáp án = bản cũ không AST trên RARS) và `deep.kpl` (lồng 30 tầng: bản cũ báo hết thanh ghi; đáp án tính tay). Số lệnh: context 241→123, assign 96→70, calls 409→363, sum 123→104, example8 188→175.
- **2026-12-27** – Lỗi lúc dịch mới: `ERR_DIVISION_BY_ZERO` (chia cho hằng 0, kiểm tra sau khi gấp hằng, trong `compileTerm2`) và `ERR_INDEX_OUT_OF_RANGE` (chỉ số hằng `< 0` hoặc `> n`, trong `compileIndexes`); kiểm tra tay vì `make test` chỉ chạy chương trình hợp lệ.
  Cập nhật `docs/SINH_MA_RISCV.md` (mục 8 mới: AST) và `docs/MO_TA_DU_AN.md` (mục 9 mới: AST, đánh số lại mục 10–16, số liệu mới).
- **2026-12-27** – Đo số lệnh thực thi: thêm `make bench` (RARS `ic`; RARS in số lệnh ra stderr khi có `me`). Máy ảo đo bằng bản gốc trong thư mục tạm, có thêm biến đếm trong vòng lặp `run()` của `VM_duongnn.c`. Tổng (15 test, trừ deep): máy ảo 105 609, RISC-V trước AST 191 802, hiện tại 102 960 (−46%). Bảng đầy đủ: `docs/MO_TA_DU_AN.md` mục 12.2. Máy không có valgrind/perf nên chưa đo lệnh x86 của `kplrun`.
- **2026-12-27** – Gán đồng thời đổi sang ghi **trái sang phải** (`rvStoreMany` trong `rvgen.c`, gọi từ `compileAssignSt`): swap giờ là `sw t0, a` rồi `sw t1, b`. Vế trái trùng thì vế sau thắng (khác máy ảo). Test mới `dup.kpl` (đáp án tính tay: `2`, `95`). 16/16 OK.
- **2026-12-27** – Tối ưu thêm: peephole trong `rvgen.c` (`moveFromDying`, `readDying`, xem Kiến trúc) và luật gộp hằng `(x ± c1) ± c2` trong `astBin`. Làm trên bản sao trước. Test mới `peep.kpl` (đáp án tính tay). Số lệnh thực thi (15 test, trừ deep, dup): 102 960 → 98 073 (−5%, 0.93 lần máy ảo); `MO_TA_DU_AN.md` thêm mục 9.7, cập nhật 11, 12.1, 12.2. 17/17 OK.
- **2026-12-27** – Gọn `rvgen`: kiểm tra cả 32 hàm trong `rvgen.h` đều đang được dùng (AST quyết định sinh gì, rvgen lo thanh ghi/frame/gọi/ecall nên không thay được). Bỏ `rvIncrement` (vòng FOR dùng `rvAddImm(1)`), gộp `rvBinarySwapped` vào `rvBinary(op, swapped)`. Mọi `tests/*.s` giống hệt trước, 17/17 OK.
- **2026-12-27** – Viết `docs/RVGEN.md` và `docs/AST.md` (vai trò, ý tưởng, từng nhóm hàm, ví dụ mã sinh thật). Sửa chú thích lệch của `rvStore` trong `rvgen.h`.
- **2026-12-27** – "Chỉ dùng `sp` khi thật sự cần": biến trong thanh ghi + frame chỉ khi cần + chỉ cất biến còn sống quanh lời gọi; dịch hai lượt (`main.c`, `rvSetAnalysis`). `LValue` thêm `reg`, `obj`. Bản thử đầu (cất mọi thanh ghi biến) làm calls +7%, example3 +8% → thêm `liveAfter`. Test mới `regvar.kpl` (đáp án từ máy ảo gốc build ở thư mục tạm). Số lệnh thực thi 15 test: 98 073 → 84 235 (−14%, 0.80 lần máy ảo); swap, main example2, hàm lá không còn dùng `sp`. Cập nhật RVGEN.md (viết lại), AST.md (ví dụ), MO_TA_DU_AN.md (8.x, 9.8 mới, 10.1, 11, 12), SINH_MA_RISCV.md (mục 10). 18/18 OK.
- **2026-12-27** – Viết `docs/QUA_TRINH_CHINH_SUA.md`: nhật ký chi tiết 8 bước chỉnh sửa (AST, lỗi lúc dịch, đo lệnh, ghi trái sang phải, peephole, gọn rvgen, tài liệu, biến trong thanh ghi) kèm bảng số liệu qua từng bước.
- **2026-12-27** – Bỏ `tests/context.kpl` (+ `.s`, `.out`, `expected_output/context.txt`; còn trong commit `a1d9892`): nó chiếm ~92% số lệnh máy ảo và là test RISC-V thắng đậm nhất, làm tổng "0.80 lần máy ảo" chủ yếu là kết quả của một test. Trên 13 test còn lại: máy ảo 8 364, RISC-V 9 247 (1.11 lần); phần nhiều hơn nằm ở lời gọi (≈17 lệnh RISC-V so với 6 lệnh máy ảo mỗi lời gọi; đếm `CALL` bằng bộ đếm thêm vào `kplrun` ở thư mục tạm). Lưu ý: tổng "15 test" ghi trước đây thực ra là 14 test (15 test có đáp án trừ deep). Cập nhật MO_TA_DU_AN (9.6–9.8, 11, 12.2 viết lại nhận xét), AST.md, RVGEN.md, SINH_MA_RISCV.md, README, QUA_TRINH_CHINH_SUA (bước 9). 17/17 OK.
