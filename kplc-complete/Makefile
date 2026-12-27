CFLAGS = -c -Wall
CC = gcc

OBJS = main.o parser.o scanner.o reader.o charcode.o token.o error.o symtab.o semantics.o debug.o rvgen.o ast.o

# RARS de chay file .s. Mac dinh dung Java cai tren Windows, goi tu WSL.
# Doi khi can, vd:  make test JAVA=java RARS=~/rars1_6.jar
JAVA ?= /mnt/c/Program Files/Java/jdk-25.0.4.1/bin/java.exe
RARS ?= /mnt/c/Users/HP/Downloads/rars1_6.jar

# java.exe cua Windows can duong dan dang Windows
RARS_RUN = case "$(JAVA)" in *.exe) p() { wslpath -w "$$1"; };; *) p() { echo "$$1"; };; esac; \
	rars() { timeout 60 "$(JAVA)" -jar "$$(p "$(RARS)")" nc me "$$(p "$$1")"; }

all: kplc

kplc: ${OBJS}
	${CC} ${OBJS} -o kplc

%.o: %.c
	${CC} ${CFLAGS} $<

# Sua file .h thi dich lai tat ca
${OBJS}: *.h

.PHONY: all test bench run clean

# Dich moi tests/*.kpl co dap an trong tests/expected_output/, chay bang RARS
# (du lieu nhap: tests/input/<ten>.txt neu co) va so sanh ket qua.
# RARS doc moi lan READI/READC mot dong, nen file nhap ghi moi gia tri mot dong.
# Thong bao cua RARS (loi khi chay, "Program terminated...") di ra stderr.
test: kplc
	@$(RARS_RUN); pass=0; fail=0; \
	for f in tests/*.kpl; do \
	  name=`basename $$f .kpl`; exp=tests/expected_output/$$name.txt; \
	  [ -f $$exp ] || { echo "$$name: SKIP (khong co dap an)"; continue; }; \
	  in=tests/input/$$name.txt; [ -f $$in ] || in=/dev/null; \
	  rm -f tests/$$name.s; \
	  ./kplc $$f tests/$$name.s > tests/$$name.log; \
	  if [ ! -f tests/$$name.s ]; then echo "$$name: COMPILE ERROR"; cat tests/$$name.log; fail=$$((fail+1)); \
	  elif rars tests/$$name.s < $$in > tests/$$name.out 2> tests/$$name.err && cmp -s tests/$$name.out $$exp; then echo "$$name: OK"; pass=$$((pass+1)); \
	  else echo "$$name: DIFFERENT"; diff tests/$$name.out $$exp | head -10; grep -v -e '^$$' -e 'terminated by calling exit' tests/$$name.err; fail=$$((fail+1)); fi; \
	  rm -f tests/$$name.log tests/$$name.err; \
	done; echo "OK: $$pass, loi: $$fail"; [ $$fail -eq 0 ]

# Dem so lenh THUC THI (tuy chon ic cua RARS) cua moi test co dap an.
# Chi dem, khong so dau ra (da co make test). RARS in so lenh ra stderr.
# kplc im lang khi dich thanh cong, nen co thong bao nghia la co loi.
bench: kplc
	@$(RARS_RUN); total=0; \
	for f in tests/*.kpl; do \
	  name=`basename $$f .kpl`; [ -f tests/expected_output/$$name.txt ] || continue; \
	  in=tests/input/$$name.txt; [ -f $$in ] || in=/dev/null; \
	  msg=`./kplc $$f tests/$$name.s`; \
	  if [ -n "$$msg" ]; then echo "$$name: COMPILE ERROR $$msg"; continue; fi; \
	  n=`timeout 120 "$(JAVA)" -jar "$$(p "$(RARS)")" nc me ic "$$(p tests/$$name.s)" < $$in 2>&1 >/dev/null | tr -d '\r' | grep -E '^[0-9]+$$' | tail -1`; \
	  printf "%-10s %10s\n" $$name $$n; total=$$((total + n)); \
	done; printf "%-10s %10s\n" TONG $$total

# Dich va chay mot chuong trinh:  make run F=tests/example2.kpl
run: kplc
	./kplc $(F) out.s
	@$(RARS_RUN); rars out.s

clean:
	rm -f *.o *~ kplc kplc.exe out.s tests/*.s tests/*.out tests/*.log tests/*.err
