.text
    j    main

# FUNCTION F
F_1:
    addi sp, sp, -20
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    lw   t0, 16(s0)
    lw   t1, 16(s0)
    add  t0, t0, t1
    li   t1, 1
    add  t0, t0, t1
    sw   t0, 0(s0)
    lw   a0, 0(s0)
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret

# PROGRAM S
main:
    addi sp, sp, -36
    mv   s0, sp
    li   t0, 2
    sw   t0, 16(s0)
    li   t0, 5
    sw   t0, 20(s0)
    li   t0, 1
    slli t0, t0, 2
    add  t0, s0, t0
    li   t1, 7
    sw   t1, 24(t0)
    li   t0, 1
    li   t1, 2
    add  t0, t0, t1
    li   t1, 3
    add  t0, t0, t1
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 16(s0)
    li   t1, 3
    mul  t0, t0, t1
    lw   t1, 20(s0)
    li   t3, 1
    sub  t1, t1, t3
    add  t0, t0, t1
    lw   t1, 16(s0)
    neg  t1, t1
    add  t0, t0, t1
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 1
    lw   t1, 16(s0)
    lw   t3, 20(s0)
    add  t1, t1, t3
    add  t0, t0, t1
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 1
    slli t0, t0, 2
    add  t0, s0, t0
    lw   t0, 24(t0)
    lw   t1, 16(s0)
    mv   a0, t1
    addi sp, sp, -4
    sw   t0, 0(sp)
    mv   t2, s0
    jal  ra, F_1
    lw   t0, 0(sp)
    addi sp, sp, 4
    mv   t1, a0
    add  t0, t0, t1
    li   t1, 100
    add  t0, t0, t1
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 42
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 1
    li   t1, 2
    add  t0, t0, t1
    li   t1, 10
    add  t0, t0, t1
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 16(s0)
    lw   t1, 20(s0)
    add  t0, t0, t1
    li   t1, 7
    bne  t0, t1, L2
    li   t0, 1
    mv   a0, t0
    li   a7, 1
    ecall
    j    L3
L2:
    li   t0, 0
    mv   a0, t0
    li   a7, 1
    ecall
L3:
    li   a7, 10
    ecall
