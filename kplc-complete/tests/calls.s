.text
    j    main

# FUNCTION FIB
FIB_1:
    addi sp, sp, -20
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    mv   s11, a0
    li   t0, 2
    bge  s11, t0, L2
    mv   s10, s11
    j    L3
L2:
    addi a0, s11, -1
    addi sp, sp, -4
    sw   s11, 0(sp)
    lw   t2, 12(s0)
    jal  ra, FIB_1
    lw   s11, 0(sp)
    addi sp, sp, 4
    mv   t0, a0
    addi a0, s11, -2
    addi sp, sp, -4
    sw   t0, 0(sp)
    lw   t2, 12(s0)
    jal  ra, FIB_1
    lw   t0, 0(sp)
    addi sp, sp, 4
    add  s10, t0, a0
L3:
    mv   a0, s10
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret

# FUNCTION ADD3 (khong frame)
ADD3_4:
    mv   s11, a0
    mv   s10, a1
    mv   s9, a2
    li   t0, 100
    mul  t0, s11, t0
    li   t1, 10
    mul  t1, s10, t1
    add  t0, t0, t1
    add  s8, t0, s9
    mv   a0, s8
    ret

# PROCEDURE INC (khong frame)
INC_5:
    mv   s11, a0
    lw   t0, 0(s11)
    addi t0, t0, 1
    sw   t0, 0(s11)
    ret

# PROCEDURE TWICE
TWICE_6:
    addi sp, sp, -20
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    mv   s11, a0
    mv   a0, s11
    addi sp, sp, -4
    sw   s11, 0(sp)
    lw   t2, 12(s0)
    jal  ra, INC_5
    lw   s11, 0(sp)
    addi sp, sp, 4
    mv   a0, s11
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
    addi t1, t1, 1000
    sw   t1, 16(t0)
    lw   t0, 12(s0)
    lw   t0, 12(t0)
    addi a0, t0, 20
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
    sw   zero, 20(s0)
    mv   t2, s0
    jal  ra, MID_8
    lw   a0, 20(s0)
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
    li   a0, 10
    mv   t2, s0
    jal  ra, FIB_1
    mv   t0, a0
    li   a0, 5
    addi sp, sp, -4
    sw   t0, 0(sp)
    mv   t2, s0
    jal  ra, FIB_1
    lw   t0, 0(sp)
    addi sp, sp, 4
    mv   t1, a0
    addi t1, t1, 3
    mul  t0, t0, t1
    addi t0, t0, 1
    sw   t0, 16(s0)
    lw   a0, 16(s0)
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   a0, 3
    mv   t2, s0
    jal  ra, FIB_1
    mv   t0, a0
    li   a2, 4
    mv   a1, zero
    mv   a0, zero
    addi sp, sp, -4
    sw   t0, 0(sp)
    mv   t2, s0
    jal  ra, ADD3_4
    lw   t0, 0(sp)
    addi sp, sp, 4
    mv   t1, a0
    li   a0, 1
    addi sp, sp, -8
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    mv   t2, s0
    jal  ra, FIB_1
    lw   t0, 0(sp)
    lw   t1, 4(sp)
    addi sp, sp, 8
    mv   t3, a0
    addi t3, t3, 8
    neg  a2, t3
    mv   a1, t1
    mv   a0, t0
    mv   t2, s0
    jal  ra, ADD3_4
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 7
    sw   t0, 20(s0)
    addi a0, s0, 20
    mv   t2, s0
    jal  ra, TWICE_6
    lw   a0, 20(s0)
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 40
    sw   t0, 36(s0)
    addi a0, s0, 36
    mv   t2, s0
    jal  ra, INC_5
    lw   a0, 36(s0)
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   a0, 5
    mv   t2, s0
    jal  ra, OUTER_7
    lw   a0, 16(s0)
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   a0, -3
    li   a7, 1
    ecall
    li   a0, 32
    li   a7, 11
    ecall
    li   a0, 5
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   s11, 109
L10:
    li   t0, 112
    blt  t0, s11, L11
    mv   a0, s11
    li   a7, 11
    ecall
    li   s11, 112
    mv   a0, s11
    li   a7, 11
    ecall
    li   s11, 122
    j    L10
L11:
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 36(s0)
    addi t0, t0, 1
    li   a0, 6
    addi sp, sp, -4
    sw   t0, 0(sp)
    mv   t2, s0
    jal  ra, FIB_1
    lw   t0, 0(sp)
    addi sp, sp, 4
    add  t0, t0, a0
    lw   t1, 16(s0)
    li   t3, 1000
    div  t1, t1, t3
    lw   t3, 16(s0)
    sw   t0, 16(s0)
    sw   t1, 32(s0)
    sw   t3, 20(s0)
    lw   a0, 16(s0)
    li   a7, 1
    ecall
    li   a0, 32
    li   a7, 11
    ecall
    lw   a0, 32(s0)
    li   a7, 1
    ecall
    li   a0, 32
    li   a7, 11
    ecall
    lw   a0, 20(s0)
    li   a7, 1
    ecall
    lw   t0, 16(s0)
    lw   t1, 20(s0)
    bge  t1, t0, L12
    li   a0, 62
    li   a7, 11
    ecall
    j    L13
L12:
    lw   t0, 16(s0)
    lw   t1, 20(s0)
    bne  t0, t1, L14
    li   a0, 61
    li   a7, 11
    ecall
    j    L15
L14:
    li   a0, 60
    li   a7, 11
    ecall
L15:
L13:
    li   a7, 10
    ecall
