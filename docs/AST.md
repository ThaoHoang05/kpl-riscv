# `ast.h` / `ast.c` — cây cú pháp cho biểu thức

Tài liệu này giải thích AST dùng để làm gì, nó nằm ở đâu trong trình biên dịch, ý tưởng thiết kế, và từng hàm làm việc gì. Tầng ngay phía dưới AST là `rvgen`: xem [RVGEN.md](RVGEN.md).

Các ví dụ hợp ngữ dưới đây là mã `kplc` sinh thật. Biến đơn được `rvgen` giữ trong thanh ghi `s4–s11` (RVGEN.md mục 4.12), nên đọc biến không sinh lệnh nào; mảng vẫn nằm trong bộ nhớ (`lw`/`sw`). AST không phụ thuộc vào chuyện đó: nó chỉ gọi `rvLoad`, `rvBinary`…, còn `rvgen` quyết định dùng thanh ghi nào.

---

## 1. Vai trò

Trình biên dịch gốc của môn học dịch **một lượt**: parser đọc tới đâu thì sinh mã tới đó. Với biểu thức, cách này có ba điểm yếu:

1. **Không gấp hằng được.** Đọc tới `2` trong `2 * 3` thì đã phải sinh `li` cho `2`, chưa biết phía sau là hằng.
2. **Không chọn được số tức thời.** `x + 1` bắt buộc thành `li t1, 1` + `add`, thay vì một lệnh `addi`.
3. **Không chọn được thứ tự tính.** Luôn tính trái trước phải. Với `1+(2+(3+…))`, mọi vế trái phải nằm chờ trong thanh ghi, nên biểu thức lồng sâu làm **hết 17 thanh ghi**.

`ast` giải quyết bằng cách **tách biểu thức ra thành hai bước**:

```
parser ──dựng cây──▶ Node ──astGen*: duyệt cây──▶ rvgen (rvPushConst, rvBinary, rvAddImm, …)
```

- Bước 1 (lúc parse): `compileExpression/Term/Factor/LValue/Indexes/Arguments` trong `parser.c` **không sinh mã**, chỉ dựng cây `Node`. Gấp hằng làm ngay trong lúc dựng.
- Bước 2 (khi câu lệnh cần giá trị): parser gọi `astGenExpr`, `astGenCondition`… Lúc này cả cây đã có, nên chọn được thứ tự tính và dạng lệnh tốt nhất.
- Xong câu lệnh, parser gọi `astFree`. Cây chỉ sống trong một câu lệnh.

**Phạm vi:** AST chỉ dùng cho **biểu thức** (kể cả điều kiện, chỉ số mảng, đối số). **Câu lệnh** (`IF`, `WHILE`, `FOR`, gán, khung chương trình con) vẫn sinh mã một lượt, gọi thẳng `rvgen`. Biểu thức là nơi có lợi lớn nhất; câu lệnh không có gì để sắp xếp lại.

**Hợp đồng với phần còn lại:** `astGenExpr(n)` sinh mã và **đẩy đúng một thanh ghi** chứa kết quả lên ngăn xếp thanh ghi của `rvgen`, giống hệt kiểu cũ. Vì vậy phần câu lệnh dùng lại nguyên các hàm `rvStore`, `rvJumpIfFalse`… mà không phải sửa.

---

## 2. Cấu trúc nút (`ast.h`)

Một `struct Node_` dùng chung cho mọi loại nút:

| Trường | Nghĩa |
|---|---|
| `kind` | loại nút (bảng dưới) |
| `value` | giá trị của `N_CONST` |
| `op` | phép toán của `N_BIN`: `RV_ADD`, `RV_SUB`, `RV_MUL`, `RV_DIV` |
| `obj` | `Object*` trong symtab: biến / tham số / hàm của `N_VAR`, `N_CALL` |
| `left`, `right` | con của `N_NEG` (chỉ `left`) và `N_BIN` |
| `kids`, `kidCount` | `N_VAR`: các biểu thức chỉ số; `N_CALL`: các đối số |
| `kidInfo` | `N_VAR`: kích thước phần tử (word) ở mỗi chiều; `N_CALL`: 1 nếu đối số là tham số `VAR` |
| `need` | số thanh ghi cần để tính nút (Sethi–Ullman, mục 4) |
| `hasCall` | cây con có lời gọi hàm (có thể có hiệu ứng phụ, mục 5) |

| Loại | Ý nghĩa | Ví dụ KPL |
|---|---|---|
| `N_CONST` | hằng số nguyên (hằng ký tự cũng thành số) | `5`, `'a'`, hằng `CONST N = 10` |
| `N_VAR` | đọc biến, tham số, giá trị trả về của hàm, phần tử mảng | `x`, `a(.i.)(.j.)` |
| `N_NEG` | đổi dấu | `- x` |
| `N_BIN` | phép toán hai ngôi | `x + y`, `a * 2` |
| `N_CALL` | gọi hàm người dùng, `READI`, `READC`, hoặc thủ tục (`CALL`) | `F(x, y)` |

`SUM e1, e2, …` không có nút riêng: parser dựng thành chuỗi `N_BIN` cộng, nên được hưởng mọi tối ưu của phép cộng.

Ví dụ: `a(.i + 1.) * 2 - F(x)` thành

```
              N_BIN (−)
             /         \
        N_BIN (*)      N_CALL F
        /      \           |
  N_VAR a     N_CONST 2   N_VAR x
     |
  N_BIN (+)
   /     \
N_VAR i  N_CONST 1
```

---

## 3. Dựng cây và tối ưu lúc dựng

### 3.1 Hàm dựng

| Hàm | Việc |
|---|---|
| `newNode(kind)` | `calloc` một nút, `need = 1` |
| `astConst(v)` | nút hằng |
| `astVar(obj)` | nút biến; chỉ số được gắn sau bằng `astAddKid` |
| `astCall(sub)` | nút gọi, `hasCall = 1`; đối số gắn sau bằng `astAddKid` |
| `astAddKid(parent, kid, info)` | gắn con (chỉ số hoặc đối số), cộng dồn `hasCall` và tính lại `need` |
| `astNeg(e)` | nếu `e` là hằng thì đổi dấu luôn, không tạo nút |
| `astBin(op, l, r)` | tạo nút hai ngôi, **sau khi** thử các luật rút gọn dưới đây |
| `astFree(n)` | giải phóng đệ quy cả cây |

### 3.2 Các luật rút gọn trong `astBin`

Áp dụng **ngay khi dựng**, từ dưới lên, nên cây con luôn đã được rút gọn trước khi ghép vào cha:

| Luật | Ví dụ | Ghi chú |
|---|---|---|
| Gấp hằng | `2 * 3 + 1` → `7` | tính bằng số `unsigned` để tràn số giống hệt máy (module 2³²); **không gấp** `x / 0` (để parser báo lỗi) và `INT_MIN / -1` |
| Gộp chuỗi hằng | `(x + 1) + 2` → `x + 3`; `(x + 2) - 1` → `x + 1` | `(x ± c1) ± c2` → `x + (c1 ± c2)`, cũng module 2³² |
| Phần tử trung hoà | `x + 0`, `x - 0`, `x * 1`, `x / 1`, `0 + x`, `1 * x` → `x` | |

Có một luật cố ý **không** làm: `x * 0` → `0`. Nếu `x` là một lời gọi hàm thì phép rút gọn này sẽ bỏ mất lời gọi, cùng với hiệu ứng phụ của nó.

Vì gấp hằng diễn ra trước, parser kiểm tra lỗi trên cây đã rút gọn:
- `compileTerm2`: vế phải của `/` là hằng 0 (kể cả `x / (2 - 2)`) → lỗi *Division by constant zero*;
- `compileIndexes`: chỉ số là hằng `< 0` hoặc `> n` → lỗi *Constant array index out of range*.

---

## 4. Đánh số Sethi–Ullman (`need`)

**Ý tưởng:** muốn tính `l op r`, ta tính một nhánh trước rồi **giữ kết quả của nó trong một thanh ghi** trong lúc tính nhánh kia. Nếu tính nhánh "nặng" (cần nhiều thanh ghi) trước, lúc tính nhánh "nhẹ" chỉ cần giữ thêm một thanh ghi. Làm ngược lại thì lúc tính nhánh nặng phải giữ thêm một thanh ghi.

`need(n)` = số thanh ghi tối thiểu để tính `n`. Tính trong `astBin` và `astAddKid`:

| Nút | `need` |
|---|---|
| `N_CONST`, `N_VAR` không chỉ số | 1 |
| `N_NEG` | `need(con)` |
| `N_BIN` có dạng số tức thời (mục 6) | `need(nhánh còn lại)`, vì hằng không chiếm thanh ghi |
| `N_BIN` được phép đổi thứ tự | `need(l) == need(r) ? need(l) + 1 : max(need(l), need(r))` |
| `N_BIN` **không** được đổi thứ tự | `max(need(l), need(r) + 1)`, vì phải giữ kết quả trái trong lúc tính phải |
| `N_VAR` có chỉ số | `max(…, 1 + need(chỉ số))`, vì thanh ghi cơ sở đang giữ địa chỉ |
| `N_CALL` | đối số thứ `i` tính khi `i` đối số trước đang chờ: `max(…, i + need(đối số i))` |

**Khi sinh mã** (`genBin`): nếu được phép đổi và `need(r) > need(l)` thì tính phải trước, rồi gọi `rvBinary(op, 1)` để `rvgen` vẫn ghép đúng `trái op phải`.

Ví dụ `x := a(.1.) - (a(.2.) * (a(.3.) - a(.4.)))` (`a` là mảng, nằm trong bộ nhớ; `x` trong thanh ghi `s11`):

```asm
    lw   t0, 28(s0)        # a(.3.)   nhánh sâu nhất tính trước
    lw   t1, 32(s0)        # a(.4.)
    sub  t0, t0, t1        # a(.3.) - a(.4.)
    lw   t1, 24(s0)        # a(.2.)
    mul  t0, t1, t0        # a(.2.) * (...)     rvBinary(op, 1): trái là t1
    lw   t1, 20(s0)        # a(.1.)
    sub  s11, t1, t0       # a(.1.) - (...)     rvBinary(op, 1); peephole ghi thẳng vào x
```

Chỉ dùng 2 thanh ghi tạm. Tính trái trước như bản cũ thì cần 4 (`a(.1.)`, `a(.2.)`, `a(.3.)` chờ trong lúc nạp `a(.4.)`). Test `deep.kpl` lồng 30 tầng `x+(x+(…))`: bản cũ báo hết thanh ghi, bản có AST chỉ dùng `t0`, `t1`. Từ khi `x` nằm trong thanh ghi (`s11`), chỉ còn dùng `t0`.

---

## 5. Giữ đúng ngữ nghĩa khi đổi thứ tự (`canSwap`, `hasCall`)

Hàm KPL có thể **thay đổi biến** (qua tham số `VAR` hoặc biến của phạm vi ngoài), và `READI`/`READC` đọc dữ liệu nhập. Nếu đổi thứ tự tính thì kết quả có thể khác. Ví dụ, `F` tăng `x` qua tham số VAR:

```pascal
y := x + F(x);     (* trái trước: x cũ + F;  phải trước: x mới + F *)
```

Trong `order.kpl`, `BUMP(VAR v)` tăng `v` thêm 10 rồi trả về `v`. Với `x = 1`, `y := x + BUMP(x)` tính trái trước cho `1 + 11 = 12`; tính phải trước sẽ cho `11 + 11 = 22`.

Máy ảo gốc luôn tính trái trước phải, nên `ast` giữ đúng thứ tự đó **bất cứ khi nào có thể có hiệu ứng phụ**:

```c
canSwap(l, r) = (!l->hasCall && !r->hasCall) || l là hằng || r là hằng
```

- `hasCall` = 1 ở `N_CALL` (kể cả `READI`, `READC`) và lan lên mọi nút cha.
- Hằng không đọc, không ghi gì, nên đổi chỗ với hằng luôn an toàn.
- Cùng luật đó áp dụng cho điều kiện (`astGenCondition`).

Test `order.kpl` kiểm tra đúng các trường hợp này: hàm sửa biến qua tham số VAR (`BUMP`), hàm sửa biến của chương trình chính (`G`), và lời gọi đứng ở vế trái hoặc vế phải. Kết quả giống hệt bản chưa có AST.

Ví dụ `(x + y) * (x - F(y))` (`x` trong `s11`, `y` trong `s10`): nhánh phải nặng hơn, nhưng có lời gọi, nên **vẫn tính trái trước**. `x + y` nằm chờ trong `t0`, và `rvgen` cất nó quanh `jal`:

```asm
    add  t0, s11, s10      # x + y, tính trước dù nhánh phải nặng hơn
    mv   a0, s10           # đối số y
    addi sp, sp, -12       # cất t0 (x + y), s10 (y còn dùng sau), s11 (x đang chờ phép -)
    sw   t0, 0(sp)
    sw   s10, 4(sp)
    sw   s11, 8(sp)
    mv   t2, s0
    jal  ra, F_1
    lw   t0, 0(sp)
    lw   s10, 4(sp)
    lw   s11, 8(sp)
    addi sp, sp, 12
    sub  t1, s11, a0       # x - F(y)
    mul  t0, t0, t1
```

---

## 6. Hằng làm số tức thời (`immForm`)

`immForm(n, &operand, &imm)` xem một nút `N_BIN` có viết được thành **một lệnh có số tức thời** không. Nếu được, nó trả về nhánh cần tính (`operand`):

| Dạng | Lệnh | Điều kiện |
|---|---|---|
| `x + c`, `c + x` | `addi r, r, c` | `c` vừa 12 bit |
| `x - c` | `addi r, r, -c` | `-c` vừa 12 bit |
| `x * 2^k`, `2^k * x` | `slli r, r, k` | `k ≥ 1` |
| `0 - x` | `neg r, r` | |

Ngoài ra còn ba chỗ hằng không cần thanh ghi riêng:
- **`astGenOperand`**: hằng 0 thành thanh ghi `zero`, không sinh lệnh (`x := 0` → `sw zero, …` hoặc `mv s11, zero`; `IF x = 0` → `bne s11, zero, …`).
- **Chỉ số mảng hằng** (`astGenLValue`): cộng thẳng `chỉ số × 4 × kích thước phần tử` vào offset của `LValue`, nên `a(.3.)` chỉ là `lw t0, 32(s0)`.
- **Điều kiện hằng** (`astGenCondition`): cả hai vế là hằng thì biết ngay lúc dịch. Điều kiện luôn đúng thì không sinh lệnh nào; luôn sai thì sinh `j` thẳng tới nhãn sai.

Không có `div` theo luỹ thừa 2 bằng dịch phải: `srai` làm tròn về −∞, còn `div` làm tròn về 0, nên kết quả khác nhau với số âm.

Ví dụ `x := 2 * 3 + a * 8 - (b + 0) * 1`:
- dựng cây: `2 * 3` → `6`; `b + 0` → `b`; `b * 1` → `b`; còn lại `(6 + a * 8) - b`;
- sinh mã: `a * 8` → `slli`, `6 + …` → `addi`.

```asm
    slli t0, s11, 3        # a * 8          (a trong s11)
    addi t0, t0, 6         # 6 + ...
    sub  s7, t0, s10       # ... - b, ghi thẳng vào x (s7)
```

---

## 7. Các hàm sinh mã

| Hàm | Gọi từ | Việc |
|---|---|---|
| `astGenExpr(n)` | `ast.c` (đệ quy), `parser.c` (qua `astGenOperand`) | sinh mã cho `n`, đẩy 1 thanh ghi. `N_CONST` → `rvPushConst`; `N_VAR` → `astGenLValue` + `rvLoadFree`; `N_NEG` → `rvNeg`; `N_BIN` → `genBin`; `N_CALL` → `astGenCall` |
| `astGenOperand(n)` | gán, `FOR`, điều kiện, đối số | như `astGenExpr`, nhưng hằng 0 → `rvPushZero` (dùng thẳng `zero`) |
| `genBin(n)` | `astGenExpr` | thử `immForm` trước; không được thì chọn thứ tự theo `need` + `canSwap`, rồi `rvBinary(op, swapped)` |
| `astGenLValue(n, lv)` | vế trái của gán, biến `FOR`, `N_VAR`, đối số VAR | `rvLValueOf` rồi từng chỉ số: hằng thì cộng vào offset, không thì `astGenExpr` + `rvIndex` |
| `astGenArgs(call)` | `astGenCall` | lần lượt từng đối số, trái → phải: tham số VAR thì `astGenLValue` + `rvPushAddress` (truyền địa chỉ), tham số giá trị thì `astGenOperand` |
| `astGenCall(call)` | `astGenExpr`, câu lệnh `CALL` | đẩy đối số, rồi: `READI`/`READC`/`WRITEI`/`WRITEC`/`WRITELN` → hàm vào/ra của `rvgen`; còn lại → `rvCall` |
| `astGenCondition(l, op, r, L)` | `IF`, `WHILE` | điều kiện hằng thì quyết định luôn; không thì tính hai vế (đổi thứ tự nếu được, kèm `swapComparator`: `a < b` ⇔ `b > a`) rồi `rvJumpIfFalse` |
| `swapComparator(op)` | `astGenCondition` | đổi `<`↔`>`, `<=`↔`>=`; `=`, `!=` giữ nguyên |

Ví dụ điều kiện `IF x - 1 > y * 4 THEN …`: hai vế đều thành một lệnh số tức thời, và `>` thành `bge` với toán hạng đảo:

```asm
    addi t0, s11, -1       # x - 1
    slli t1, s10, 2        # y * 4
    bge  t1, t0, L2        # nhảy khi  y*4 >= x-1, tức khi điều kiện sai
```

---

## 8. Vòng đời của một câu lệnh

`x := a(.i + 1.) * 2 - F(x)` đi qua các bước:

1. `compileAssignSt` gọi `compileLValue(&n)`, dựng `N_VAR x`, rồi `astGenLValue` lấy chỗ của `x` (biến trong thanh ghi: `LValue.reg = s11`; trong bộ nhớ: `(s0, 16)`). Chưa sinh lệnh nào. Sau đó `astFree`.
2. `compileExpression(&n)` dựng cả cây vế phải (hình ở mục 2). `i + 1` đã thành `N_BIN` có dạng `addi`; `* 2` có dạng `slli`.
3. `astGenOperand(n)` duyệt cây và gọi `rvgen`. `F(x)` có lời gọi, nên giữ thứ tự trái trước phải.
4. `rvStore` / `rvStoreMany` ghi kết quả. Kiểm tra kiểu đã làm xong ở bước 2.
5. `astFree(n)`.

---

## 9. Kết quả

| Đo trên | Trước AST | Sau AST | + peephole (`rvgen`) | + biến trong thanh ghi (`rvgen`) |
|---|---:|---:|---:|---:|
| Số lệnh thực thi, 13 test (như `MO_TA_DU_AN.md` 12.2) | 11 970 | 11 323 | 10 649 | **9 247** |
| `calls` (thực thi) | 6 132 | 5 865 | 5 505 | 5 202 |
| `deep` (lồng 30 tầng) | *hết thanh ghi* | 2 thanh ghi tạm | 2 thanh ghi tạm | 1 thanh ghi tạm |

Hai cột cuối là tối ưu của `rvgen`, không phải của AST, nhưng chúng dựa vào việc AST đã giảm số thanh ghi tạm: thanh ghi tạm cấp từ đầu bể, nên cuối bể còn chỗ cho 8 biến. Chi tiết từng test: `MO_TA_DU_AN.md` mục 9.6, 9.7, 9.8, 12.2.

---

## 10. Giới hạn

- Không loại biểu thức con chung: `n * F(n - 1)` nạp `n` hai lần.
- Phần tử mảng vẫn được nạp lại từ bộ nhớ ở mỗi lần dùng (biến đơn thì `rvgen` đã giữ trong thanh ghi).
- `need` không tính tới chi phí cất thanh ghi quanh lời gọi. Nó chỉ tối thiểu số thanh ghi, chưa tối thiểu số lệnh `sw`/`lw` quanh `jal`.
- Gộp hằng chỉ cho cộng/trừ theo chuỗi bên trái (`(x + 1) + 2`). `1 + (x + 2)` hay `(x * 2) * 3` chưa gộp.
