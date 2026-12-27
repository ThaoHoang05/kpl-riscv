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
    addi t3, t3, 10
    li   t4, 107
    sw   t4, 28(s0)
    sw   t3, 24(s0)
    sw   t1, 20(s0)
    sw   t0, 16(s0)
    lw   t0, 16(s0)
    slli t0, t0, 1
    lw   t1, 20(s0)
    sw   t1, 36(s0)
    sw   t0, 32(s0)
    lw   t0, 36(s0)
    lw   t1, 32(s0)
    sw   t1, 36(s0)
    sw   t0, 32(s0)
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
    lw   t0, 32(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 36(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a7, 10
    ecall
