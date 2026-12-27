.text
    j    main

# FUNCTION SQ (khong frame)
SQ_1:
    mv   s11, a0
    mul  s10, s11, s11
    mv   s9, s10
    mv   a0, s9
    ret

# FUNCTION ADDG
ADDG_2:
    addi sp, sp, -20
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    mv   s11, a0
    lw   t0, 12(s0)
    lw   t0, 28(t0)
    add  s10, s11, t0
    mv   a0, s10
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret

# PROCEDURE INC
INC_3:
    addi sp, sp, -24
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    mv   s11, a0
    mv   s10, a1
    lw   t0, 0(s11)
    mv   a0, s10
    addi sp, sp, -8
    sw   t0, 0(sp)
    sw   s11, 4(sp)
    lw   t2, 12(s0)
    jal  ra, SQ_1
    lw   t0, 0(sp)
    lw   s11, 4(sp)
    addi sp, sp, 8
    add  t0, t0, a0
    sw   t0, 0(s11)
    lw   t0, 0(s11)
    addi t0, t0, 1
    sw   t0, 0(s11)
    lw   ra, 8(s0)
    addi sp, s0, 24
    lw   s0, 4(s0)
    ret

# PROCEDURE SETK
SETK_5:
    addi sp, sp, -16
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    lw   t0, 12(s0)
    lw   t1, 12(s0)
    lw   t1, 16(t1)
    li   t3, 10
    mul  t1, t1, t3
    sw   t1, 20(t0)
    lw   t0, 12(s0)
    lw   t1, 12(s0)
    lw   t1, 20(t1)
    addi t1, t1, 1
    sw   t1, 0(t0)
    lw   ra, 8(s0)
    addi sp, s0, 16
    lw   s0, 4(s0)
    ret

# FUNCTION OUTER
OUTER_4:
    addi sp, sp, -24
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    sw   zero, 20(s0)
    mv   t2, s0
    jal  ra, SETK_5
    lw   a0, 20(s0)
    li   a7, 1
    ecall
    lw   a0, 0(s0)
    lw   ra, 8(s0)
    addi sp, s0, 24
    lw   s0, 4(s0)
    ret

# FUNCTION FIB
FIB_6:
    addi sp, sp, -28
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    mv   s11, a0
    li   t0, 2
    bge  s11, t0, L7
    mv   s8, s11
    j    L8
L7:
    addi a0, s11, -1
    addi sp, sp, -4
    sw   s11, 0(sp)
    lw   t2, 12(s0)
    jal  ra, FIB_6
    lw   s11, 0(sp)
    addi sp, sp, 4
    mv   s10, a0
    addi a0, s11, -2
    addi sp, sp, -4
    sw   s10, 0(sp)
    lw   t2, 12(s0)
    jal  ra, FIB_6
    lw   s10, 0(sp)
    addi sp, sp, 4
    mv   s9, a0
    add  s8, s10, s9
L8:
    mv   a0, s8
    lw   ra, 8(s0)
    addi sp, s0, 28
    lw   s0, 4(s0)
    ret

# PROGRAM REGVAR
main:
    addi sp, sp, -96
    mv   s0, sp
    li   t0, 100
    sw   t0, 28(s0)
    li   t0, 3
    sw   t0, 16(s0)
    li   s11, 4
    lw   a0, 16(s0)
    addi sp, sp, -24
    sw   s4, 0(sp)
    sw   s5, 4(sp)
    sw   s6, 8(sp)
    sw   s7, 12(sp)
    sw   s8, 16(sp)
    sw   s11, 20(sp)
    mv   t2, s0
    jal  ra, SQ_1
    lw   s4, 0(sp)
    lw   s5, 4(sp)
    lw   s6, 8(sp)
    lw   s7, 12(sp)
    lw   s8, 16(sp)
    lw   s11, 20(sp)
    addi sp, sp, 24
    mv   t0, a0
    mv   a0, s11
    addi sp, sp, -28
    sw   t0, 0(sp)
    sw   s4, 4(sp)
    sw   s5, 8(sp)
    sw   s6, 12(sp)
    sw   s7, 16(sp)
    sw   s8, 20(sp)
    sw   s11, 24(sp)
    mv   t2, s0
    jal  ra, SQ_1
    lw   t0, 0(sp)
    lw   s4, 4(sp)
    lw   s5, 8(sp)
    lw   s6, 12(sp)
    lw   s7, 16(sp)
    lw   s8, 20(sp)
    lw   s11, 24(sp)
    addi sp, sp, 28
    add  a0, t0, a0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 16(s0)
    mv   a0, s11
    addi sp, sp, -28
    sw   t0, 0(sp)
    sw   s4, 4(sp)
    sw   s5, 8(sp)
    sw   s6, 12(sp)
    sw   s7, 16(sp)
    sw   s8, 20(sp)
    sw   s11, 24(sp)
    mv   t2, s0
    jal  ra, ADDG_2
    lw   t0, 0(sp)
    lw   s4, 4(sp)
    lw   s5, 8(sp)
    lw   s6, 12(sp)
    lw   s7, 16(sp)
    lw   s8, 20(sp)
    lw   s11, 24(sp)
    addi sp, sp, 28
    add  t0, t0, a0
    add  a0, t0, s11
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    addi t0, s0, 16
    li   a1, 5
    mv   a0, t0
    addi sp, sp, -24
    sw   s4, 0(sp)
    sw   s5, 4(sp)
    sw   s6, 8(sp)
    sw   s7, 12(sp)
    sw   s8, 16(sp)
    sw   s11, 20(sp)
    mv   t2, s0
    jal  ra, INC_3
    lw   s4, 0(sp)
    lw   s5, 4(sp)
    lw   s6, 8(sp)
    lw   s7, 12(sp)
    lw   s8, 16(sp)
    lw   s11, 20(sp)
    addi sp, sp, 24
    lw   a0, 16(s0)
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   a0, 4
    addi sp, sp, -24
    sw   s4, 0(sp)
    sw   s5, 4(sp)
    sw   s6, 8(sp)
    sw   s7, 12(sp)
    sw   s8, 16(sp)
    sw   s11, 20(sp)
    mv   t2, s0
    jal  ra, OUTER_4
    lw   s4, 0(sp)
    lw   s5, 4(sp)
    lw   s6, 8(sp)
    lw   s7, 12(sp)
    lw   s8, 16(sp)
    lw   s11, 20(sp)
    addi sp, sp, 24
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   a0, 10
    addi sp, sp, -24
    sw   s4, 0(sp)
    sw   s5, 4(sp)
    sw   s6, 8(sp)
    sw   s7, 12(sp)
    sw   s8, 16(sp)
    sw   s11, 20(sp)
    mv   t2, s0
    jal  ra, FIB_6
    lw   s4, 0(sp)
    lw   s5, 4(sp)
    lw   s6, 8(sp)
    lw   s7, 12(sp)
    lw   s8, 16(sp)
    lw   s11, 20(sp)
    addi sp, sp, 24
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 1
    sw   t0, 16(s0)
    mv   s10, zero
    mv   s9, zero
L9:
    li   t0, 4
    bge  s10, t0, L10
    lw   t0, 16(s0)
    add  s9, s9, t0
    mv   a0, s10
    addi sp, sp, -28
    sw   s4, 0(sp)
    sw   s5, 4(sp)
    sw   s6, 8(sp)
    sw   s7, 12(sp)
    sw   s8, 16(sp)
    sw   s9, 20(sp)
    sw   s10, 24(sp)
    mv   t2, s0
    jal  ra, SQ_1
    lw   s4, 0(sp)
    lw   s5, 4(sp)
    lw   s6, 8(sp)
    lw   s7, 12(sp)
    lw   s8, 16(sp)
    lw   s9, 20(sp)
    lw   s10, 24(sp)
    addi sp, sp, 28
    mv   s11, a0
    lw   t0, 16(s0)
    add  t0, t0, s11
    sw   t0, 16(s0)
    addi s10, s10, 1
    j    L9
L10:
    mv   a0, s9
    li   a7, 1
    ecall
    lw   a0, 16(s0)
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   s10, 1
L11:
    li   t0, 3
    blt  t0, s10, L12
    mv   a0, s10
    addi sp, sp, -32
    sw   s4, 0(sp)
    sw   s5, 4(sp)
    sw   s6, 8(sp)
    sw   s7, 12(sp)
    sw   s8, 16(sp)
    sw   s9, 20(sp)
    sw   s10, 24(sp)
    sw   s11, 28(sp)
    mv   t2, s0
    jal  ra, SQ_1
    lw   s4, 0(sp)
    lw   s5, 4(sp)
    lw   s6, 8(sp)
    lw   s7, 12(sp)
    lw   s8, 16(sp)
    lw   s9, 20(sp)
    lw   s10, 24(sp)
    lw   s11, 28(sp)
    addi sp, sp, 32
    sw   a0, 16(s0)
    slli t0, s10, 2
    add  t0, s0, t0
    lw   t1, 16(s0)
    add  t1, t1, s10
    sw   t1, 36(t0)
    addi s10, s10, 1
    j    L11
L12:
    lw   t0, 40(s0)
    lw   t1, 44(s0)
    add  t0, t0, t1
    lw   t1, 48(s0)
    add  a0, t0, t1
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 1
    sw   t0, 16(s0)
    li   s11, 2
    li   s9, 3
    lw   t0, 16(s0)
    sw   s11, 16(s0)
    mv   s11, s9
    mv   s9, t0
    lw   a0, 16(s0)
    li   a7, 1
    ecall
    mv   a0, s11
    li   a7, 1
    ecall
    mv   a0, s9
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   s8, 1
    li   s7, 2
    li   s6, 3
    li   s5, 4
    li   s4, 5
    li   t0, 6
    sw   t0, 76(s0)
    li   t0, 7
    sw   t0, 80(s0)
    li   t0, 8
    sw   t0, 84(s0)
    li   t0, 9
    sw   t0, 88(s0)
    li   t0, 10
    sw   t0, 92(s0)
    add  t0, s8, s7
    add  t0, t0, s6
    add  t0, t0, s5
    add  t0, t0, s4
    lw   t1, 76(s0)
    add  t0, t0, t1
    lw   t1, 80(s0)
    add  t0, t0, t1
    lw   t1, 84(s0)
    add  t0, t0, t1
    lw   t1, 88(s0)
    add  t0, t0, t1
    lw   t1, 92(s0)
    add  t0, t0, t1
    lw   a0, 92(s0)
    addi sp, sp, -8
    sw   t0, 0(sp)
    sw   s11, 4(sp)
    mv   t2, s0
    jal  ra, SQ_1
    lw   t0, 0(sp)
    lw   s11, 4(sp)
    addi sp, sp, 8
    add  a0, t0, a0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   a0, 16(s0)
    addi sp, sp, -4
    sw   s11, 0(sp)
    mv   t2, s0
    jal  ra, SQ_1
    lw   s11, 0(sp)
    addi sp, sp, 4
    mv   t0, a0
    lw   t1, 16(s0)
    addi t1, t1, 2
    bne  t0, t1, L13
    li   a0, 1
    li   a7, 1
    ecall
    j    L14
L13:
    mv   a0, zero
    li   a7, 1
    ecall
L14:
    lw   t0, 16(s0)
    lw   t1, 16(s0)
    mul  t0, t0, t1
    mv   a0, s11
    addi sp, sp, -4
    sw   t0, 0(sp)
    mv   t2, s0
    jal  ra, SQ_1
    lw   t0, 0(sp)
    addi sp, sp, 4
    mv   t1, a0
    bge  t1, t0, L15
    li   a0, 1
    li   a7, 1
    ecall
    j    L16
L15:
    mv   a0, zero
    li   a7, 1
    ecall
L16:
    li   a7, 10
    ecall
