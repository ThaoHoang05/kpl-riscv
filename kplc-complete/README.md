# KPL Compiler – sinh mã RISC-V

`kplc` dịch chương trình KPL (`.kpl`) sang **hợp ngữ RISC-V RV32IM** (`.s`), chạy bằng trình mô phỏng **RARS**.
Chỉ dùng các lệnh trong *RISC-V Instruction Set Summary* (`../docs/`): RV32I, `mul`/`div`, lệnh giả và `ecall`.

- Thiết kế bộ sinh mã, vai trò thanh ghi, cách cất ngữ cảnh: [`../docs/SINH_MA_RISCV.md`](../docs/SINH_MA_RISCV.md)
- Quá trình chỉnh sửa và tối ưu (từng bước, ý tưởng, cách làm, số liệu): [`../docs/QUA_TRINH_CHINH_SUA.md`](../docs/QUA_TRINH_CHINH_SUA.md)
- Giải thích chi tiết từng hàm: [`../docs/RVGEN.md`](../docs/RVGEN.md) (bộ sinh hợp ngữ), [`../docs/AST.md`](../docs/AST.md) (cây biểu thức)
- Tổng quan tập lệnh RISC-V: [`../docs/RISCV_TONG_QUAN.md`](../docs/RISCV_TONG_QUAN.md)
- `HUONG_DAN.md/.pdf` mô tả bản cũ sinh mã máy ảo ngăn xếp (`kplrun`), giữ lại để tham khảo.

## Biên dịch và chạy

Cần `gcc`, `make`; để chạy cần Java và `rars1_6.jar`.

```
make                               # tạo kplc
./kplc tests/example2.kpl out.s    # dịch
./kplc tests/example2.kpl out.s -dump   # dịch và in hợp ngữ ra màn hình
make run F=tests/example2.kpl      # dịch ra out.s và chạy bằng RARS
make test                          # dịch + chạy mọi test, so với đáp án
make bench                         # đếm số lệnh thực thi (RARS, tuỳ chọn ic) của từng test
make clean
```

Có thể mở `out.s` bằng giao diện RARS (*Assemble* rồi *Run*); tab *Text Segment* hiển thị mã máy 32 bit của từng lệnh.

Đường dẫn Java và RARS đặt trong `Makefile` (mặc định: Java của Windows gọi từ WSL, `rars1_6.jar` trong Downloads).
Đổi bằng: `make test JAVA=java RARS=~/rars1_6.jar`. Lệnh RARS dùng: `java -jar rars.jar nc me file.s`.

Khi chương trình có lỗi, `kplc` in `dòng-cột:thông báo` và **không tạo file `.s`**.

## Kiểm thử

`make test` làm với mỗi `tests/<tên>.kpl` có đáp án `tests/expected_output/<tên>.txt`:
dịch ra `tests/<tên>.s` → chạy RARS với dữ liệu nhập `tests/input/<tên>.txt` (nếu có) → so sánh đầu ra.

```
assign: OK
calls: OK
example1: OK
...
example4: SKIP (khong co dap an)
...
OK: 12, loi: 0
```

- Đáp án được tạo bằng máy ảo gốc `kplrun` (đã bỏ dòng `Press any key to exit...`).
- **RARS đọc mỗi lần `READI`/`READC` một dòng** (với `READC`, dòng chỉ có đúng 1 ký tự), nên file nhập ghi mỗi giá trị một dòng.
- `example4` không dịch được vì `SUM` là từ khoá (chương trình có `FUNCTION SUM`).

| Test | Nội dung | Dữ liệu vào |
|---|---|---|
| example1 | Chương trình rỗng | – |
| example2 | Giai thừa (hàm đệ quy) | – |
| example3 | Tháp Hà Nội | 4 ký tự |
| example5 | Khai báo hằng, kiểu, hàm rỗng | – |
| example6 | Phạm vi lồng nhau, tham số `VAR` | – |
| example7 | Vòng lặp FOR | – |
| example8 | Mảng 3 chiều (frame > 4 KB, offset vượt 12 bit) | `m n p`, rồi `m*n*p` số |
| example9 | Hàm/thủ tục lồng nhau, static link, gán giá trị trả về cho hàm bao ngoài | `t n` |
| swap | Gán đồng thời `a, b := b, a` | – |
| assign | Gán đồng thời nhiều biến, kiểu CHAR, phần tử mảng | – |
| sum | Biểu thức `SUM` | – |
| calls | Gọi hàm giữa biểu thức, chuyền tiếp `VAR`, static link 3 tầng, đệ quy | – |
| order | Thứ tự tính khi có hiệu ứng phụ, gấp hằng, số tức thời, so sánh đảo | – |
| deep | Biểu thức lồng 30 tầng (cần AST + Sethi–Ullman) | – |
| dup | Gán đồng thời có vế trái trùng (ghi trái sang phải, vế sau thắng) | – |
| peep | Gộp hằng `(x + 1) + 2`, tràn số, kết quả hàm dùng thẳng `a0` | – |
| regvar | Biến trong thanh ghi: hàm lá không frame, biến bị lộ ra ngoài, biến sống qua lời gọi, hơn 8 biến | – |

## Cấu trúc mã nguồn

| File | Vai trò |
|---|---|
| `reader.c`, `charcode.c` | Đọc file nguồn, phân loại ký tự |
| `scanner.c`, `token.c` | Phân tích từ vựng |
| `parser.c` | Phân tích cú pháp đệ quy xuống, gọi kiểm tra ngữ nghĩa và sinh mã |
| `symtab.c`, `semantics.c` | Bảng ký hiệu, kiểm tra ngữ nghĩa, offset trong frame |
| `ast.c` | Cây cú pháp cho biểu thức: gấp hằng, Sethi–Ullman, sinh mã từ cây |
| `rvgen.c` | Sinh hợp ngữ RISC-V: cấp thanh ghi, frame, lời gọi, vào/ra |
| `error.c`, `debug.c` | Báo lỗi, in bảng ký hiệu |
| `main.c` | Chương trình chính của `kplc` |

Các file của bản máy ảo (`codegen.c`, `instructions.c`, `interpreter/`, `tests/expected/`) không còn được build.

## Mở rộng ngôn ngữ

- **Gán đồng thời** `x, y, z := e1, e2, e3`: số biến phải bằng số biểu thức, từng cặp cùng kiểu.
- **`SUM e1, e2, ..., en`**: tổng các biểu thức nguyên. `SUM` lấy mọi dấu phẩy phía sau, nên trong danh sách đối số hay gán đồng thời phải viết `(SUM a, b)`.

## Giới hạn

- Tối đa 7 tham số mỗi chương trình con; biểu thức chỉ bị báo hết thanh ghi khi thật sự cần hơn 17 thanh ghi cùng lúc (nhờ Sethi–Ullman, lồng sâu kiểu `1+(2+(...))` chỉ cần 2).
- Lệnh rẽ nhánh nhảy được ±4 KiB: thân `IF`/`WHILE` quá dài thì RARS báo lỗi khi assemble.
- Chia cho 0 không báo lỗi (RISC-V trả về −1).
- `WRITEI` in số liền nhau, không có dấu cách (giống bản máy ảo).
