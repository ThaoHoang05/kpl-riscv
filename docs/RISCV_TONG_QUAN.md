# Tổng quan kiến trúc tập lệnh RISC-V

Tóm tắt từ `RISC-V Instruction Set Summary (1).pdf` (Phụ lục B, các bảng B.1–B.8).
Mục tiêu: nắm nhanh những gì cần để sinh mã RISC-V cho trình biên dịch KPL.

## 1. RISC-V là gì

- Kiến trúc tập lệnh (ISA) kiểu **RISC**, mở: lệnh đơn giản, độ dài cố định, chỉ lệnh load/store được truy cập bộ nhớ, mọi phép tính đều làm trên thanh ghi.
- Thiết kế **theo module**: một tập cơ sở bắt buộc, cộng thêm các phần mở rộng tuỳ chọn.

| Module | Nội dung | Bảng trong PDF |
|---|---|---|
| **RV32I** | Lệnh số nguyên cơ bản, thanh ghi 32 bit | B.1 |
| RV64I | Thêm lệnh cho thanh ghi 64 bit (`ld`, `sd`, `addw`, …) | B.2 |
| **M** | Nhân, chia, lấy dư | B.5 |
| F / D | Số thực dấu phẩy động đơn / kép | B.3 |
| C | Lệnh nén 16 bit (viết tắt của lệnh 32 bit) | B.6 |
| Zicsr / đặc quyền | `ecall`, `ebreak`, CSR, `mret`… | B.8 |

Với KPL (chỉ có INTEGER và CHAR) chỉ cần **RV32I + M** cùng `ecall` để vào/ra.

## 2. Thanh ghi

RV32I có 32 thanh ghi số nguyên `x0`–`x31`, mỗi thanh ghi 32 bit, cùng thanh ghi `PC`. Trong hợp ngữ thường dùng tên theo quy ước ABI (bảng B.4):

| Tên ABI | Thanh ghi | Công dụng | Ai lưu khi gọi hàm |
|---|---|---|---|
| `zero` | x0 | Luôn bằng 0 (ghi vào bị bỏ qua) | – |
| `ra` | x1 | Địa chỉ trả về | bên gọi |
| `sp` | x2 | Con trỏ stack | bên được gọi |
| `gp` | x3 | Con trỏ toàn cục | – |
| `tp` | x4 | Con trỏ luồng | – |
| `t0`–`t2` | x5–x7 | Tạm | bên gọi |
| `s0`/`fp` | x8 | Lưu giữ / con trỏ frame | bên được gọi |
| `s1` | x9 | Lưu giữ | bên được gọi |
| `a0`–`a1` | x10–x11 | Đối số / giá trị trả về | bên gọi |
| `a2`–`a7` | x12–x17 | Đối số | bên gọi |
| `s2`–`s11` | x18–x27 | Lưu giữ | bên được gọi |
| `t3`–`t6` | x28–x31 | Tạm | bên gọi |

Cột "Ai lưu" là quy ước gọi hàm chuẩn của RISC-V, không có trong PDF: thanh ghi `s*` phải được bên được gọi khôi phục; thanh ghi `t*`/`a*` có thể bị ghi đè.

Phần mở rộng F/D có thêm 32 thanh ghi số thực `f0`–`f31`.

## 3. Định dạng lệnh

Mọi lệnh cơ sở dài **32 bit**. Trường `op` (opcode) luôn ở bit 6:0. Các trường thanh ghi `rd`, `rs1`, `rs2` luôn nằm ở cùng vị trí trong mọi định dạng, nên phần cứng giải mã rất đơn giản.

```
 31        25 24   20 19   15 14  12 11        7 6      0
| funct7     | rs2   | rs1   |funct3| rd         | op     |  R-Type
| imm[11:0]          | rs1   |funct3| rd         | op     |  I-Type
| imm[11:5]  | rs2   | rs1   |funct3| imm[4:0]   | op     |  S-Type
| imm[12|10:5]| rs2  | rs1   |funct3| imm[4:1|11]| op     |  B-Type
| imm[31:12]                        | rd         | op     |  U-Type
| imm[20|10:1|11|19:12]             | rd         | op     |  J-Type
```

| Kiểu | Dùng cho | Ví dụ |
|---|---|---|
| R | Phép toán 2 thanh ghi | `add`, `sub`, `slt`, `mul`, `div` |
| I | Hằng 12 bit, load, `jalr`, `ecall` | `addi`, `lw`, `jalr` |
| S | Store | `sw`, `sb` |
| B | Rẽ nhánh có điều kiện (độ dời ±4 KiB) | `beq`, `blt` |
| U | Hằng 20 bit cao | `lui`, `auipc` |
| J | Nhảy không điều kiện (độ dời ±1 MiB) | `jal` |

Ngoài ra còn kiểu R4 (cho lệnh số thực có 3 toán hạng nguồn) và các kiểu lệnh nén 16 bit (CR, CI, CSS, CIW, CL, CS, CB, CJ).

**Hằng số:** hằng số luôn được **mở rộng dấu** (`SignExt`) lên 32 bit. Bit 0 của độ dời trong B/J luôn là 0 (địa chỉ lệnh chẵn), nên không được lưu.

## 4. Tập lệnh số nguyên RV32I (bảng B.1)

### Số học và logic
| Thanh ghi – thanh ghi (R) | Thanh ghi – hằng (I) | Ý nghĩa |
|---|---|---|
| `add rd, rs1, rs2` | `addi rd, rs1, imm` | cộng |
| `sub rd, rs1, rs2` | – | trừ (không có `subi`: dùng `addi` với hằng âm) |
| `and`, `or`, `xor` | `andi`, `ori`, `xori` | logic theo bit |
| `sll`, `srl`, `sra` | `slli`, `srli`, `srai` | dịch trái, dịch phải logic, dịch phải số học |
| `slt`, `sltu` | `slti`, `sltiu` | `rd = (rs1 < rs2) ? 1 : 0` (có dấu / không dấu) |

### Hằng lớn và địa chỉ
- `lui rd, upimm` → `rd = upimm << 12`.
- `auipc rd, upimm` → `rd = PC + (upimm << 12)` (dùng cho địa chỉ tương đối theo PC).

### Truy cập bộ nhớ
Địa chỉ = `rs1 + SignExt(imm)`.

| Load | Store | Kích thước |
|---|---|---|
| `lb` / `lbu` | `sb` | 1 byte (có dấu / không dấu) |
| `lh` / `lhu` | `sh` | 2 byte |
| `lw` | `sw` | 4 byte (word) |

Cú pháp: `lw rd, imm(rs1)`, `sw rs2, imm(rs1)`.

### Rẽ nhánh và nhảy
| Lệnh | Điều kiện |
|---|---|
| `beq` / `bne rs1, rs2, label` | `=` / `≠` |
| `blt` / `bge` | `<` / `≥` có dấu |
| `bltu` / `bgeu` | `<` / `≥` không dấu |
| `jal rd, label` | `rd = PC + 4; PC = label` |
| `jalr rd, rs1, imm` | `rd = PC + 4; PC = rs1 + imm` |

Không có lệnh `bgt`/`ble` thật: dùng `blt`/`bge` và đảo thứ tự toán hạng (xem lệnh giả ở mục 6).

## 5. Phần mở rộng M: nhân / chia (bảng B.5)

| Lệnh | Ý nghĩa |
|---|---|
| `mul rd, rs1, rs2` | 32 bit thấp của tích |
| `mulh`, `mulhsu`, `mulhu` | 32 bit cao của tích (có dấu / lẫn / không dấu) |
| `div`, `divu` | Thương (có dấu / không dấu) |
| `rem`, `remu` | Số dư |

Lưu ý: chia cho 0 **không** gây ngoại lệ trong RISC-V (`div` trả về −1). Nếu muốn báo lỗi `Divide by zero` như máy ảo KPL thì trình biên dịch phải tự sinh lệnh kiểm tra.

## 6. Lệnh giả (pseudoinstruction, bảng B.7)

Trình hợp dịch tự chuyển thành lệnh thật. Những lệnh hay dùng:

| Lệnh giả | Thực chất | Ý nghĩa |
|---|---|---|
| `nop` | `addi x0, x0, 0` | không làm gì |
| `li rd, imm` | `addi` hoặc `lui` + `addi` | nạp hằng (12 hoặc 32 bit) |
| `la rd, symbol` | `auipc` + `addi` | nạp địa chỉ nhãn / biến toàn cục |
| `mv rd, rs` | `addi rd, rs, 0` | chép thanh ghi |
| `neg rd, rs` | `sub rd, x0, rs` | đổi dấu |
| `not rd, rs` | `xori rd, rs, -1` | đảo bit |
| `seqz` / `snez rd, rs` | `sltiu` / `sltu` | `rd = (rs == 0)` / `(rs ≠ 0)` |
| `sltz` / `sgtz rd, rs` | `slt` | `rd = (rs < 0)` / `(rs > 0)` |
| `beqz` / `bnez rs, label` | `beq` / `bne` với `x0` | nhảy nếu = 0 / ≠ 0 |
| `bgt` / `ble rs1, rs2, label` | `blt` / `bge` đảo toán hạng | nhảy nếu > / ≤ |
| `j label` | `jal x0, label` | nhảy |
| `call label` | `jal ra, label` (hoặc `auipc` + `jalr`) | gọi hàm |
| `ret` | `jalr x0, ra, 0` | trở về |
| `jr rs` | `jalr x0, rs, 0` | nhảy tới địa chỉ trong thanh ghi |

## 7. Lệnh hệ thống (bảng B.8)

- `ecall`: chuyển quyền cho hệ điều hành / trình mô phỏng. Đây là cách để đọc/ghi số, ký tự, và kết thúc chương trình.
  Số hiệu dịch vụ (đặt trong `a7`) **phụ thuộc môi trường chạy** (RARS, Venus, Linux…) và không có trong PDF này.
- `ebreak`: dừng để chuyển sang trình gỡ lỗi.
- `csrrw`, `csrrs`, `csrrc` (và bản `…i`): đọc/ghi thanh ghi điều khiển (CSR); `mret`/`sret`/`uret`: trở về từ ngoại lệ. KPL không cần tới.

## 8. Các phần còn lại trong PDF

- **RV64I (B.2):** thanh ghi 64 bit; thêm `ld`/`sd`/`lwu`; các lệnh có đuôi `w` (`addw`, `subw`, `slliw`…) chỉ tính trên 32 bit thấp rồi mở rộng dấu.
- **F/D (B.3):** `fadd`, `fsub`, `fmul`, `fdiv`, `fsqrt`, `fmadd`…, so sánh `feq`/`flt`/`fle`, chuyển đổi `fcvt.*`, load/store `flw`/`fsw`/`fld`/`fsd`. Có trường `rm` chọn chế độ làm tròn.
- **C (B.6):** lệnh 16 bit, mỗi lệnh tương đương một lệnh 32 bit (ví dụ `c.addi`, `c.lw`, `c.j`, `c.mv`, `c.ret` = `c.jr ra`). Các thanh ghi `rd'`/`rs1'`/`rs2'` chỉ chọn được trong x8–x15. Trình hợp dịch thường tự nén; trình biên dịch không cần sinh trực tiếp.

## 9. Áp dụng trong kplc

`kplc` sinh mã RISC-V riêng, không dịch 1:1 từ lệnh máy ảo ngăn xếp cũ:

- Biểu thức được tính trong thanh ghi; biến nằm trong frame trên stack, truy cập bằng `lw`/`sw` qua `s0` (fp).
- Gọi chương trình con bằng `jal`/`ret`, đối số qua `a0`–`a6`, static link qua `t2`.
- Điều kiện dịch thành một lệnh rẽ nhánh (`beq`, `bne`, `blt`, `bge`).
- Vào/ra bằng `ecall` theo dịch vụ của RARS: 1, 5, 10, 11, 12.
- Máy ảo đánh địa chỉ theo **ô**, còn RISC-V theo **byte** (1 word = 4 byte), nên mọi offset của bảng ký hiệu được nhân 4.

Chi tiết (vai trò thanh ghi, frame, cất ngữ cảnh, đánh giá lệnh giả): [`SINH_MA_RISCV.md`](SINH_MA_RISCV.md).
