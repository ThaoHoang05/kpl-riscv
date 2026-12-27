/*
 * Cay cu phap cho bieu thuc va sinh ma tu cay. Xem mo ta trong ast.h.
 */

#include <stdlib.h>
#include <limits.h>
#include "ast.h"

extern Object* readiFunction;
extern Object* readcFunction;
extern Object* writeiProcedure;
extern Object* writecProcedure;
extern Object* writelnProcedure;

/******************* Dung cay ******************************/

static Node* newNode(NodeKind kind) {
  Node* n = (Node*) calloc(1, sizeof(Node));
  n->kind = kind;
  n->need = 1;
  return n;
}

static int max(int a, int b) { return a > b ? a : b; }

static int fitsImm12(int v) { return v >= -2048 && v <= 2047; }

// k neu v = 2^k (k >= 1), nguoc lai -1
static int log2exact(int v) {
  int k = 1;
  if (v < 2 || (v & (v - 1)) != 0) return -1;
  while ((1 << k) != v) k++;
  return k;
}

static int isConst(Node* n, int v) { return n->kind == N_CONST && n->value == v; }

// Doi thu tu tinh hai nhanh ma khong doi ket qua: hai nhanh deu khong goi ham,
// hoac mot nhanh la hang (khong doc gi, khong ghi gi).
static int canSwap(Node* l, Node* r) {
  return (!l->hasCall && !r->hasCall) || l->kind == N_CONST || r->kind == N_CONST;
}

// Dang "mot toan hang la so tuc thoi": tra ve nhanh can tinh, NULL neu khong ap dung
enum ImmForm { IMM_NONE, IMM_ADDI, IMM_SLLI, IMM_NEG };

static enum ImmForm immForm(Node* n, Node** operand, int* imm) {
  Node* l = n->left;
  Node* r = n->right;
  int k;

  if (r->kind == N_CONST) {
    *operand = l;
    if (n->op == RV_ADD && fitsImm12(r->value)) { *imm = r->value; return IMM_ADDI; }
    if (n->op == RV_SUB && r->value >= -2047 && r->value <= 2048) { *imm = -r->value; return IMM_ADDI; }
    if (n->op == RV_MUL && (k = log2exact(r->value)) > 0) { *imm = k; return IMM_SLLI; }
  }
  if (l->kind == N_CONST) {
    *operand = r;
    if (n->op == RV_ADD && fitsImm12(l->value)) { *imm = l->value; return IMM_ADDI; }
    if (n->op == RV_MUL && (k = log2exact(l->value)) > 0) { *imm = k; return IMM_SLLI; }
    if (n->op == RV_SUB && l->value == 0) { *imm = 0; return IMM_NEG; }
  }
  return IMM_NONE;
}

Node* astConst(int value) {
  Node* n = newNode(N_CONST);
  n->value = value;
  return n;
}

Node* astVar(Object* obj) {
  Node* n = newNode(N_VAR);
  n->obj = obj;
  return n;
}

Node* astCall(Object* sub) {
  Node* n = newNode(N_CALL);
  n->obj = sub;
  n->hasCall = 1;
  return n;
}

void astAddKid(Node* parent, Node* kid, int info) {
  int i = parent->kidCount++;

  parent->kids = (Node**) realloc(parent->kids, parent->kidCount * sizeof(Node*));
  parent->kidInfo = (int*) realloc(parent->kidInfo, parent->kidCount * sizeof(int));
  parent->kids[i] = kid;
  parent->kidInfo[i] = info;
  parent->hasCall |= kid->hasCall;

  if (parent->kind == N_VAR)
    parent->need = max(parent->need, 1 + kid->need);   // thanh ghi co so dang giu + chi so
  else
    parent->need = max(parent->need, i + kid->need);   // i doi so truoc dang giu
}

Node* astNeg(Node* e) {
  Node* n;

  if (e->kind == N_CONST) {
    e->value = (int) (0u - (unsigned) e->value);
    return e;
  }
  n = newNode(N_NEG);
  n->left = e;
  n->need = e->need;
  n->hasCall = e->hasCall;
  return n;
}

Node* astBin(enum RvBinaryOp op, Node* l, Node* r) {
  Node* n;
  Node* operand;
  int imm;

  // Gap hang (chia: lam tron ve 0 nhu lenh div; khong gap chia cho 0 va INT_MIN / -1)
  if (l->kind == N_CONST && r->kind == N_CONST
      && !(op == RV_DIV && (r->value == 0 || (l->value == INT_MIN && r->value == -1)))) {
    unsigned a = (unsigned) l->value, b = (unsigned) r->value;
    switch (op) {
    case RV_ADD: l->value = (int) (a + b); break;
    case RV_SUB: l->value = (int) (a - b); break;
    case RV_MUL: l->value = (int) (a * b); break;
    case RV_DIV: l->value = l->value / r->value; break;
    }
    astFree(r);
    return l;
  }

  // (x +- c1) +- c2  ->  x + (c1 +- c2)   (cong module 2^32 nen dung ca khi tran)
  if ((op == RV_ADD || op == RV_SUB) && r->kind == N_CONST && l->kind == N_BIN
      && (l->op == RV_ADD || l->op == RV_SUB) && l->right->kind == N_CONST) {
    unsigned c1 = (unsigned) l->right->value, c2 = (unsigned) r->value;
    unsigned c = (l->op == RV_ADD ? c1 : 0u - c1) + (op == RV_ADD ? c2 : 0u - c2);
    Node* x = l->left;
    l->left = NULL;
    astFree(l);
    r->value = (int) c;
    return astBin(RV_ADD, x, r);
  }

  // x + 0, x - 0, x * 1, x / 1, 0 + x, 1 * x  ->  x
  if (((op == RV_ADD || op == RV_SUB) && isConst(r, 0)) || ((op == RV_MUL || op == RV_DIV) && isConst(r, 1))) {
    astFree(r);
    return l;
  }
  if ((op == RV_ADD && isConst(l, 0)) || (op == RV_MUL && isConst(l, 1))) {
    astFree(l);
    return r;
  }

  n = newNode(N_BIN);
  n->op = op;
  n->left = l;
  n->right = r;
  n->hasCall = l->hasCall || r->hasCall;

  // Sethi-Ullman
  if (immForm(n, &operand, &imm) != IMM_NONE)
    n->need = operand->need;
  else if (canSwap(l, r))
    n->need = (l->need == r->need) ? l->need + 1 : max(l->need, r->need);
  else
    n->need = max(l->need, r->need + 1);   // trai truoc, giu ket qua trai khi tinh phai
  return n;
}

void astFree(Node* n) {
  int i;

  if (n == NULL) return;
  astFree(n->left);
  astFree(n->right);
  for (i = 0; i < n->kidCount; i++)
    astFree(n->kids[i]);
  free(n->kids);
  free(n->kidInfo);
  free(n);
}

/******************* Sinh ma ******************************/

void astGenLValue(Node* n, LValue* lv) {
  int i;
  Node* idx;

  rvLValueOf(n->obj, lv);
  for (i = 0; i < n->kidCount; i++) {
    idx = n->kids[i];
    if (idx->kind == N_CONST)
      lv->offset += idx->value * 4 * n->kidInfo[i];   // chi so hang: cong thang vao offset
    else {
      astGenExpr(idx);
      rvIndex(lv, n->kidInfo[i]);
    }
  }
}

static void genBin(Node* n) {
  Node* operand;
  int imm;

  switch (immForm(n, &operand, &imm)) {
  case IMM_ADDI: astGenExpr(operand); rvAddImm(imm); return;
  case IMM_SLLI: astGenExpr(operand); rvShiftLeft(imm); return;
  case IMM_NEG:  astGenExpr(operand); rvNeg(); return;
  case IMM_NONE: break;
  }

  if (canSwap(n->left, n->right) && n->right->need > n->left->need) {
    astGenExpr(n->right);
    astGenExpr(n->left);
    rvBinary(n->op, 1);
  } else {
    astGenExpr(n->left);
    astGenExpr(n->right);
    rvBinary(n->op, 0);
  }
}

void astGenExpr(Node* n) {
  LValue lv;

  switch (n->kind) {
  case N_CONST:
    rvPushConst(n->value);
    break;
  case N_VAR:
    astGenLValue(n, &lv);
    rvLoadFree(&lv);
    break;
  case N_NEG:
    astGenExpr(n->left);
    rvNeg();
    break;
  case N_BIN:
    genBin(n);
    break;
  case N_CALL:
    astGenCall(n);
    break;
  }
}

void astGenOperand(Node* n) {
  if (isConst(n, 0))
    rvPushZero();
  else
    astGenExpr(n);
}

void astGenArgs(Node* call) {
  int i;
  LValue lv;

  for (i = 0; i < call->kidCount; i++)
    if (call->kidInfo[i]) {          // tham so VAR: truyen dia chi
      astGenLValue(call->kids[i], &lv);
      rvPushAddress(&lv);
    } else
      astGenOperand(call->kids[i]);
}

void astGenCall(Node* call) {
  Object* sub = call->obj;

  astGenArgs(call);
  if (sub == readiFunction) rvReadI();
  else if (sub == readcFunction) rvReadC();
  else if (sub == writeiProcedure) rvWriteI();
  else if (sub == writecProcedure) rvWriteC();
  else if (sub == writelnProcedure) rvWriteLn();
  else rvCall(sub, call->kidCount);
}

// a op b  <=>  b swap(op) a
static TokenType swapComparator(TokenType op) {
  switch (op) {
  case SB_LT: return SB_GT;
  case SB_GT: return SB_LT;
  case SB_LE: return SB_GE;
  case SB_GE: return SB_LE;
  default: return op;            // =, != doi xung
  }
}

void astGenCondition(Node* l, TokenType op, Node* r, int falseLabel) {
  if (l->kind == N_CONST && r->kind == N_CONST) {   // dieu kien biet truoc luc dich
    int a = l->value, b = r->value, holds = 0;
    switch (op) {
    case SB_EQ:  holds = a == b; break;
    case SB_NEQ: holds = a != b; break;
    case SB_LT:  holds = a < b; break;
    case SB_LE:  holds = a <= b; break;
    case SB_GT:  holds = a > b; break;
    case SB_GE:  holds = a >= b; break;
    default: break;
    }
    if (!holds) rvJump(falseLabel);
    return;
  }

  if (canSwap(l, r) && r->need > l->need) {
    astGenOperand(r);
    astGenOperand(l);
    rvJumpIfFalse(swapComparator(op), falseLabel);
  } else {
    astGenOperand(l);
    astGenOperand(r);
    rvJumpIfFalse(op, falseLabel);
  }
}
