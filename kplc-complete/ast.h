/*
 * Cay cu phap (AST) cho bieu thuc.
 *
 * Parser dung cay cho moi bieu thuc thay vi sinh ma ngay. Sinh ma duyet cay:
 *  - gap hang luc dung cay (2 * 3 + 1 -> 7);
 *  - danh so Sethi-Ullman (need): nhanh can nhieu thanh ghi hon duoc tinh truoc,
 *    nen 1+(2+(3+...)) chi can 2 thanh ghi du long bao sau;
 *  - hang lam so tuc thoi (addi, slli, zero).
 * Chi doi thu tu tinh khi khong lam thay doi ket qua: hai nhanh deu khong goi ham
 * (ham KPL co the sua bien qua tham so VAR / bien ngoai, READI/READC doc du lieu),
 * hoac mot nhanh la hang.
 *
 * astGenExpr sinh ma va day dung 1 thanh ghi ket qua len ngan xep thanh ghi
 * cua rvgen, nen phan cau lenh dung lai nguyen cac ham rvStore, rvJumpIfFalse...
 */
#ifndef __AST_H__
#define __AST_H__

#include "symtab.h"
#include "rvgen.h"

typedef enum {
  N_CONST,    // value
  N_VAR,      // obj (bien / tham so / gia tri tra ve ham), kids = chi so mang
  N_NEG,      // -left
  N_BIN,      // left op right
  N_CALL      // obj(kids): ham nguoi dung, READI, READC, hoac thu tuc (CALL)
} NodeKind;

typedef struct Node_ Node;
struct Node_ {
  NodeKind kind;
  int value;              // N_CONST
  enum RvBinaryOp op;     // N_BIN
  Object* obj;            // N_VAR, N_CALL
  Node* left;             // N_NEG, N_BIN
  Node* right;            // N_BIN
  Node** kids;            // N_VAR: chi so; N_CALL: doi so
  int* kidInfo;           // N_VAR: kich thuoc phan tu (word); N_CALL: 1 neu doi so VAR
  int kidCount;
  int need;               // so thanh ghi can de tinh nut (Sethi-Ullman)
  int hasCall;            // cay con co loi goi ham (co hieu ung phu)
};

Node* astConst(int value);
Node* astVar(Object* obj);
Node* astNeg(Node* e);
Node* astBin(enum RvBinaryOp op, Node* l, Node* r);
Node* astCall(Object* sub);
void astAddKid(Node* parent, Node* kid, int info);
void astFree(Node* n);

void astGenExpr(Node* n);                 // day gia tri cua n
void astGenOperand(Node* n);              // nhu astGenExpr, nhung hang 0 -> thanh ghi zero (chi de doc)
void astGenLValue(Node* n, LValue* lv);   // dia chi cua N_VAR
void astGenArgs(Node* call);              // day cac doi so cua N_CALL
void astGenCall(Node* call);              // goi; ham thi day gia tri tra ve
void astGenCondition(Node* l, TokenType op, Node* r, int falseLabel);

#endif
