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
- Tài liệu: `kplc-complete/README.md` (build/chạy/test), `docs/SINH_MA_RISCV.md` (thiết kế sinh mã, thanh ghi, cất ngữ cảnh, đánh giá lệnh giả).
  `HUONG_DAN.md/.pdf` vẫn là hướng dẫn bản máy ảo (chỉ thêm ghi chú đầu file ở bản `.md`; máy không có `pandoc` nên `.pdf` chưa tạo lại).

## Lệnh thường dùng (trong `kplc-complete/`)

```
make                                  # build kplc (Makefile tự dịch lại khi sửa .h)
make test                             # dịch tests/*.kpl → tests/*.s, chạy RARS, so với tests/expected_output/
make run F=tests/example2.kpl         # dịch ra out.s và chạy bằng RARS
./kplc tests/swap.kpl out.s -dump     # dịch, -dump in hợp ngữ ra màn hình
```

- RARS: `rars1_6.jar` ở `C:\Users\HP\Downloads`, chạy bằng `java.exe` của Windows (JDK 25) gọi từ WSL. Đổi bằng `make test JAVA=... RARS=...`.
  Lệnh: `java -jar rars.jar nc me file.s` (`nc`: bỏ dòng bản quyền, `me`: thông báo RARS ra stderr). `java.exe` cần đường dẫn Windows (`wslpath -w`).
- **RARS đọc mỗi lần `READI`/`READC` một dòng** (`READC`: dòng đúng 1 ký tự), nên `tests/input/<tên>.txt` ghi mỗi giá trị một dòng.
- `tests/expected_output/<tên>.txt` được tạo bằng `kplrun` gốc (đã bỏ `\nPress any key to exit...` ở cuối). Test mới: tạo đáp án bằng bản máy ảo gốc build ở thư mục tạm, hoặc tính tay.
- `kplc` trả về mã thoát 0 kể cả khi có lỗi; khi lỗi thì không ghi file `.s`.

## Kiến trúc kplc

Pipeline: `reader/charcode` → `scanner/token` → `parser` (đệ quy xuống, gọi luôn kiểm tra ngữ nghĩa và sinh mã) → `symtab/semantics` → `rvgen` (sinh hợp ngữ vào bộ đệm, ghi file khi dịch xong).

- **Biểu thức:** mỗi hàm sinh mã đẩy thanh ghi chứa kết quả lên "ngăn xếp thanh ghi" lúc dịch (`push`/`pop` trong `rvgen.c`); toán tử lấy 2 thanh ghi, đẩy lại 1.
  Bể thanh ghi tạm: `t0 t1 t3–t6 s1–s11` (17). Hết thanh ghi → lỗi `Expression too complex`.
- **Thanh ghi dành riêng:** `s0` = fp, `sp`, `ra`; `a0–a6` đối số (tối đa 7 tham số), `a0` giá trị trả về; `t2` static link khi gọi; `a7` mã `ecall` và thanh ghi nháp cho số tức thời > 12 bit.
- **Frame** (stack thật, mọc xuống; `s0` trỏ đầu frame): `0` giá trị trả về, `4` s0 cũ, `8` ra, `12` static link, từ `16` tham số rồi biến. Offset byte = `4 × localOffset` của symtab (không sửa symtab).
- **LValue** = (thanh ghi cơ sở, offset). Biến ở phạm vi ngoài: đi theo static link `lw r, 12(r)`. Tham số `VAR`: ô nhớ chứa địa chỉ biến thật. Mảng: `địa chỉ += chỉ số × 4 × kích thước phần tử` (`slli` nếu lũy thừa 2, không thì `mul`).
- **Gọi:** đối số vào `a0..`, **bên gọi cất mọi thanh ghi tạm đang dùng** lên stack quanh `jal` (kể cả `s1–s11`; đây là quy ước riêng của kplc), static link vào `t2`, `jal ra, TÊN_n`.
- **Điều kiện:** một lệnh nhánh nhảy khi điều kiện **sai** (`=`→`bne`, `<`→`bge`, `>`/`<=` đảo toán hạng).
- **Bố cục file `.s`:** `.text`, `j main`, rồi các chương trình con (con lồng trong được sinh trước, nên mã mỗi CTC liền một khối), cuối cùng `main:`; kết thúc bằng `ecall` 10.
- Vào/ra: `ecall` của RARS 1 (WRITEI), 11 (WRITEC/WRITELN), 5 (READI), 12 (READC).
- `rvBlockEnd` tự kiểm tra không rò thanh ghi (lỗi nội bộ → exit 1).

## Mở rộng ngôn ngữ đã thêm (so với bản gốc)

1. **Gán đồng thời** `x, y := e1, e2;` (`compileAssignSt`): tính địa chỉ các vế trái, rồi tất cả vế phải vào thanh ghi, rồi mới ghi (từ phải sang trái). Kiểm tra số lượng (`Invalid statement.`) và kiểu từng cặp. Tối đa 64 vế trái (`ERR_TOO_MANY_LVALUES`).
2. **`SUM e1, e2, ...`** (`compileFactor`, từ khoá `KW_SUM`): chuỗi lệnh `add`; mọi biểu thức phải là số nguyên.
   - `SUM` là từ khoá cố định (người dùng chốt) ⇒ `tests/example4.kpl` (có `FUNCTION SUM`) không dịch được → `make test` báo SKIP.
   - `SUM` nuốt mọi dấu phẩy phía sau: trong đối số / gán đồng thời phải viết `(SUM a, b)`.
   - Dấu trừ một ngôi của KPL áp dụng cho cả biểu thức: `- a + 8` = `-(a + 8)`.

## Trạng thái hiện tại (2026-12-12)

- Build không warning. `make test`: 13/13 OK trên RARS (assign, calls, context, example1–3, 5–9, sum, swap); example4 SKIP.
- Giới hạn đã biết: tối đa 7 tham số; 17 thanh ghi tạm; lệnh nhánh chỉ nhảy ±4 KiB (thân IF/WHILE quá dài → RARS báo lỗi khi assemble);
  chia cho 0 không báo lỗi (RISC-V trả −1, máy ảo cũ báo `Divide by zero`). Chưa tối ưu (mọi biến nằm trong bộ nhớ).

## Vệ sinh repo

- `kplc-complete/` chưa được commit (git chỉ có "Initial commit").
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
