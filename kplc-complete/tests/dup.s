.text
    j    main

# PROGRAM DUP
main:
    addi sp, sp, -24
    mv   s0, sp
    li   t0, 1
    li   t1, 2
    sw   t0, 16(s0)
    sw   t1, 16(s0)
    lw   a0, 16(s0)
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 5
    sw   t0, 16(s0)
    li   t0, 7
    sw   t0, 20(s0)
    lw   t0, 20(s0)
    lw   t1, 16(s0)
    li   t3, 9
    sw   t0, 16(s0)
    sw   t1, 20(s0)
    sw   t3, 16(s0)
    lw   a0, 16(s0)
    li   a7, 1
    ecall
    lw   a0, 20(s0)
    li   a7, 1
    ecall
    li   a7, 10
    ecall
