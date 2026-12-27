.text
    j    main

# FUNCTION F (khong frame)
F_1:
    mv   s11, a0
    add  t0, s11, s11
    addi s10, t0, 1
    mv   a0, s10
    ret

# PROGRAM S
main:
    addi sp, sp, -36
    mv   s0, sp
    li   s11, 2
    li   s10, 5
    li   t0, 7
    sw   t0, 28(s0)
    li   a0, 6
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 3
    mul  t0, s11, t0
    addi t1, s10, -1
    add  t0, t0, t1
    neg  t1, s11
    add  a0, t0, t1
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    add  t0, s11, s10
    addi a0, t0, 1
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 28(s0)
    mv   a0, s11
    addi sp, sp, -12
    sw   t0, 0(sp)
    sw   s10, 4(sp)
    sw   s11, 8(sp)
    mv   t2, s0
    jal  ra, F_1
    lw   t0, 0(sp)
    lw   s10, 4(sp)
    lw   s11, 8(sp)
    addi sp, sp, 12
    add  t0, t0, a0
    addi a0, t0, 100
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   a0, 42
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   a0, 13
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    add  t0, s11, s10
    li   t1, 7
    bne  t0, t1, L2
    li   a0, 1
    li   a7, 1
    ecall
    j    L3
L2:
    mv   a0, zero
    li   a7, 1
    ecall
L3:
    li   a7, 10
    ecall
