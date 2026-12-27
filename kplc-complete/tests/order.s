.text
    j    main

# FUNCTION BUMP
BUMP_1:
    addi sp, sp, -20
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    lw   t0, 16(s0)
    lw   t1, 16(s0)
    lw   t1, 0(t1)
    addi t1, t1, 10
    sw   t1, 0(t0)
    lw   t0, 16(s0)
    lw   t0, 0(t0)
    sw   t0, 0(s0)
    lw   a0, 0(s0)
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret

# FUNCTION G
G_2:
    addi sp, sp, -16
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    lw   t0, 12(s0)
    lw   t1, 12(s0)
    lw   t1, 16(t1)
    slli t1, t1, 1
    sw   t1, 16(t0)
    li   t0, 1
    sw   t0, 0(s0)
    lw   a0, 0(s0)
    lw   ra, 8(s0)
    addi sp, s0, 16
    lw   s0, 4(s0)
    ret

# PROGRAM ORD
main:
    addi sp, sp, -80
    mv   s0, sp
    li   t0, 1
    sw   t0, 16(s0)
    lw   t0, 16(s0)
    addi t1, s0, 16
    mv   a0, t1
    addi sp, sp, -4
    sw   t0, 0(sp)
    mv   t2, s0
    jal  ra, BUMP_1
    lw   t0, 0(sp)
    addi sp, sp, 4
    mv   t1, a0
    add  t0, t0, t1
    sw   t0, 20(s0)
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    addi t0, s0, 16
    mv   a0, t0
    mv   t2, s0
    jal  ra, BUMP_1
    mv   t0, a0
    lw   t1, 16(s0)
    sub  t0, t0, t1
    sw   t0, 20(s0)
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 3
    sw   t0, 16(s0)
    lw   t0, 16(s0)
    lw   t1, 16(s0)
    addi sp, sp, -8
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    mv   t2, s0
    jal  ra, G_2
    lw   t0, 0(sp)
    lw   t1, 4(sp)
    addi sp, sp, 8
    mv   t3, a0
    add  t1, t1, t3
    mul  t0, t0, t1
    sw   t0, 20(s0)
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 3
    sw   t0, 16(s0)
    lw   t0, 16(s0)
    addi sp, sp, -4
    sw   t0, 0(sp)
    mv   t2, s0
    jal  ra, G_2
    lw   t0, 0(sp)
    addi sp, sp, 4
    mv   t1, a0
    add  t0, t0, t1
    lw   t1, 16(s0)
    mul  t0, t0, t1
    sw   t0, 20(s0)
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 12
    sw   t0, 20(s0)
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, -3
    sw   t0, 20(s0)
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 9
    sw   t0, 16(s0)
    lw   t0, 16(s0)
    neg  t0, t0
    sw   t0, 20(s0)
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 16(s0)
    li   t1, 3000
    sub  t0, t0, t1
    li   t1, 100000
    add  t0, t0, t1
    lw   t1, 16(s0)
    slli t1, t1, 3
    sub  t0, t0, t1
    lw   t1, 16(s0)
    add  t0, t0, t1
    li   t1, 0
    lw   t3, 16(s0)
    mul  t1, t1, t3
    add  t0, t0, t1
    sw   t0, 20(s0)
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 16(s0)
    lw   t1, 16(s0)
    addi t1, t1, -1
    sub  t0, t0, t1
    lw   t1, 16(s0)
    sub  t0, t1, t0
    li   t1, 10
    sub  t0, t1, t0
    sw   t0, 20(s0)
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 16(s0)
    addi t0, t0, 2
    lw   t1, 16(s0)
    addi t1, t1, 3
    mul  t0, t0, t1
    lw   t1, 16(s0)
    addi t1, t1, 4
    lw   t3, 16(s0)
    mul  t1, t1, t3
    sub  t0, t0, t1
    lw   t1, 16(s0)
    addi t1, t1, 1
    sub  t0, t1, t0
    sw   t0, 20(s0)
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 16(s0)
    addi t0, t0, -7
    lw   t1, 16(s0)
    addi t1, t1, -8
    mul  t0, t0, t1
    lw   t1, 16(s0)
    addi t1, t1, 1
    div  t0, t1, t0
    sw   t0, 20(s0)
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    sw   zero, 24(s0)
L3:
    lw   t0, 24(s0)
    li   t1, 3
    blt  t1, t0, L4
    lw   t0, 24(s0)
    slli t0, t0, 2
    add  t0, s0, t0
    lw   t1, 24(s0)
    lw   t3, 24(s0)
    mul  t1, t1, t3
    sw   t1, 28(t0)
    lw   t0, 24(s0)
    addi t0, t0, 1
    sw   t0, 24(s0)
    j    L3
L4:
    lw   t0, 32(s0)
    lw   t1, 40(s0)
    add  t0, t0, t1
    sw   t0, 36(s0)
    lw   t0, 36(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 7
    sw   t0, 64(s0)
    li   t0, 1
    sw   t0, 24(s0)
    lw   t0, 24(s0)
    li   a7, 12
    mul  t0, t0, a7
    add  t0, s0, t0
    lw   t1, 24(s0)
    addi t1, t1, 1
    slli t1, t1, 2
    add  t0, t0, t1
    lw   t0, 44(t0)
    lw   t1, 64(s0)
    add  t0, t0, t1
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    j    L5
    li   t0, 111
    mv   a0, t0
    li   a7, 1
    ecall
    j    L6
L5:
    li   t0, 222
    mv   a0, t0
    li   a7, 1
    ecall
L6:
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 16(s0)
    lw   t1, 16(s0)
    mul  t0, t0, t1
    lw   t1, 16(s0)
    addi t1, t1, 1
    bge  t1, t0, L7
    li   t0, 1
    mv   a0, t0
    li   a7, 1
    ecall
    j    L8
L7:
    mv   a0, zero
    li   a7, 1
    ecall
L8:
    lw   t0, 16(s0)
    addi t0, t0, -9
    bne  zero, t0, L9
    li   t0, 1
    mv   a0, t0
    li   a7, 1
    ecall
    j    L10
L9:
    mv   a0, zero
    li   a7, 1
    ecall
L10:
    lw   t0, 16(s0)
    addi t0, t0, 2
    lw   t1, 16(s0)
    addi t1, t1, 3
    mul  t0, t0, t1
    lw   t1, 16(s0)
    addi t1, t1, 1
    blt  t0, t1, L11
    li   t0, 1
    mv   a0, t0
    li   a7, 1
    ecall
    j    L12
L11:
    mv   a0, zero
    li   a7, 1
    ecall
L12:
    lw   t0, 16(s0)
    addi t0, t0, 2
    lw   t1, 16(s0)
    addi t1, t1, 3
    mul  t0, t0, t1
    lw   t1, 16(s0)
    addi t1, t1, 1
    bge  t0, t1, L13
    li   t0, 1
    mv   a0, t0
    li   a7, 1
    ecall
    j    L14
L13:
    mv   a0, zero
    li   a7, 1
    ecall
L14:
    lw   t0, 16(s0)
    blt  t0, zero, L15
    li   t0, 1
    mv   a0, t0
    li   a7, 1
    ecall
    j    L16
L15:
    mv   a0, zero
    li   a7, 1
    ecall
L16:
    li   a0, 10
    li   a7, 11
    ecall
    sw   zero, 16(s0)
L17:
    lw   t0, 16(s0)
    li   t1, 5
    bge  t0, t1, L18
    lw   t0, 16(s0)
    addi t0, t0, 1
    sw   t0, 16(s0)
    j    L17
L18:
    lw   t0, 16(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 20(s0)
    lw   t1, 16(s0)
    sw   t1, 20(s0)
    sw   t0, 16(s0)
    lw   t0, 16(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    sw   zero, 16(s0)
    lw   t0, 16(s0)
    addi sp, sp, -4
    sw   t0, 0(sp)
    mv   t2, s0
    jal  ra, G_2
    lw   t0, 0(sp)
    addi sp, sp, 4
    mv   t1, a0
    addi t1, t1, 1
    add  t0, t0, t1
    lw   t1, 16(s0)
    add  t0, t0, t1
    sw   t0, 20(s0)
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 90
    mv   a0, t0
    li   a7, 11
    ecall
    li   a7, 10
    ecall
