.text
    j    main

# PROCEDURE HANOI
HANOI_1:
    addi sp, sp, -28
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    sw   a1, 20(s0)
    sw   a2, 24(s0)
    lw   t0, 16(s0)
    li   t1, 0
    beq  t0, t1, L2
    lw   t0, 16(s0)
    li   t1, 1
    sub  t0, t0, t1
    lw   t1, 20(s0)
    li   t3, 6
    lw   t4, 20(s0)
    sub  t3, t3, t4
    lw   t4, 24(s0)
    sub  t3, t3, t4
    mv   a2, t3
    mv   a1, t1
    mv   a0, t0
    lw   t2, 12(s0)
    jal  ra, HANOI_1
    lw   t0, 12(s0)
    lw   t1, 12(s0)
    lw   t1, 16(t1)
    li   t3, 1
    add  t1, t1, t3
    sw   t1, 16(t0)
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 12(s0)
    lw   t0, 16(t0)
    mv   a0, t0
    li   a7, 1
    ecall
    lw   t0, 16(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    lw   t0, 24(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    lw   t0, 16(s0)
    li   t1, 1
    sub  t0, t0, t1
    li   t1, 6
    lw   t3, 20(s0)
    sub  t1, t1, t3
    lw   t3, 24(s0)
    sub  t1, t1, t3
    lw   t3, 24(s0)
    mv   a2, t3
    mv   a1, t1
    mv   a0, t0
    lw   t2, 12(s0)
    jal  ra, HANOI_1
L2:
    lw   ra, 8(s0)
    addi sp, s0, 28
    lw   s0, 4(s0)
    ret

# PROGRAM EXAMPLE3
main:
    addi sp, sp, -36
    mv   s0, sp
    li   t0, 1
    sw   t0, 20(s0)
L3:
    lw   t0, 20(s0)
    li   t1, 4
    blt  t1, t0, L4
    li   t0, 1
    sw   t0, 16(s0)
L5:
    lw   t0, 16(s0)
    li   t1, 4
    blt  t1, t0, L6
    li   t0, 32
    mv   a0, t0
    li   a7, 11
    ecall
    lw   t0, 16(s0)
    addi t0, t0, 1
    sw   t0, 16(s0)
    j    L5
L6:
    li   a7, 12
    ecall
    mv   t0, a0
    sw   t0, 32(s0)
    lw   t0, 32(s0)
    mv   a0, t0
    li   a7, 11
    ecall
    lw   t0, 20(s0)
    addi t0, t0, 1
    sw   t0, 20(s0)
    j    L3
L4:
    li   t0, 1
    sw   t0, 24(s0)
    li   t0, 2
    sw   t0, 28(s0)
    li   t0, 2
    sw   t0, 20(s0)
L7:
    lw   t0, 20(s0)
    li   t1, 4
    blt  t1, t0, L8
    li   t0, 0
    sw   t0, 16(s0)
    lw   t0, 20(s0)
    lw   t1, 24(s0)
    lw   t3, 28(s0)
    mv   a2, t3
    mv   a1, t1
    mv   a0, t0
    mv   t2, s0
    jal  ra, HANOI_1
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 20(s0)
    addi t0, t0, 1
    sw   t0, 20(s0)
    j    L7
L8:
    li   a7, 10
    ecall
