.text
    j    main

# PROGRAM T
main:
    addi sp, sp, -44
    mv   s0, sp
    li   s11, 1
    li   s10, 2
    li   s9, 3
    li   s8, 113
    addi t0, s10, 10
    li   t1, 107
    mv   t3, s11
    mv   s11, s9
    mv   s10, t3
    mv   s9, t0
    mv   s8, t1
    slli t0, s11, 1
    sw   t0, 32(s0)
    sw   s10, 36(s0)
    lw   t0, 36(s0)
    lw   t1, 32(s0)
    sw   t0, 32(s0)
    sw   t1, 36(s0)
    mv   a0, s11
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    mv   a0, s10
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    mv   a0, s9
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    mv   a0, s8
    li   a7, 11
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   a0, 32(s0)
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   a0, 36(s0)
    li   a7, 1
    ecall
    li   a7, 10
    ecall
