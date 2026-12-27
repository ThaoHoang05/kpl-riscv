/*
 * Bo sinh ma hop ngu RISC-V (RV32IM) cho KPL. Xem mo ta trong rvgen.h.
 */

#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include <string.h>
#include "rvgen.h"
#include "reader.h"
#include "error.h"

extern SymTab* symtab;
extern Token* currentToken;

/******************* Bo dem van ban hop ngu ******************************/

static char* text = NULL;
static size_t textLen = 0, textCap = 0;

static void append(const char* fmt, va_list ap) {
  va_list ap2;
  int n;

  va_copy(ap2, ap);
  n = vsnprintf(NULL, 0, fmt, ap2);
  va_end(ap2);
  if (textLen + n + 1 > textCap) {
    textCap = (textLen + n + 1) * 2;
    text = (char*) realloc(text, textCap);
  }
  vsnprintf(text + textLen, n + 1, fmt, ap);
  textLen += n;
}

// Vi tri dau dong cua lenh vua sinh; -1 neu sau do da co nhan/chu thich
// (khong duoc sua lenh dung truoc nhan vi co the nhay toi nhan tu cho khac)
static long lastInstr = -1;

static void raw(const char* fmt, ...) {
  va_list ap;
  va_start(ap, fmt);
  append(fmt, ap);
  va_end(ap);
}

static void out(const char* fmt, ...) {
  va_list ap;
  lastInstr = -1;
  va_start(ap, fmt);
  append(fmt, ap);
  va_end(ap);
}

// Mot lenh, thut le 4 dau cach
static void emit(const char* fmt, ...) {
  va_list ap;
  lastInstr = (long) textLen;
  raw("    ");
  va_start(ap, fmt);
  append(fmt, ap);
  va_end(ap);
  raw("\n");
}

// Cac lenh ghi vao toan hang dau tien (rd)
static int writesRd(const char* op, size_t len) {
  static const char* OPS[] = { "lw", "li", "mv", "add", "sub", "mul", "div", "addi", "slli", "neg" };
  size_t i;
  for (i = 0; i < sizeof(OPS) / sizeof(OPS[0]); i++)
    if (strlen(OPS[i]) == len && strncmp(OPS[i], op, len) == 0) return 1;
  return 0;
}

// mv rd, rs voi rs la thanh ghi tam bi giai phong ngay sau lenh nay.
// Neu lenh lien truoc ghi vao rs thi doi dich cua lenh do thanh rd va bo mv:
//   addi t1, t1, -1 ; mv a0, t1   ->  addi a0, t1, -1
//   mv t0, a0 ; mv a0, t0         ->  (bo ca hai: a0 da chua gia tri)
static void moveFromDying(const char* rd, const char* rs) {
  char* line;
  char* op;
  char* dst;
  size_t opLen, dstLen, rdLen = strlen(rd), rsLen = strlen(rs);
  char rest[128];

  if (strcmp(rd, rs) == 0) return;
  if (lastInstr >= 0) {
    line = text + lastInstr;
    op = line + 4;
    opLen = strcspn(op, " ");
    dst = op + opLen + strspn(op + opLen, " ");
    dstLen = strcspn(dst, ",\n");
    if (writesRd(op, opLen) && dstLen == rsLen && strncmp(dst, rs, rsLen) == 0
        && strlen(dst + dstLen) < sizeof(rest)) {
      // "mv rs, rd" roi "mv rd, rs": rd van giu nguyen gia tri, bo lenh truoc
      if (opLen == 2 && strncmp(op, "mv", 2) == 0
          && strncmp(dst + dstLen, ", ", 2) == 0 && strncmp(dst + dstLen + 2, rd, rdLen) == 0
          && dst[dstLen + 2 + rdLen] == '\n') {
        textLen = (size_t) lastInstr;
        text[textLen] = '\0';
        lastInstr = -1;
        return;
      }
      strcpy(rest, dst + dstLen);
      textLen = (size_t) (dst - text);
      raw("%s%s", rd, rest);
      return;
    }
  }
  emit("mv   %s, %s", rd, rs);
}

static void internalError(const char* msg) {
  fprintf(stderr, "kplc: internal error: %s\n", msg);
  exit(1);
}

/******************* Thanh ghi ******************************/

// Be thanh ghi tam. Trong ma do kplc sinh ra, moi thanh ghi trong be deu do
// ben goi cat truoc jal va nap lai sau jal (ke ca s1..s11).
static const char* POOL[] = {
  "t0", "t1", "t3", "t4", "t5", "t6",
  "s1", "s2", "s3", "s4", "s5", "s6", "s7", "s8", "s9", "s10", "s11"
};
#define POOL_SIZE ((int) (sizeof(POOL) / sizeof(POOL[0])))

static int used[POOL_SIZE];
static int regStack[POOL_SIZE];
static int regTop = 0;

#define REG_S0   (-1)   // co so la s0 (LValue.base)
#define REG_ZERO (-2)   // hang 0 chi de doc: thanh ghi zero

static const char* R(int r) {
  if (r == REG_ZERO) return "zero";
  return r < 0 ? "s0" : POOL[r];
}

static int allocReg(void) {
  int i;
  for (i = 0; i < POOL_SIZE; i++)
    if (!used[i]) {
      used[i] = 1;
      return i;
    }
  error(ERR_OUT_OF_REGISTERS, currentToken->lineNo, currentToken->colNo);
  return -1;
}

static void freeReg(int r) {
  if (r >= 0) used[r] = 0;
}

static void push(int r) {
  regStack[regTop++] = r;
}

static int pop(void) {
  if (regTop == 0) internalError("register stack underflow");
  return regStack[--regTop];
}

static int fitsImm12(int v) {
  return v >= -2048 && v <= 2047;
}

// rd = rs + imm (a7 lam thanh ghi nhap khi imm vuot 12 bit)
static void addImm(const char* rd, const char* rs, int imm) {
  if (fitsImm12(imm))
    emit("addi %s, %s, %d", rd, rs, imm);
  else {
    emit("li   a7, %d", imm);
    emit("add  %s, %s, a7", rd, rs);
  }
}

// lw/sw reg, offset(base)
static void memOp(const char* op, const char* reg, int offset, const char* base) {
  if (fitsImm12(offset))
    emit("%-4s %s, %d(%s)", op, reg, offset, base);
  else {
    emit("li   a7, %d", offset);
    emit("add  a7, a7, %s", base);
    emit("%-4s %s, 0(a7)", op, reg);
  }
}

// Thanh ghi tam r sap bi doc lan cuoi roi giai phong. Neu lenh lien truoc la
// "mv r, X" thi bo lenh do va doc thang X:  mv t1, a0 ; mul t0, t0, t1  ->  mul t0, t0, a0
static const char* readDying(int r) {
  static char src[8];
  char want[16];
  char* line;
  size_t n, k;

  if (r < 0 || lastInstr < 0) return R(r);
  line = text + lastInstr;
  n = (size_t) sprintf(want, "    mv   %s, ", R(r));
  if (strncmp(line, want, n) != 0) return R(r);
  k = strcspn(line + n, "\n");
  if (k == 0 || k >= sizeof(src)) return R(r);
  memcpy(src, line + n, k);
  src[k] = '\0';
  textLen = (size_t) lastInstr;
  text[textLen] = '\0';
  lastInstr = -1;
  return src;
}

/******************* Khoi tao / ghi file ******************************/

static int labelCount = 0;

void rvInit(void) {
  textLen = 0;
  labelCount = 0;
  regTop = 0;
  memset(used, 0, sizeof(used));
  out(".text\n");
  emit("j    main");
}

int rvSave(char* fileName) {
  FILE* f = fopen(fileName, "w");
  if (f == NULL) return IO_ERROR;
  rvPrint(f);
  fclose(f);
  return IO_SUCCESS;
}

void rvPrint(FILE* f) {
  if (textLen > 0) fwrite(text, 1, textLen, f);
}

void rvClean(void) {
  free(text);
  text = NULL;
  textLen = textCap = 0;
}

/******************* Nhan va nhay ******************************/

int rvNewLabel(void) {
  return ++labelCount;
}

void rvLabel(int label) {
  out("L%d:\n", label);
}

void rvJump(int label) {
  emit("j    L%d", label);
}

static void subLabelName(Object* sub, char* buf) {
  int id = (sub->kind == OBJ_FUNCTION) ? sub->funcAttrs->codeAddress : sub->procAttrs->codeAddress;
  sprintf(buf, "%s_%d", sub->name, id);
}

/******************* Frame ******************************/

static Scope* scopeOf(Object* owner) {
  switch (owner->kind) {
  case OBJ_FUNCTION: return owner->funcAttrs->scope;
  case OBJ_PROCEDURE: return owner->procAttrs->scope;
  default: return owner->progAttrs->scope;
  }
}

void rvBlockBegin(Object* owner) {
  Scope* scope = scopeOf(owner);
  int frameBytes = 4 * scope->frameSize;
  char name[MAX_IDENT_LEN + 16];
  char argReg[12];
  ObjectNode* node;
  int i = 0;

  if (regTop != 0) internalError("registers in use at block start");

  if (owner->kind == OBJ_PROGRAM) {
    out("\n# PROGRAM %s\n", owner->name);
    out("main:\n");
    addImm("sp", "sp", -frameBytes);
    emit("mv   s0, sp");
    return;
  }

  node = (owner->kind == OBJ_FUNCTION) ? owner->funcAttrs->paramList : owner->procAttrs->paramList;
  subLabelName(owner, name);
  out("\n# %s %s\n", owner->kind == OBJ_FUNCTION ? "FUNCTION" : "PROCEDURE", owner->name);
  out("%s:\n", name);
  addImm("sp", "sp", -frameBytes);
  emit("sw   s0, 4(sp)");      // dynamic link
  emit("sw   ra, 8(sp)");      // dia chi tra ve
  emit("sw   t2, 12(sp)");     // static link do ben goi truyen qua t2
  emit("mv   s0, sp");
  for (; node != NULL; node = node->next, i++) {
    if (i >= MAX_PARAMS)
      error(ERR_TOO_MANY_PARAMETERS, currentToken->lineNo, currentToken->colNo);
    sprintf(argReg, "a%d", i);
    memOp("sw", argReg, 4 * node->object->paramAttrs->localOffset, "s0");   // cat tham so vao frame
  }
}

void rvBlockEnd(Object* owner) {
  Scope* scope = scopeOf(owner);
  int i;

  if (regTop != 0) internalError("register stack not empty at block end");
  for (i = 0; i < POOL_SIZE; i++)
    if (used[i]) internalError("register leaked at block end");

  if (owner->kind == OBJ_PROGRAM) {
    emit("li   a7, 10");
    emit("ecall");
    return;
  }
  if (owner->kind == OBJ_FUNCTION)
    emit("lw   a0, 0(s0)");      // gia tri tra ve
  emit("lw   ra, 8(s0)");
  addImm("sp", "s0", 4 * scope->frameSize);
  emit("lw   s0, 4(s0)");
  emit("ret");
}

/******************* Truy cap o nho ******************************/

static int nestedLevel(Scope* scope) {
  int level = 0;
  Scope* tmp = symtab->currentScope;
  while (tmp != scope) {
    tmp = tmp->outer;
    level++;
  }
  return level;
}

// Thanh ghi chua base cua frame thuoc 'scope': -1 (s0) neu la pham vi hien tai,
// nguoc lai di theo static link 'level' lan
static int frameBase(Scope* scope) {
  int level = nestedLevel(scope);
  int r;

  if (level == 0) return -1;
  r = allocReg();
  emit("lw   %s, 12(s0)", R(r));
  while (--level > 0)
    emit("lw   %s, 12(%s)", R(r), R(r));
  return r;
}

void rvLValueOf(Object* obj, LValue* lv) {
  int r;

  switch (obj->kind) {
  case OBJ_VARIABLE:
    lv->base = frameBase(obj->varAttrs->scope);
    lv->offset = 4 * obj->varAttrs->localOffset;
    break;
  case OBJ_PARAMETER:
    lv->base = frameBase(obj->paramAttrs->scope);
    lv->offset = 4 * obj->paramAttrs->localOffset;
    if (obj->paramAttrs->kind == PARAM_REFERENCE) {
      // o tham so VAR chua dia chi cua bien that
      r = (lv->base >= 0) ? lv->base : allocReg();
      memOp("lw", R(r), lv->offset, R(lv->base));
      lv->base = r;
      lv->offset = 0;
    }
    break;
  case OBJ_FUNCTION:
    lv->base = frameBase(obj->funcAttrs->scope);
    lv->offset = 0;
    break;
  default:
    internalError("not an lvalue");
  }
}

void rvIndex(LValue* lv, int elementSize) {
  int idx = pop();
  int bytes = 4 * elementSize;
  int shift = 0;

  while ((1 << shift) < bytes) shift++;
  if ((1 << shift) == bytes) {
    if (shift > 0) emit("slli %s, %s, %d", R(idx), R(idx), shift);
  } else {
    emit("li   a7, %d", bytes);
    emit("mul  %s, %s, a7", R(idx), R(idx));
  }

  if (lv->base >= 0) {
    emit("add  %s, %s, %s", R(lv->base), R(lv->base), R(idx));
    freeReg(idx);
  } else {
    emit("add  %s, s0, %s", R(idx), R(idx));
    lv->base = idx;
  }
}

void rvLoad(LValue* lv) {
  int r = allocReg();
  memOp("lw", R(r), lv->offset, R(lv->base));
  push(r);
}

void rvLoadFree(LValue* lv) {
  if (lv->base >= 0) {
    memOp("lw", R(lv->base), lv->offset, R(lv->base));
    push(lv->base);
  } else
    rvLoad(lv);
}

// Gan dong thoi: n gia tri tren cung ngan xep thanh ghi (e1 sau nhat, en tren dinh)
// duoc ghi vao lvs[0..n-1] theo thu tu TRAI SANG PHAI: x1 := e1 truoc, xn := en sau.
// Moi gia tri da nam san trong thanh ghi nen thu tu ghi la tuy y, khong phu thuoc dinh.
void rvStoreMany(LValue lvs[], int n) {
  int i, r;

  if (regTop < n) internalError("register stack underflow");
  for (i = 0; i < n; i++) {
    r = regStack[regTop - n + i];
    memOp("sw", R(r), lvs[i].offset, R(lvs[i].base));
  }
  for (i = 0; i < n; i++)
    freeReg(regStack[regTop - n + i]);
  regTop -= n;
}

void rvStore(LValue* lv) {
  int r = pop();
  memOp("sw", readDying(r), lv->offset, R(lv->base));
  freeReg(r);
}

void rvPushAddress(LValue* lv) {
  int r = lv->base;

  if (r >= 0) {
    if (lv->offset != 0) addImm(R(r), R(r), lv->offset);
  } else {
    r = allocReg();
    addImm(R(r), "s0", lv->offset);
  }
  push(r);
}

void rvFreeLValue(LValue* lv) {
  freeReg(lv->base);
  lv->base = -1;
}

/******************* Bieu thuc ******************************/

void rvPushConst(int value) {
  int r = allocReg();
  emit("li   %s, %d", R(r), value);
  push(r);
}

static const char* OP_NAMES[] = { "add", "sub", "mul", "div" };

// swapped = 0: toan hang phai tren dinh; 1: toan hang trai tren dinh (cay tinh nhanh phai truoc).
// Ket qua ghi vao thanh ghi phia duoi, thanh ghi tren dinh duoc giai phong.
void rvBinary(enum RvBinaryOp op, int swapped) {
  int top = pop();
  int below = pop();
  const char* t = readDying(top);

  if (swapped) emit("%-4s %s, %s, %s", OP_NAMES[op], R(below), t, R(below));
  else         emit("%-4s %s, %s, %s", OP_NAMES[op], R(below), R(below), t);
  freeReg(top);
  push(below);
}

void rvPushZero(void) {
  push(REG_ZERO);
}

void rvAddImm(int value) {
  int a = pop();
  addImm(R(a), R(a), value);
  push(a);
}

void rvShiftLeft(int bits) {
  int a = pop();
  emit("slli %s, %s, %d", R(a), R(a), bits);
  push(a);
}

void rvNeg(void) {
  int a = pop();
  emit("neg  %s, %s", R(a), R(a));
  push(a);
}

void rvJumpIfFalse(TokenType comparator, int label) {
  int b = pop();
  int a = pop();

  // Nhay khi dieu kien SAI. a > b sai <=> b >= a;  a <= b sai <=> b < a
  switch (comparator) {
  case SB_EQ:  emit("bne  %s, %s, L%d", R(a), R(b), label); break;
  case SB_NEQ: emit("beq  %s, %s, L%d", R(a), R(b), label); break;
  case SB_LT:  emit("bge  %s, %s, L%d", R(a), R(b), label); break;
  case SB_GE:  emit("blt  %s, %s, L%d", R(a), R(b), label); break;
  case SB_GT:  emit("bge  %s, %s, L%d", R(b), R(a), label); break;
  case SB_LE:  emit("blt  %s, %s, L%d", R(b), R(a), label); break;
  default: internalError("bad comparator");
  }
  freeReg(b);
  freeReg(a);
}

/******************* Goi chuong trinh con ******************************/

void rvCall(Object* sub, int argCount) {
  Scope* outer = (sub->kind == OBJ_FUNCTION) ? sub->funcAttrs->scope->outer : sub->procAttrs->scope->outer;
  int level = nestedLevel(outer);
  int saved[POOL_SIZE];
  int savedCount = 0;
  char name[MAX_IDENT_LEN + 16];
  int i, r;

  // Doi so nam tren dinh ngan xep thanh ghi, doi so cuoi o tren cung
  for (i = argCount - 1; i >= 0; i--) {
    r = pop();
    sprintf(name, "a%d", i);
    moveFromDying(name, R(r));
    freeReg(r);
  }

  // Cat cac thanh ghi tam con dang dung (ben goi cat)
  for (i = 0; i < POOL_SIZE; i++)
    if (used[i]) saved[savedCount++] = i;
  if (savedCount > 0) {
    emit("addi sp, sp, %d", -4 * savedCount);
    for (i = 0; i < savedCount; i++)
      emit("sw   %s, %d(sp)", R(saved[i]), 4 * i);
  }

  // Static link: base cua pham vi noi chuong trinh con duoc khai bao
  if (level == 0)
    emit("mv   t2, s0");
  else {
    emit("lw   t2, 12(s0)");
    while (--level > 0)
      emit("lw   t2, 12(t2)");
  }

  subLabelName(sub, name);
  emit("jal  ra, %s", name);

  if (savedCount > 0) {
    for (i = 0; i < savedCount; i++)
      emit("lw   %s, %d(sp)", R(saved[i]), 4 * i);
    emit("addi sp, sp, %d", 4 * savedCount);
  }

  if (sub->kind == OBJ_FUNCTION) {
    r = allocReg();
    emit("mv   %s, a0", R(r));
    push(r);
  }
}

/******************* Vao / ra qua ecall cua RARS ******************************/

static void writeService(int service) {
  int r = pop();
  moveFromDying("a0", R(r));
  emit("li   a7, %d", service);
  emit("ecall");
  freeReg(r);
}

static void readService(int service) {
  int r;
  emit("li   a7, %d", service);
  emit("ecall");
  r = allocReg();
  emit("mv   %s, a0", R(r));
  push(r);
}

void rvWriteI(void) { writeService(1); }
void rvWriteC(void) { writeService(11); }
void rvReadI(void) { readService(5); }
void rvReadC(void) { readService(12); }

void rvWriteLn(void) {
  emit("li   a0, 10");
  emit("li   a7, 11");
  emit("ecall");
}
