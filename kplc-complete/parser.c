/* 
 * @copyright (c) 2008, Hedspi, Hanoi University of Technology
 * @author Huu-Duc Nguyen
 * @version 1.0
 */
#include <stdio.h>
#include <stdlib.h>

#include "reader.h"
#include "scanner.h"
#include "parser.h"
#include "semantics.h"
#include "error.h"
#include "debug.h"
#include "rvgen.h"
#include "ast.h"

#define MAX_LVALUES 64   // so bien toi da ben trai mot lenh gan

Token *currentToken;
Token *lookAhead;

extern Type* intType;
extern Type* charType;
extern SymTab* symtab;
extern Object* readiFunction;
extern Object* readcFunction;
extern Object* writeiProcedure;
extern Object* writecProcedure;
extern Object* writelnProcedure;

void scan(void) {
  Token* tmp = currentToken;
  currentToken = lookAhead;
  lookAhead = getValidToken();
  free(tmp);
}

void eat(TokenType tokenType) {
  if (lookAhead->tokenType == tokenType) {
    //    printToken(lookAhead);
    scan();
  } else missingToken(tokenType, lookAhead->lineNo, lookAhead->colNo);
}

void compileProgram(void) {
  Object* program;

  eat(KW_PROGRAM);
  eat(TK_IDENT);

  program = createProgramObject(currentToken->string);
  enterBlock(program->progAttrs->scope);

  eat(SB_SEMICOLON);

  compileBlock();
  eat(SB_PERIOD);

  exitBlock();
}

void compileConstDecls(void) {
  Object* constObj;
  ConstantValue* constValue;

  if (lookAhead->tokenType == KW_CONST) {
    eat(KW_CONST);
    do {
      eat(TK_IDENT);
      checkFreshIdent(currentToken->string);
      constObj = createConstantObject(currentToken->string);
      declareObject(constObj);
      
      eat(SB_EQ);
      constValue = compileConstant();
      constObj->constAttrs->value = constValue;
      
      eat(SB_SEMICOLON);
    } while (lookAhead->tokenType == TK_IDENT);
  }
}

void compileTypeDecls(void) {
  Object* typeObj;
  Type* actualType;

  if (lookAhead->tokenType == KW_TYPE) {
    eat(KW_TYPE);
    do {
      eat(TK_IDENT);
      
      checkFreshIdent(currentToken->string);
      typeObj = createTypeObject(currentToken->string);
      declareObject(typeObj);
      
      eat(SB_EQ);
      actualType = compileType();
      typeObj->typeAttrs->actualType = actualType;
      
      eat(SB_SEMICOLON);
    } while (lookAhead->tokenType == TK_IDENT);
  } 
}

void compileVarDecls(void) {
  Object* varObj;
  Type* varType;

  if (lookAhead->tokenType == KW_VAR) {
    eat(KW_VAR);
    do {
      eat(TK_IDENT);
      checkFreshIdent(currentToken->string);
      varObj = createVariableObject(currentToken->string);
      eat(SB_COLON);
      varType = compileType();
      varObj->varAttrs->type = varType;
      declareObject(varObj);      
      eat(SB_SEMICOLON);
    } while (lookAhead->tokenType == TK_IDENT);
  } 
}

void compileBlock(void) {
  Object* owner = symtab->currentScope->owner;

  compileConstDecls();
  compileTypeDecls();
  compileVarDecls();
  // Chuong trinh con long ben trong duoc sinh ma truoc, nen ma cua moi
  // chuong trinh con nam lien mot khoi, nhan dat ngay truoc than cua no
  compileSubDecls();

  rvBlockBegin(owner);
  eat(KW_BEGIN);
  compileStatements();
  eat(KW_END);
  rvBlockEnd(owner);
}

void compileSubDecls(void) {
  while ((lookAhead->tokenType == KW_FUNCTION) || (lookAhead->tokenType == KW_PROCEDURE)) {
    if (lookAhead->tokenType == KW_FUNCTION)
      compileFuncDecl();
    else compileProcDecl();
  }
}

void compileFuncDecl(void) {
  Object* funcObj;
  Type* returnType;

  eat(KW_FUNCTION);
  eat(TK_IDENT);

  checkFreshIdent(currentToken->string);
  funcObj = createFunctionObject(currentToken->string);
  funcObj->funcAttrs->codeAddress = rvNewLabel();
  declareObject(funcObj);

  enterBlock(funcObj->funcAttrs->scope);
  
  compileParams();

  eat(SB_COLON);
  returnType = compileBasicType();
  funcObj->funcAttrs->returnType = returnType;

  eat(SB_SEMICOLON);

  compileBlock();
  eat(SB_SEMICOLON);

  exitBlock();
}

void compileProcDecl(void) {
  Object* procObj;

  eat(KW_PROCEDURE);
  eat(TK_IDENT);

  checkFreshIdent(currentToken->string);
  procObj = createProcedureObject(currentToken->string);
  procObj->procAttrs->codeAddress = rvNewLabel();
  declareObject(procObj);

  enterBlock(procObj->procAttrs->scope);

  compileParams();

  eat(SB_SEMICOLON);
  compileBlock();
  eat(SB_SEMICOLON);

  exitBlock();
}

ConstantValue* compileUnsignedConstant(void) {
  ConstantValue* constValue = NULL;
  Object* obj;

  switch (lookAhead->tokenType) {
  case TK_NUMBER:
    eat(TK_NUMBER);
    constValue = makeIntConstant(currentToken->value);
    break;
  case TK_IDENT:
    eat(TK_IDENT);

    obj = checkDeclaredConstant(currentToken->string);
    constValue = duplicateConstantValue(obj->constAttrs->value);

    break;
  case TK_CHAR:
    eat(TK_CHAR);
    constValue = makeCharConstant(currentToken->string[0]);
    break;
  default:
    error(ERR_INVALID_CONSTANT, lookAhead->lineNo, lookAhead->colNo);
    break;
  }
  return constValue;
}

ConstantValue* compileConstant(void) {
  ConstantValue* constValue;

  switch (lookAhead->tokenType) {
  case SB_PLUS:
    eat(SB_PLUS);
    constValue = compileConstant2();
    break;
  case SB_MINUS:
    eat(SB_MINUS);
    constValue = compileConstant2();
    constValue->intValue = - constValue->intValue;
    break;
  case TK_CHAR:
    eat(TK_CHAR);
    constValue = makeCharConstant(currentToken->string[0]);
    break;
  default:
    constValue = compileConstant2();
    break;
  }
  return constValue;
}

ConstantValue* compileConstant2(void) {
  ConstantValue* constValue = NULL;
  Object* obj;

  switch (lookAhead->tokenType) {
  case TK_NUMBER:
    eat(TK_NUMBER);
    constValue = makeIntConstant(currentToken->value);
    break;
  case TK_IDENT:
    eat(TK_IDENT);
    obj = checkDeclaredConstant(currentToken->string);
    if (obj->constAttrs->value->type == TP_INT)
      constValue = duplicateConstantValue(obj->constAttrs->value);
    else
      error(ERR_UNDECLARED_INT_CONSTANT,currentToken->lineNo, currentToken->colNo);
    break;
  default:
    error(ERR_INVALID_CONSTANT, lookAhead->lineNo, lookAhead->colNo);
    break;
  }
  return constValue;
}

Type* compileType(void) {
  Type* type = NULL;
  Type* elementType;
  int arraySize;
  Object* obj;

  switch (lookAhead->tokenType) {
  case KW_INTEGER: 
    eat(KW_INTEGER);
    type =  makeIntType();
    break;
  case KW_CHAR: 
    eat(KW_CHAR); 
    type = makeCharType();
    break;
  case KW_ARRAY:
    eat(KW_ARRAY);
    eat(SB_LSEL);
    eat(TK_NUMBER);

    arraySize = currentToken->value;

    eat(SB_RSEL);
    eat(KW_OF);
    elementType = compileType();
    type = makeArrayType(arraySize, elementType);
    break;
  case TK_IDENT:
    eat(TK_IDENT);
    obj = checkDeclaredType(currentToken->string);
    type = duplicateType(obj->typeAttrs->actualType);
    break;
  default:
    error(ERR_INVALID_TYPE, lookAhead->lineNo, lookAhead->colNo);
    break;
  }
  return type;
}

Type* compileBasicType(void) {
  Type* type = NULL;

  switch (lookAhead->tokenType) {
  case KW_INTEGER: 
    eat(KW_INTEGER); 
    type = makeIntType();
    break;
  case KW_CHAR: 
    eat(KW_CHAR); 
    type = makeCharType();
    break;
  default:
    error(ERR_INVALID_BASICTYPE, lookAhead->lineNo, lookAhead->colNo);
    break;
  }
  return type;
}

void compileParams(void) {
  if (lookAhead->tokenType == SB_LPAR) {
    eat(SB_LPAR);
    compileParam();
    while (lookAhead->tokenType == SB_SEMICOLON) {
      eat(SB_SEMICOLON);
      compileParam();
    }
    eat(SB_RPAR);
  }
}

void compileParam(void) {
  Object* param;
  Type* type;
  enum ParamKind paramKind = PARAM_VALUE;

  if (lookAhead->tokenType == KW_VAR) {
    paramKind = PARAM_REFERENCE;
    eat(KW_VAR);
  }

  eat(TK_IDENT);
  checkFreshIdent(currentToken->string);
  param = createParameterObject(currentToken->string, paramKind);
  eat(SB_COLON);
  type = compileBasicType();
  param->paramAttrs->type = type;
  declareObject(param);
}

void compileStatements(void) {
  compileStatement();
  while (lookAhead->tokenType == SB_SEMICOLON) {
    eat(SB_SEMICOLON);
    compileStatement();
  }
}

void compileStatement(void) {
  switch (lookAhead->tokenType) {
  case TK_IDENT:
    compileAssignSt();
    break;
  case KW_CALL:
    compileCallSt();
    break;
  case KW_BEGIN:
    compileGroupSt();
    break;
  case KW_IF:
    compileIfSt();
    break;
  case KW_WHILE:
    compileWhileSt();
    break;
  case KW_FOR:
    compileForSt();
    break;
    // EmptySt needs to check FOLLOW tokens
  case SB_SEMICOLON:
  case KW_END:
  case KW_ELSE:
    break;
    // Error occurs
  default:
    error(ERR_INVALID_STATEMENT, lookAhead->lineNo, lookAhead->colNo);
    break;
  }
}

// Ve trai: dung nut N_VAR (bien, phan tu mang, tham so, gia tri tra ve ham).
// Noi goi tu sinh ma bang astGenLValue.
Type* compileLValue(Node** out) {
  Object* var;
  Type* varType = NULL;

  eat(TK_IDENT);
  
  var = checkDeclaredLValueIdent(currentToken->string);

  switch (var->kind) {
  case OBJ_VARIABLE:
    *out = astVar(var);

    if (var->varAttrs->type->typeClass == TP_ARRAY) {
      varType = compileIndexes(var->varAttrs->type, *out);
    }
    else
      varType = var->varAttrs->type;
    break;
  case OBJ_PARAMETER:
    *out = astVar(var);
    varType = var->paramAttrs->type;
    break;
  case OBJ_FUNCTION:
    *out = astVar(var);
    varType = var->funcAttrs->returnType;
    break;
  default: 
    error(ERR_INVALID_LVALUE,currentToken->lineNo, currentToken->colNo);
  }

  return varType;
}

// x1, x2, ..., xn := e1, e2, ..., en
// Tinh dia chi moi ve trai, roi tinh het ve phai vao thanh ghi, sau cung moi
// ghi vao bien. Nhu vay  a, b := b, a  hoan doi dung.
void compileAssignSt(void) {
  LValue lvs[MAX_LVALUES];
  Type* lhsTypes[MAX_LVALUES];
  Type* rhsType;
  Node* n;
  int lhsCount = 0;
  int rhsCount = 0;
  int i;

  lhsTypes[lhsCount] = compileLValue(&n);
  astGenLValue(n, &lvs[lhsCount]);
  astFree(n);
  lhsCount++;
  while (lookAhead->tokenType == SB_COMMA) {
    eat(SB_COMMA);
    if (lhsCount >= MAX_LVALUES)
      error(ERR_TOO_MANY_LVALUES, currentToken->lineNo, currentToken->colNo);
    lhsTypes[lhsCount] = compileLValue(&n);
    astGenLValue(n, &lvs[lhsCount]);
    astFree(n);
    lhsCount++;
  }

  eat(SB_ASSIGN);

  rhsType = compileExpression(&n);
  checkTypeEquality(lhsTypes[rhsCount], rhsType);
  astGenOperand(n);
  astFree(n);
  rhsCount++;

  while (lookAhead->tokenType == SB_COMMA) {
    eat(SB_COMMA);
    if (rhsCount >= lhsCount) {
      error(ERR_INVALID_STATEMENT, currentToken->lineNo, currentToken->colNo);
    }
    rhsType = compileExpression(&n);
    checkTypeEquality(lhsTypes[rhsCount], rhsType);
    astGenOperand(n);
    astFree(n);
    rhsCount++;
  }

  if (lhsCount != rhsCount) {
    error(ERR_INVALID_STATEMENT, currentToken->lineNo, currentToken->colNo);
  }

  // Ghi trai sang phai: x1 := e1, ..., xn := en (bien lap lai thi ve sau thang)
  rvStoreMany(lvs, lhsCount);
  for (i = 0; i < lhsCount; i++)
    rvFreeLValue(&lvs[i]);
}

void compileCallSt(void) {
  Object* proc;
  Node* call;

  eat(KW_CALL);
  eat(TK_IDENT);

  proc = checkDeclaredProcedure(currentToken->string);

  call = astCall(proc);
  compileArguments(proc->procAttrs->paramList, call);
  astGenCall(call);
  astFree(call);
}

void compileGroupSt(void) {
  eat(KW_BEGIN);
  compileStatements();
  eat(KW_END);
}

void compileIfSt(void) {
  int elseLabel = rvNewLabel();
  int endLabel;

  eat(KW_IF);
  compileCondition(elseLabel);
  eat(KW_THEN);

  compileStatement();
  if (lookAhead->tokenType == KW_ELSE) {
    endLabel = rvNewLabel();
    rvJump(endLabel);
    rvLabel(elseLabel);
    eat(KW_ELSE);
    compileStatement();
    rvLabel(endLabel);
  } else {
    rvLabel(elseLabel);
  }
}

void compileWhileSt(void) {
  int beginLabel = rvNewLabel();
  int endLabel = rvNewLabel();

  rvLabel(beginLabel);
  eat(KW_WHILE);
  compileCondition(endLabel);
  eat(KW_DO);
  compileStatement();
  rvJump(beginLabel);
  rvLabel(endLabel);
}

// FOR v := e1 TO e2 DO S   (dia chi v tinh mot lan, e2 tinh lai moi vong)
void compileForSt(void) {
  int beginLabel = rvNewLabel();
  int endLabel = rvNewLabel();
  LValue lv;
  Node* n;
  Type* varType;
  Type *type;

  eat(KW_FOR);

  varType = compileLValue(&n);
  astGenLValue(n, &lv);
  astFree(n);
  eat(SB_ASSIGN);

  type = compileExpression(&n);
  checkTypeEquality(varType, type);
  astGenOperand(n);
  astFree(n);
  rvStore(&lv);

  rvLabel(beginLabel);
  eat(KW_TO);

  rvLoad(&lv);
  type = compileExpression(&n);
  checkTypeEquality(varType, type);
  astGenOperand(n);
  astFree(n);
  rvJumpIfFalse(SB_LE, endLabel);

  eat(KW_DO);
  compileStatement();

  rvLoad(&lv);
  rvAddImm(1);
  rvStore(&lv);
  rvJump(beginLabel);
  rvLabel(endLabel);
  rvFreeLValue(&lv);
}

// Them doi so vao nut goi 'call'
void compileArgument(Object* param, Node* call) {
  Type* type;
  Node* arg;

  if (param->paramAttrs->kind == PARAM_VALUE) {
    type = compileExpression(&arg);
    checkTypeEquality(type, param->paramAttrs->type);
    astAddKid(call, arg, 0);
  } else {
    // tham so VAR: truyen dia chi
    type = compileLValue(&arg);
    checkTypeEquality(type, param->paramAttrs->type);
    astAddKid(call, arg, 1);
  }
}

void compileArguments(ObjectNode* paramList, Node* call) {
  ObjectNode* node = paramList;

  switch (lookAhead->tokenType) {
  case SB_LPAR:
    eat(SB_LPAR);
    if (node == NULL)
      error(ERR_PARAMETERS_ARGUMENTS_INCONSISTENCY, currentToken->lineNo, currentToken->colNo);
    compileArgument(node->object, call);
    node = node->next;

    while (lookAhead->tokenType == SB_COMMA) {
      eat(SB_COMMA);
      if (node == NULL)
	error(ERR_PARAMETERS_ARGUMENTS_INCONSISTENCY, currentToken->lineNo, currentToken->colNo);
      compileArgument(node->object, call);
      node = node->next;
    }

    if (node != NULL)
      error(ERR_PARAMETERS_ARGUMENTS_INCONSISTENCY, currentToken->lineNo, currentToken->colNo);
    
    eat(SB_RPAR);
    break;
    // Check FOLLOW set 
  case SB_TIMES:
  case SB_SLASH:
  case SB_PLUS:
  case SB_MINUS:
  case KW_TO:
  case KW_DO:
  case SB_RPAR:
  case SB_COMMA:
  case SB_EQ:
  case SB_NEQ:
  case SB_LE:
  case SB_LT:
  case SB_GE:
  case SB_GT:
  case SB_RSEL:
  case SB_SEMICOLON:
  case KW_END:
  case KW_ELSE:
  case KW_THEN:
    break;
  default:
    error(ERR_INVALID_ARGUMENTS, lookAhead->lineNo, lookAhead->colNo);
  }
}

void compileCondition(int falseLabel) {
  Type* type1;
  Type* type2;
  TokenType op;
  Node* left;
  Node* right;

  type1 = compileExpression(&left);
  checkBasicType(type1);

  op = lookAhead->tokenType;
  switch (op) {
  case SB_EQ:
    eat(SB_EQ);
    break;
  case SB_NEQ:
    eat(SB_NEQ);
    break;
  case SB_LE:
    eat(SB_LE);
    break;
  case SB_LT:
    eat(SB_LT);
    break;
  case SB_GE:
    eat(SB_GE);
    break;
  case SB_GT:
    eat(SB_GT);
    break;
  default:
    error(ERR_INVALID_COMPARATOR, lookAhead->lineNo, lookAhead->colNo);
  }

  type2 = compileExpression(&right);
  checkTypeEquality(type1,type2);

  astGenCondition(left, op, right, falseLabel);
  astFree(left);
  astFree(right);
}

// Cac ham bieu thuc dung cay vao *out (khong sinh ma)
Type* compileExpression(Node** out) {
  Type* type;
  
  switch (lookAhead->tokenType) {
  case SB_PLUS:
    eat(SB_PLUS);
    type = compileExpression2(out);
    checkIntType(type);
    break;
  case SB_MINUS:
    eat(SB_MINUS);
    type = compileExpression2(out);
    checkIntType(type);
    *out = astNeg(*out);
    break;
  default:
    type = compileExpression2(out);
  }
  return type;
}

Type* compileExpression2(Node** out) {
  Type* type;

  type = compileTerm(out);
  type = compileExpression3(type, out);

  return type;
}

// *acc: cay cua phan da doc ben trai; ket qua gan lai vao *acc
Type* compileExpression3(Type* argType1, Node** acc) {
  Type* argType2;
  Type* resultType = NULL;
  Node* right;

  switch (lookAhead->tokenType) {
  case SB_PLUS:
    eat(SB_PLUS);
    checkIntType(argType1);
    argType2 = compileTerm(&right);
    checkIntType(argType2);

    *acc = astBin(RV_ADD, *acc, right);

    resultType = compileExpression3(argType1, acc);
    break;
  case SB_MINUS:
    eat(SB_MINUS);
    checkIntType(argType1);
    argType2 = compileTerm(&right);
    checkIntType(argType2);

    *acc = astBin(RV_SUB, *acc, right);

    resultType = compileExpression3(argType1, acc);
    break;
    // check the FOLLOW set
  case KW_TO:
  case KW_DO:
  case SB_RPAR:
  case SB_COMMA:
  case SB_EQ:
  case SB_NEQ:
  case SB_LE:
  case SB_LT:
  case SB_GE:
  case SB_GT:
  case SB_RSEL:
  case SB_SEMICOLON:
  case KW_END:
  case KW_ELSE:
  case KW_THEN:
    resultType = argType1;
    break;
  default:
    error(ERR_INVALID_EXPRESSION, lookAhead->lineNo, lookAhead->colNo);
  }
  return resultType;
}

Type* compileTerm(Node** out) {
  Type* type;
  type = compileFactor(out);
  type = compileTerm2(type, out);

  return type;
}

Type* compileTerm2(Type* argType1, Node** acc) {
  Type* argType2;
  Type* resultType = NULL;
  Node* right;

  switch (lookAhead->tokenType) {
  case SB_TIMES:
    eat(SB_TIMES);
    checkIntType(argType1);
    argType2 = compileFactor(&right);
    checkIntType(argType2);

    *acc = astBin(RV_MUL, *acc, right);

    resultType = compileTerm2(argType1, acc);
    break;
  case SB_SLASH:
    eat(SB_SLASH);
    checkIntType(argType1);
    argType2 = compileFactor(&right);
    checkIntType(argType2);
    if (right->kind == N_CONST && right->value == 0)   // sau khi gap hang: x / (2 - 2) cung bi bat
      error(ERR_DIVISION_BY_ZERO, currentToken->lineNo, currentToken->colNo);

    *acc = astBin(RV_DIV, *acc, right);

    resultType = compileTerm2(argType1, acc);
    break;
    // check the FOLLOW set
  case SB_PLUS:
  case SB_MINUS:
  case KW_TO:
  case KW_DO:
  case SB_RPAR:
  case SB_COMMA:
  case SB_EQ:
  case SB_NEQ:
  case SB_LE:
  case SB_LT:
  case SB_GE:
  case SB_GT:
  case SB_RSEL:
  case SB_SEMICOLON:
  case KW_END:
  case KW_ELSE:
  case KW_THEN:
    resultType = argType1;
    break;
  default:
    error(ERR_INVALID_TERM, lookAhead->lineNo, lookAhead->colNo);
  }
  return resultType;
}

Type* compileFactor(Node** out) {
  Type* type = NULL;
  Object* obj;
  Node* e;

  switch (lookAhead->tokenType) {
  case KW_SUM:
    // SUM e1, e2, ..., en  ->  cay ((e1 + e2) + ...) + en
    eat(KW_SUM);
    type = compileExpression(out);
    checkIntType(type);
    while (lookAhead->tokenType == SB_COMMA) {
      eat(SB_COMMA);
      type = compileExpression(&e);
      checkIntType(type);
      *out = astBin(RV_ADD, *out, e);
    }
    type = intType;
    break;
  case TK_NUMBER:
    eat(TK_NUMBER);
    type = intType;
    *out = astConst(currentToken->value);
    break;
  case TK_CHAR:
    eat(TK_CHAR);
    type = charType;
    *out = astConst(currentToken->value);
    break;
  case TK_IDENT:
    eat(TK_IDENT);
    obj = checkDeclaredIdent(currentToken->string);

    switch (obj->kind) {
    case OBJ_CONSTANT:
      switch (obj->constAttrs->value->type) {
      case TP_INT:
	type = intType;
	*out = astConst(obj->constAttrs->value->intValue);
	break;
      case TP_CHAR:
	type = charType;
	*out = astConst(obj->constAttrs->value->charValue);
	break;
      default:
	break;
      }
      break;
    case OBJ_VARIABLE:
      *out = astVar(obj);
      if (obj->varAttrs->type->typeClass == TP_ARRAY)
	type = compileIndexes(obj->varAttrs->type, *out);
      else
	type = obj->varAttrs->type;
      break;
    case OBJ_PARAMETER:
      type = obj->paramAttrs->type;
      *out = astVar(obj);   // tham so VAR: rvLValueOf lay dia chi bien that khi sinh ma
      break;
    case OBJ_FUNCTION:
      *out = astCall(obj);
      compileArguments(obj->funcAttrs->paramList, *out);
      type = obj->funcAttrs->returnType;
      break;
    default: 
      error(ERR_INVALID_FACTOR,currentToken->lineNo, currentToken->colNo);
      break;
    }
    break;
  case SB_LPAR:
    eat(SB_LPAR);
    type = compileExpression(out);
    eat(SB_RPAR);
    break;
  default:
    error(ERR_INVALID_FACTOR, lookAhead->lineNo, lookAhead->colNo);
  }
  
  return type;
}

// Moi chi so thanh mot con cua nut bien (kem kich thuoc phan tu)
Type* compileIndexes(Type* arrayType, Node* var) {
  Type* type;
  Node* idx;

  while (lookAhead->tokenType == SB_LSEL) {
    eat(SB_LSEL);
    type = compileExpression(&idx);
    checkIntType(type);
    checkArrayType(arrayType);
    // Bai mau dung ca chi so 0..n-1 lan 1..n, nen chi bat chi so hang chac chan sai
    if (idx->kind == N_CONST && (idx->value < 0 || idx->value > arrayType->arraySize))
      error(ERR_INDEX_OUT_OF_RANGE, currentToken->lineNo, currentToken->colNo);

    astAddKid(var, idx, sizeOfType(arrayType->elementType));

    arrayType = arrayType->elementType;
    eat(SB_RSEL);
  }
  checkBasicType(arrayType);
  return arrayType;
}

int compile(char *fileName) {
  if (openInputStream(fileName) == IO_ERROR)
    return IO_ERROR;

  currentToken = NULL;
  lookAhead = getValidToken();

  initSymTab();

  compileProgram();

  cleanSymTab();
  free(currentToken);
  free(lookAhead);
  closeInputStream();
  return IO_SUCCESS;

}
