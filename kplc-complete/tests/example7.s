.text
    j    main

# PROGRAM EXAMPLE2
main:
    addi sp, sp, -20
    mv   s0, sp
    li   t0, 1
    sw   t0, 16(s0)
L1:
    lw   t0, 16(s0)
    li   t1, 7
    blt  t1, t0, L2
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 16(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    lw   t0, 16(s0)
    addi t0, t0, 1
    sw   t0, 16(s0)
    j    L1
L2:
    li   a7, 10
    ecall
