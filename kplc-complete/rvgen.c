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

// Be thanh ghi. Thanh ghi tam lay tu dau be (t0, t1, ...); bien duoc giu trong
// thanh ghi lay tu cuoi be (s11, s10, ...). Moi thanh ghi dang dung (ca tam lan bien)
// deu do ben goi cat truoc jal va nap lai sau jal.
static const char* POOL[] = {
  "t0", "t1", "t3", "t4", "t5", "t6",
  "s1", "s2", "s3", "s4", "s5", "s6", "s7", "s8", "s9", "s10", "s11"
};
#define POOL_SIZE ((int) (sizeof(POOL) / sizeof(POOL[0])))
#define MAX_VAR_REGS 8        // so bien toi da giu trong thanh ghi o moi pham vi (s4..s11)
#define REG_STACK_SIZE 64     // thanh ghi bien co the duoc day nhieu lan (x + x)

static int used[POOL_SIZE];
static int isVar[POOL_SIZE];          // thanh ghi dang giu mot bien cua khoi hien tai
static Object* varObj[POOL_SIZE];     // bien do
static int regStack[REG_STACK_SIZE];
static int regTop = 0;

#define REG_S0   (-1)   // co so la s0 (LValue.base)
#define REG_ZERO (-2)   // hang 0 chi de doc: thanh ghi zero

static const char* R(int r) {
  if (r == REG_ZERO) return "zero";
  return r < 0 ? "s0" : POOL[r];
}

// Thanh ghi tam: ghi de duoc, va het han khi bi lay khoi ngan xep.
// Thanh ghi bien, zero, s0 thi chi duoc doc.
static int isTemp(int r) {
  return r >= 0 && !isVar[r];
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
  if (isTemp(r)) used[r] = 0;
}

static void push(int r) {
  if (regTop == REG_STACK_SIZE) internalError("register stack overflow");
  regStack[regTop++] = r;
}

static int pop(void) {
  if (regTop == 0) internalError("register stack underflow");
  return regStack[--regTop];
}

// Thanh ghi dich cho phep toan mot ngoi tren r: chinh r neu la thanh ghi tam,
// khong thi cap thanh ghi moi (khong duoc ghi de len bien)
static int destFor(int r) {
  return isTemp(r) ? r : allocReg();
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

  if (!isTemp(r) || lastInstr < 0) return R(r);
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

// rd := gia tri cua r (r da lay khoi ngan xep)
static void moveValue(const char* rd, int r) {
  if (isTemp(r)) moveFromDying(rd, R(r));
  else if (strcmp(rd, R(r)) != 0) emit("mv   %s, %s", rd, R(r));
}

/******************* Phan tich (luot 1) ******************************/

// kplc dich hai luot. Luot 1 sinh ma nhu cu (moi bien trong bo nho, moi chuong
// trinh con co frame) va ghi lai:
//  - bien nao "lo" ra ngoai: bi chuong trinh con long ben trong truy cap, hoac
//    bi truyen lam tham so VAR. Bien do phai nam trong bo nho (can dia chi);
//  - pham vi nao goi chuong trinh con (phai cat ra) hay truy cap pham vi ngoai
//    (can static link trong frame).
// Luot 2 dung thong tin do de giu bien trong thanh ghi va bo frame khi khong can.
// Pham vi duoc nhan dien bang so hieu nhan (codeAddress), giong nhau o hai luot.

static int analysing = 0;

typedef struct {
  int scope;
  char name[MAX_IDENT_LEN + 1];   // "" = gia tri tra ve cua ham
} EscKey;

static EscKey* escapes = NULL;
static int escCount = 0, escCap = 0;

#define FLAG_CALLS 1   // goi chuong trinh con (jal): phai cat ra
#define FLAG_OUTER 2   // truy cap pham vi ngoai: can static link trong frame
static unsigned char* scopeFlags = NULL;
static int flagCap = 0;

static int evCount;   // khai bao truoc, dinh nghia o phan su kien ben duoi

void rvSetAnalysis(int on) {
  analysing = on;
  if (on) {
    escCount = 0;
    evCount = 0;
    if (scopeFlags) memset(scopeFlags, 0, flagCap);
  }
}

static int scopeId(Scope* scope) {
  switch (scope->owner->kind) {
  case OBJ_FUNCTION: return scope->owner->funcAttrs->codeAddress;
  case OBJ_PROCEDURE: return scope->owner->procAttrs->codeAddress;
  default: return 0;
  }
}

// Pham vi va ten dung lam khoa cho mot o nho
static int keyOf(Object* obj, const char** name) {
  *name = obj->name;
  switch (obj->kind) {
  case OBJ_VARIABLE: return scopeId(obj->varAttrs->scope);
  case OBJ_PARAMETER: return scopeId(obj->paramAttrs->scope);
  case OBJ_FUNCTION: *name = ""; return scopeId(obj->funcAttrs->scope);
  default: return -1;
  }
}

static void markEscape(Object* obj) {
  const char* name;
  int scope = keyOf(obj, &name);

  if (!analysing || scope < 0) return;
  if (escCount == escCap) {
    escCap = escCap ? 2 * escCap : 16;
    escapes = (EscKey*) realloc(escapes, escCap * sizeof(EscKey));
  }
  escapes[escCount].scope = scope;
  strncpy(escapes[escCount].name, name, MAX_IDENT_LEN);
  escapes[escCount].name[MAX_IDENT_LEN] = '\0';
  escCount++;
}

static int isEscaped(Object* obj) {
  const char* name;
  int scope = keyOf(obj, &name);
  int i;

  for (i = 0; i < escCount; i++)
    if (escapes[i].scope == scope && strcmp(escapes[i].name, name) == 0) return 1;
  return 0;
}

static void setFlag(int flag) {
  int id = scopeId(symtab->currentScope);

  if (!analysing) return;
  if (id >= flagCap) {
    int n = 2 * id + 16;
    scopeFlags = (unsigned char*) realloc(scopeFlags, n);
    memset(scopeFlags + flagCap, 0, n - flagCap);
    flagCap = n;
  }
  scopeFlags[id] |= flag;
}

static int hasFlag(int id, int flag) {
  return id < flagCap && (scopeFlags[id] & flag);
}

// Chuoi su kien cua luot 1, dung de biet thanh ghi bien nao con "song" sau mot
// loi goi (chi cat nhung thanh ghi do). Hai luot goi rvgen theo dung mot thu tu
// nen luot 2 dem lai vi tri bang evPos va kiem tra loai su kien khop.
enum EvKind { EV_READ, EV_WRITE, EV_CALL, EV_LABEL, EV_JUMP, EV_BLOCKEND };

typedef struct {
  enum EvKind kind;
  int scope;                       // EV_READ / EV_WRITE: khoa cua bien
  char name[MAX_IDENT_LEN + 1];
  int label;                       // EV_LABEL / EV_JUMP
} Event;

static Event* events = NULL;
static int evCount = 0, evCap = 0;
static int evPos = 0;

static int event(enum EvKind kind, Object* obj, int label) {
  const char* name = "";
  int scope = obj ? keyOf(obj, &name) : -1;
  int pos = evPos++;
  Event* e;

  if (analysing) {
    if (evCount == evCap) {
      evCap = evCap ? 2 * evCap : 256;
      events = (Event*) realloc(events, evCap * sizeof(Event));
    }
    e = &events[evCount++];
    e->kind = kind;
    e->scope = scope;
    strncpy(e->name, name, MAX_IDENT_LEN);
    e->name[MAX_IDENT_LEN] = '\0';
    e->label = label;
  } else if (pos >= evCount || events[pos].kind != kind || events[pos].label != label)
    internalError("pass 1 and pass 2 differ");
  return pos;
}

static int sameVar(Event* e, Object* obj) {
  const char* name;
  int scope = keyOf(obj, &name);
  return (e->kind == EV_READ || e->kind == EV_WRITE) && e->scope == scope && strcmp(e->name, name) == 0;
}

// Gia tri hien tai cua bien obj co the duoc doc sau su kien p (loi goi) khong
static int liveAfter(int p, Object* obj) {
  int q, l, r, straight = 1;

  for (q = p + 1; events[q].kind != EV_BLOCKEND; q++)
    switch (events[q].kind) {
    case EV_READ:
      if (sameVar(&events[q], obj)) return 1;
      break;
    case EV_WRITE:
      if (straight && sameVar(&events[q], obj)) return 0;   // bi ghi de truoc khi doc
      break;
    case EV_LABEL:
    case EV_JUMP:
      straight = 0;
      break;
    default:
      break;
    }
  // Vong lap chua p: lenh nhay nguoc ve nhan l < p; doc trong [l, p) cung tinh
  for (q = p + 1; events[q].kind != EV_BLOCKEND; q++) {
    if (events[q].kind != EV_JUMP) continue;
    for (l = p - 1; l >= 0 && events[l].kind != EV_BLOCKEND; l--)
      if (events[l].kind == EV_LABEL && events[l].label == events[q].label) {
        for (r = l; r < p; r++)
          if (events[r].kind == EV_READ && sameVar(&events[r], obj)) return 1;
        break;
      }
  }
  return 0;
}

static int isRefParam(Object* obj) {
  return obj->kind == OBJ_PARAMETER && obj->paramAttrs->kind == PARAM_REFERENCE;
}

/******************* Khoi tao / ghi file ******************************/

static int labelCount = 0;
static int hasFrame = 1;   // khoi hien tai co frame (s0 hop le)

void rvInit(void) {
  textLen = 0;
  lastInstr = -1;
  labelCount = 0;
  regTop = 0;
  hasFrame = 1;
  evPos = 0;
  memset(used, 0, sizeof(used));
  memset(isVar, 0, sizeof(isVar));
  memset(varObj, 0, sizeof(varObj));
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
  free(escapes);
  escapes = NULL;
  escCount = escCap = 0;
  free(scopeFlags);
  scopeFlags = NULL;
  flagCap = 0;
  free(events);
  events = NULL;
  evCount = evCap = 0;
}

/******************* Nhan va nhay ******************************/

int rvNewLabel(void) {
  return ++labelCount;
}

void rvLabel(int label) {
  event(EV_LABEL, NULL, label);
  out("L%d:\n", label);
}

void rvJump(int label) {
  event(EV_JUMP, NULL, label);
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

static int varRegOf(Object* obj) {
  int i;
  for (i = 0; i < POOL_SIZE; i++)
    if (isVar[i] && varObj[i] == obj) return i;
  return -1;
}

// Giu obj trong thanh ghi neu duoc; tra ve 1 neu obj van phai nam trong bo nho
static int placeObject(Object* obj, int* varCount) {
  int r;

  if (obj->kind == OBJ_VARIABLE && obj->varAttrs->type->typeClass == TP_ARRAY) return 1;
  if (analysing || isEscaped(obj) || *varCount >= MAX_VAR_REGS) return 1;
  r = POOL_SIZE - 1 - (*varCount)++;
  isVar[r] = 1;
  used[r] = 1;
  varObj[r] = obj;
  return 0;
}

void rvBlockBegin(Object* owner) {
  Scope* scope = scopeOf(owner);
  int frameBytes = 4 * scope->frameSize;
  int id = scopeId(scope);
  char name[MAX_IDENT_LEN + 16];
  char argReg[12];
  ObjectNode* node;
  int i = 0, varCount = 0, inMemory = 0, nested = 0, r;

  if (regTop != 0) internalError("registers in use at block start");

  for (node = scope->objList; node != NULL; node = node->next)
    switch (node->object->kind) {
    case OBJ_VARIABLE:
    case OBJ_PARAMETER:
      inMemory |= placeObject(node->object, &varCount);
      break;
    case OBJ_FUNCTION:
    case OBJ_PROCEDURE:
      nested = 1;
      break;
    default:
      break;
    }
  if (owner->kind == OBJ_FUNCTION)
    inMemory |= placeObject(owner, &varCount);    // gia tri tra ve

  // Chi dung stack khi that su can: con o nho trong frame, hoac (voi chuong trinh con)
  // phai cat ra / static link vi co goi, co chuong trinh con long, truy cap pham vi ngoai
  if (owner->kind == OBJ_PROGRAM)
    hasFrame = analysing || inMemory;
  else
    hasFrame = analysing || inMemory || nested || hasFlag(id, FLAG_CALLS | FLAG_OUTER);

  if (owner->kind == OBJ_PROGRAM) {
    out("\n# PROGRAM %s\n", owner->name);
    out("main:\n");
    if (hasFrame) {
      addImm("sp", "sp", -frameBytes);
      emit("mv   s0, sp");
    }
    return;
  }

  node = (owner->kind == OBJ_FUNCTION) ? owner->funcAttrs->paramList : owner->procAttrs->paramList;
  subLabelName(owner, name);
  out("\n# %s %s%s\n", owner->kind == OBJ_FUNCTION ? "FUNCTION" : "PROCEDURE", owner->name,
      hasFrame ? "" : " (khong frame)");
  out("%s:\n", name);
  if (hasFrame) {
    addImm("sp", "sp", -frameBytes);
    emit("sw   s0, 4(sp)");      // dynamic link
    emit("sw   ra, 8(sp)");      // dia chi tra ve
    emit("sw   t2, 12(sp)");     // static link do ben goi truyen qua t2
    emit("mv   s0, sp");
  }
  for (; node != NULL; node = node->next, i++) {
    if (i >= MAX_PARAMS)
      error(ERR_TOO_MANY_PARAMETERS, currentToken->lineNo, currentToken->colNo);
    sprintf(argReg, "a%d", i);
    r = varRegOf(node->object);
    if (r >= 0)
      emit("mv   %s, %s", R(r), argReg);    // tham so giu trong thanh ghi
    else
      memOp("sw", argReg, 4 * node->object->paramAttrs->localOffset, "s0");   // cat tham so vao frame
  }
}

void rvBlockEnd(Object* owner) {
  Scope* scope = scopeOf(owner);
  int i, r;

  if (regTop != 0) internalError("register stack not empty at block end");
  for (i = 0; i < POOL_SIZE; i++)
    if (used[i] && !isVar[i]) internalError("register leaked at block end");

  if (owner->kind == OBJ_FUNCTION) event(EV_READ, owner, 0);   // epilogue doc gia tri tra ve
  event(EV_BLOCKEND, NULL, 0);

  if (owner->kind == OBJ_PROGRAM) {
    emit("li   a7, 10");
    emit("ecall");
  } else {
    if (owner->kind == OBJ_FUNCTION) {
      r = varRegOf(owner);
      if (r >= 0) emit("mv   a0, %s", R(r));   // gia tri tra ve
      else emit("lw   a0, 0(s0)");
    }
    if (hasFrame) {
      emit("lw   ra, 8(s0)");
      addImm("sp", "s0", 4 * scope->frameSize);
      emit("lw   s0, 4(s0)");
    }
    emit("ret");
  }

  for (i = 0; i < POOL_SIZE; i++)
    if (isVar[i]) {
      isVar[i] = 0;
      used[i] = 0;
      varObj[i] = NULL;
    }
  hasFrame = 1;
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

  if (level == 0) {
    if (!hasFrame) internalError("frame access in a block without frame");
    return -1;
  }
  setFlag(FLAG_OUTER);
  r = allocReg();
  emit("lw   %s, 12(s0)", R(r));
  while (--level > 0)
    emit("lw   %s, 12(%s)", R(r), R(r));
  return r;
}

static Scope* homeScope(Object* obj) {
  switch (obj->kind) {
  case OBJ_VARIABLE: return obj->varAttrs->scope;
  case OBJ_PARAMETER: return obj->paramAttrs->scope;
  default: return obj->funcAttrs->scope;
  }
}

void rvLValueOf(Object* obj, LValue* lv) {
  int r;

  lv->obj = obj;
  lv->reg = -1;
  lv->base = -1;
  lv->offset = 0;
  if (obj->kind != OBJ_VARIABLE && obj->kind != OBJ_PARAMETER && obj->kind != OBJ_FUNCTION)
    internalError("not an lvalue");
  if (nestedLevel(homeScope(obj)) > 0) markEscape(obj);   // chuong trinh con long truy cap

  r = varRegOf(obj);
  if (r >= 0) {
    if (obj->kind == OBJ_PARAMETER && obj->paramAttrs->kind == PARAM_REFERENCE)
      lv->base = r;     // thanh ghi giu dia chi bien that
    else
      lv->reg = r;      // bien nam trong thanh ghi
    return;
  }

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
  default:
    lv->base = frameBase(obj->funcAttrs->scope);
    lv->offset = 0;
    break;
  }
}

void rvIndex(LValue* lv, int elementSize) {
  int idx = pop();
  int bytes = 4 * elementSize;
  int shift = 0;
  int scaled = destFor(idx);
  int nb;

  while ((1 << shift) < bytes) shift++;
  if ((1 << shift) == bytes)
    emit("slli %s, %s, %d", R(scaled), R(idx), shift);    // bytes >= 4 nen shift >= 2
  else {
    emit("li   a7, %d", bytes);
    emit("mul  %s, %s, a7", R(scaled), R(idx));
  }

  if (isTemp(lv->base)) {
    emit("add  %s, %s, %s", R(lv->base), R(lv->base), R(scaled));
    freeReg(scaled);
  } else {
    nb = scaled;      // scaled luon la thanh ghi tam
    emit("add  %s, %s, %s", R(nb), R(lv->base), R(nb));
    lv->base = nb;
  }
}

static void load(LValue* lv) {
  int r;

  if (lv->reg >= 0) {        // bien trong thanh ghi: khong can lenh nao
    push(lv->reg);
    return;
  }
  r = allocReg();
  memOp("lw", R(r), lv->offset, R(lv->base));
  push(r);
}

void rvLoad(LValue* lv) {
  event(EV_READ, lv->obj, 0);
  load(lv);
}

void rvLoadFree(LValue* lv) {
  event(EV_READ, lv->obj, 0);
  if (lv->reg < 0 && isTemp(lv->base)) {
    memOp("lw", R(lv->base), lv->offset, R(lv->base));
    push(lv->base);
  } else
    load(lv);
}

static void storeValue(LValue* lv, int r) {
  // ghi qua tham so VAR la doc thanh ghi dia chi, khong ghi de no
  event(isRefParam(lv->obj) ? EV_READ : EV_WRITE, lv->obj, 0);
  if (lv->reg >= 0)
    moveValue(R(lv->reg), r);
  else
    memOp("sw", readDying(r), lv->offset, R(lv->base));
}

// Gan dong thoi: n gia tri tren cung ngan xep thanh ghi (e1 sau nhat, en tren dinh)
// duoc ghi vao lvs[0..n-1] theo thu tu TRAI SANG PHAI: x1 := e1 truoc, xn := en sau.
// Gia tri la thanh ghi cua mot bien ma mot phep ghi truoc do se ghi de
// (a, b := b, a) thi duoc chep ra thanh ghi tam truoc khi ghi.
void rvStoreMany(LValue lvs[], int n) {
  int i, j, r, t, base = regTop - n;

  if (base < 0) internalError("register stack underflow");
  for (i = 0; i < n; i++) {
    r = regStack[base + i];
    if (r < 0 || !isVar[r]) continue;
    for (j = 0; j < i; j++)
      if (lvs[j].reg == r) {
        t = allocReg();
        emit("mv   %s, %s", R(t), R(r));
        regStack[base + i] = t;
        break;
      }
  }
  for (i = 0; i < n; i++)
    storeValue(&lvs[i], regStack[base + i]);
  for (i = 0; i < n; i++)
    freeReg(regStack[base + i]);
  regTop = base;
}

void rvStore(LValue* lv) {
  int r = pop();
  storeValue(lv, r);
  freeReg(r);
}

void rvPushAddress(LValue* lv) {
  int r = lv->base;

  event(EV_READ, lv->obj, 0);
  if (!isRefParam(lv->obj))
    markEscape(lv->obj);     // bi lay dia chi: phai nam trong bo nho
  if (lv->reg >= 0) internalError("address of a register variable");

  if (isTemp(r)) {
    if (lv->offset != 0) addImm(R(r), R(r), lv->offset);
  } else if (r >= 0 && lv->offset == 0) {
    // thanh ghi bien dang giu san dia chi (tham so VAR): day thang
  } else {
    r = allocReg();
    addImm(R(r), R(lv->base), lv->offset);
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
// Ket qua ghi vao mot thanh ghi tam trong hai toan hang (thanh ghi bien thi khong
// duoc ghi de), thanh ghi con lai duoc giai phong.
void rvBinary(enum RvBinaryOp op, int swapped) {
  int top = pop();
  int below = pop();
  int dst = isTemp(below) ? below : isTemp(top) ? top : allocReg();
  const char* t = readDying(top);

  if (swapped) emit("%-4s %s, %s, %s", OP_NAMES[op], R(dst), t, R(below));
  else         emit("%-4s %s, %s, %s", OP_NAMES[op], R(dst), R(below), t);
  if (below != dst) freeReg(below);
  if (top != dst) freeReg(top);
  push(dst);
}

void rvPushZero(void) {
  push(REG_ZERO);
}

void rvAddImm(int value) {
  int a = pop();
  int d = destFor(a);
  addImm(R(d), R(a), value);
  push(d);
}

void rvShiftLeft(int bits) {
  int a = pop();
  int d = destFor(a);
  emit("slli %s, %s, %d", R(d), R(a), bits);
  push(d);
}

void rvNeg(void) {
  int a = pop();
  int d = destFor(a);
  emit("neg  %s, %s", R(d), R(a));
  push(d);
}

void rvJumpIfFalse(TokenType comparator, int label) {
  int b = pop();
  int a = pop();

  event(EV_JUMP, NULL, label);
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
  int i, j, r, p, live;

  setFlag(FLAG_CALLS);
  p = event(EV_CALL, NULL, 0);

  // Doi so nam tren dinh ngan xep thanh ghi, doi so cuoi o tren cung
  for (i = argCount - 1; i >= 0; i--) {
    r = pop();
    sprintf(name, "a%d", i);
    moveValue(name, r);
    freeReg(r);
  }

  // Cat cac thanh ghi con dang dung (ben goi cat): moi thanh ghi tam, va thanh ghi
  // bien neu gia tri con duoc doc sau loi goi (dang nam tren ngan xep, hoac liveAfter)
  for (i = 0; i < POOL_SIZE; i++) {
    if (!used[i]) continue;
    live = !isVar[i] || analysing;
    for (j = 0; j < regTop && !live; j++)
      if (regStack[j] == i) live = 1;
    if (!live) live = liveAfter(p, varObj[i]);
    if (live) saved[savedCount++] = i;
  }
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
  moveValue("a0", r);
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
