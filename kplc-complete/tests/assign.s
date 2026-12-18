.text
    j    main

# PROGRAM T
main:
    addi sp, sp, -44
    mv   s0, sp
    li   t0, 1
    sw   t0, 16(s0)
    li   t0, 2
    sw   t0, 20(s0)
    li   t0, 3
    sw   t0, 24(s0)
    li   t0, 113
    sw   t0, 28(s0)
    lw   t0, 24(s0)
    lw   t1, 16(s0)
    lw   t3, 20(s0)
    li   t4, 10
    add  t3, t3, t4
    li   t4, 107
    sw   t4, 28(s0)
    sw   t3, 24(s0)
    sw   t1, 20(s0)
    sw   t0, 16(s0)
    li   t0, 0
    slli t0, t0, 2
    add  t0, s0, t0
    li   t1, 1
    slli t1, t1, 2
    add  t1, s0, t1
    lw   t3, 16(s0)
    li   t4, 2
    mul  t3, t3, t4
    lw   t4, 20(s0)
    sw   t4, 32(t1)
    sw   t3, 32(t0)
    li   t0, 0
    slli t0, t0, 2
    add  t0, s0, t0
    li   t1, 1
    slli t1, t1, 2
    add  t1, s0, t1
    li   t3, 1
    slli t3, t3, 2
    add  t3, s0, t3
    lw   t3, 32(t3)
    li   t4, 0
    slli t4, t4, 2
    add  t4, s0, t4
    lw   t4, 32(t4)
    sw   t4, 32(t1)
    sw   t3, 32(t0)
    lw   t0, 16(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 20(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 24(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 28(s0)
    mv   a0, t0
    li   a7, 11
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 0
    slli t0, t0, 2
    add  t0, s0, t0
    lw   t0, 32(t0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 1
    slli t0, t0, 2
    add  t0, s0, t0
    lw   t0, 32(t0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a7, 10
    ecall
