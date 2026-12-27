/*
 * Bo sinh ma hop ngu RISC-V (RV32IM) cho KPL. Ket qua chay tren RARS.
 *
 * Parser goi cac ham rvXxx ngay trong luc phan tich cu phap (mot luot).
 * Gia tri cua bieu thuc nam trong thanh ghi: moi ham sinh ma bieu thuc day
 * thanh ghi chua ket qua len mot "ngan xep thanh ghi" luc dich, ham dung ket
 * qua thi lay thanh ghi ra. Bien, tham so nam trong frame tren stack that.
 *
 * Frame (s0 = fp tro vao dau frame, stack moc xuong):
 *    0(s0)  gia tri tra ve (ham)
 *    4(s0)  s0 cu (dynamic link)
 *    8(s0)  ra (dia chi tra ve)
 *   12(s0)  static link (s0 cua pham vi bao ngoai)
 *   16(s0)  tham so, roi bien cuc bo: offset = 4 * localOffset trong symtab
 */

#ifndef __RVGEN_H__
#define __RVGEN_H__

#include <stdio.h>
#include "symtab.h"
#include "token.h"

#define MAX_PARAMS 7   // doi so truyen qua a0..a6; a7 dung cho ecall va lam thanh ghi nhap

// Vi tri cua mot o nho: dia chi = thanh ghi co so + offset (byte)
// Vi tri cua mot bien: trong thanh ghi (reg >= 0), hoac o nho co dia chi = base + offset (byte)
typedef struct {
  int reg;     // >= 0: bien nam trong thanh ghi nay; -1: trong bo nho
  int base;    // -1: s0; >= 0: thanh ghi dang giu dia chi co so
  int offset;
  Object* obj;
} LValue;

enum RvBinaryOp { RV_ADD, RV_SUB, RV_MUL, RV_DIV };

void rvInit(void);
void rvSetAnalysis(int on);   // 1: luot phan tich (thu thong tin bien/pham vi), 0: luot sinh ma
int rvSave(char* fileName);     // IO_SUCCESS / IO_ERROR
void rvPrint(FILE* f);
void rvClean(void);

int rvNewLabel(void);
void rvLabel(int label);
void rvJump(int label);

void rvBlockBegin(Object* owner);   // nhan + prologue
void rvBlockEnd(Object* owner);     // epilogue (hoac ket thuc chuong trinh)

// O nho cua bien / tham so / gia tri tra ve cua ham
void rvLValueOf(Object* obj, LValue* lv);
void rvIndex(LValue* lv, int elementSize);   // lay chi so tu dinh, cong vao dia chi
void rvLoad(LValue* lv);          // day gia tri o nho; lv van dung duoc
void rvLoadFree(LValue* lv);      // day gia tri o nho; giai phong lv
void rvStore(LValue* lv);         // lay gia tri o dinh, ghi vao o nho
void rvStoreMany(LValue lvs[], int n);   // gan dong thoi, ghi trai sang phai
void rvPushAddress(LValue* lv);   // day dia chi o nho (tham so VAR); giai phong lv
void rvFreeLValue(LValue* lv);

void rvPushConst(int value);
void rvBinary(enum RvBinaryOp op, int swapped);   // swapped: toan hang trai o dinh
void rvPushZero(void);            // day thanh ghi zero (chi dung lam toan hang doc)
void rvAddImm(int value);         // dinh += value
void rvShiftLeft(int bits);       // dinh <<= bits
void rvNeg(void);
void rvJumpIfFalse(TokenType comparator, int label);  // lay 2 gia tri, nhay neu so sanh sai

void rvCall(Object* sub, int argCount);   // ham: day gia tri tra ve
void rvWriteI(void);
void rvWriteC(void);
void rvWriteLn(void);
void rvReadI(void);
void rvReadC(void);

#endif
