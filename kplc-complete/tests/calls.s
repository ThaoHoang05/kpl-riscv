.text
    j    main

# FUNCTION FIB
FIB_1:
    addi sp, sp, -20
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    lw   t0, 16(s0)
    li   t1, 2
    bge  t0, t1, L2
    lw   t0, 16(s0)
    sw   t0, 0(s0)
    j    L3
L2:
    lw   t0, 16(s0)
    li   t1, 1
    sub  t0, t0, t1
    mv   a0, t0
    lw   t2, 12(s0)
    jal  ra, FIB_1
    mv   t0, a0
    lw   t1, 16(s0)
    li   t3, 2
    sub  t1, t1, t3
    mv   a0, t1
    addi sp, sp, -4
    sw   t0, 0(sp)
    lw   t2, 12(s0)
    jal  ra, FIB_1
    lw   t0, 0(sp)
    addi sp, sp, 4
    mv   t1, a0
    add  t0, t0, t1
    sw   t0, 0(s0)
L3:
    lw   a0, 0(s0)
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret

# FUNCTION ADD3
ADD3_4:
    addi sp, sp, -28
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    sw   a1, 20(s0)
    sw   a2, 24(s0)
    lw   t0, 16(s0)
    li   t1, 100
    mul  t0, t0, t1
    lw   t1, 20(s0)
    li   t3, 10
    mul  t1, t1, t3
    add  t0, t0, t1
    lw   t1, 24(s0)
    add  t0, t0, t1
    sw   t0, 0(s0)
    lw   a0, 0(s0)
    lw   ra, 8(s0)
    addi sp, s0, 28
    lw   s0, 4(s0)
    ret

# PROCEDURE INC
INC_5:
    addi sp, sp, -20
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    lw   t0, 16(s0)
    lw   t1, 16(s0)
    lw   t1, 0(t1)
    li   t3, 1
    add  t1, t1, t3
    sw   t1, 0(t0)
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret

# PROCEDURE TWICE
TWICE_6:
    addi sp, sp, -20
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    lw   t0, 16(s0)
    mv   a0, t0
    lw   t2, 12(s0)
    jal  ra, INC_5
    lw   t0, 16(s0)
    mv   a0, t0
    lw   t2, 12(s0)
    jal  ra, INC_5
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret

# PROCEDURE INNER
INNER_9:
    addi sp, sp, -16
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    lw   t0, 12(s0)
    lw   t0, 12(t0)
    lw   t1, 12(s0)
    lw   t1, 12(t1)
    lw   t1, 20(t1)
    lw   t3, 12(s0)
    lw   t3, 12(t3)
    lw   t3, 16(t3)
    add  t1, t1, t3
    sw   t1, 20(t0)
    lw   t0, 12(s0)
    lw   t0, 12(t0)
    lw   t0, 12(t0)
    lw   t1, 12(s0)
    lw   t1, 12(t1)
    lw   t1, 12(t1)
    lw   t1, 16(t1)
    li   t3, 1000
    add  t1, t1, t3
    sw   t1, 16(t0)
    lw   t0, 12(s0)
    lw   t0, 12(t0)
    addi t0, t0, 20
    mv   a0, t0
    lw   t2, 12(s0)
    lw   t2, 12(t2)
    lw   t2, 12(t2)
    jal  ra, INC_5
    lw   ra, 8(s0)
    addi sp, s0, 16
    lw   s0, 4(s0)
    ret

# PROCEDURE MID
MID_8:
    addi sp, sp, -16
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    mv   t2, s0
    jal  ra, INNER_9
    mv   t2, s0
    jal  ra, INNER_9
    lw   ra, 8(s0)
    addi sp, s0, 16
    lw   s0, 4(s0)
    ret

# PROCEDURE OUTER
OUTER_7:
    addi sp, sp, -24
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    li   t0, 0
    sw   t0, 20(s0)
    mv   t2, s0
    jal  ra, MID_8
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   ra, 8(s0)
    addi sp, s0, 24
    lw   s0, 4(s0)
    ret

# PROGRAM CALLS
main:
    addi sp, sp, -48
    mv   s0, sp
    li   t0, 1
    li   t1, 10
    mv   a0, t1
    addi sp, sp, -4
    sw   t0, 0(sp)
    mv   t2, s0
    jal  ra, FIB_1
    lw   t0, 0(sp)
    addi sp, sp, 4
    mv   t1, a0
    li   t3, 3
    li   t4, 5
    mv   a0, t4
    addi sp, sp, -12
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    sw   t3, 8(sp)
    mv   t2, s0
    jal  ra, FIB_1
    lw   t0, 0(sp)
    lw   t1, 4(sp)
    lw   t3, 8(sp)
    addi sp, sp, 12
    mv   t4, a0
    add  t3, t3, t4
    mul  t1, t1, t3
    add  t0, t0, t1
    sw   t0, 16(s0)
    lw   t0, 16(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 3
    mv   a0, t0
    mv   t2, s0
    jal  ra, FIB_1
    mv   t0, a0
    li   t1, 0
    li   t3, 0
    li   t4, 4
    mv   a2, t4
    mv   a1, t3
    mv   a0, t1
    addi sp, sp, -4
    sw   t0, 0(sp)
    mv   t2, s0
    jal  ra, ADD3_4
    lw   t0, 0(sp)
    addi sp, sp, 4
    mv   t1, a0
    li   t3, 1
    mv   a0, t3
    addi sp, sp, -8
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    mv   t2, s0
    jal  ra, FIB_1
    lw   t0, 0(sp)
    lw   t1, 4(sp)
    addi sp, sp, 8
    mv   t3, a0
    li   t4, 8
    add  t3, t3, t4
    neg  t3, t3
    mv   a2, t3
    mv   a1, t1
    mv   a0, t0
    mv   t2, s0
    jal  ra, ADD3_4
    mv   t0, a0
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 7
    sw   t0, 20(s0)
    addi t0, s0, 20
    mv   a0, t0
    mv   t2, s0
    jal  ra, TWICE_6
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 2
    slli t0, t0, 2
    add  t0, s0, t0
    li   t1, 40
    sw   t1, 28(t0)
    li   t0, 2
    slli t0, t0, 2
    add  t0, s0, t0
    addi t0, t0, 28
    mv   a0, t0
    mv   t2, s0
    jal  ra, INC_5
    li   t0, 2
    slli t0, t0, 2
    add  t0, s0, t0
    lw   t0, 28(t0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 5
    mv   a0, t0
    mv   t2, s0
    jal  ra, OUTER_7
    lw   t0, 16(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 17
    li   t1, 5
    div  t0, t0, t1
    neg  t0, t0
    mv   a0, t0
    li   a7, 1
    ecall
    li   t0, 32
    mv   a0, t0
    li   a7, 11
    ecall
    li   t0, 10
    li   t1, 3
    sub  t0, t0, t1
    li   t1, 2
    sub  t0, t0, t1
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 109
    sw   t0, 24(s0)
L10:
    lw   t0, 24(s0)
    li   t1, 112
    blt  t1, t0, L11
    lw   t0, 24(s0)
    mv   a0, t0
    li   a7, 11
    ecall
    li   t0, 112
    sw   t0, 24(s0)
    lw   t0, 24(s0)
    mv   a0, t0
    li   a7, 11
    ecall
    li   t0, 122
    sw   t0, 24(s0)
    j    L10
L11:
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 1
    slli t0, t0, 2
    add  t0, s0, t0
    li   t1, 2
    slli t1, t1, 2
    add  t1, s0, t1
    lw   t1, 28(t1)
    li   t3, 1
    add  t1, t1, t3
    li   t3, 6
    mv   a0, t3
    addi sp, sp, -8
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    mv   t2, s0
    jal  ra, FIB_1
    lw   t0, 0(sp)
    lw   t1, 4(sp)
    addi sp, sp, 8
    mv   t3, a0
    add  t1, t1, t3
    lw   t3, 16(s0)
    li   t4, 1000
    div  t3, t3, t4
    lw   t4, 16(s0)
    sw   t4, 20(s0)
    sw   t3, 28(t0)
    sw   t1, 16(s0)
    lw   t0, 16(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   t0, 32
    mv   a0, t0
    li   a7, 11
    ecall
    li   t0, 1
    slli t0, t0, 2
    add  t0, s0, t0
    lw   t0, 28(t0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   t0, 32
    mv   a0, t0
    li   a7, 11
    ecall
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    lw   t0, 16(s0)
    lw   t1, 20(s0)
    bge  t1, t0, L12
    li   t0, 62
    mv   a0, t0
    li   a7, 11
    ecall
    j    L13
L12:
    lw   t0, 16(s0)
    lw   t1, 20(s0)
    bne  t0, t1, L14
    li   t0, 61
    mv   a0, t0
    li   a7, 11
    ecall
    j    L15
L14:
    li   t0, 60
    mv   a0, t0
    li   a7, 11
    ecall
L15:
L13:
    li   a7, 10
    ecall
