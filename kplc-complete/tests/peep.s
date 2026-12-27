.text
    j    main

# FUNCTION F (khong frame)
F_1:
    mv   s11, a0
    addi s10, s11, 1
    mv   a0, s10
    ret

# PROGRAM PEEP
main:
    addi sp, sp, -40
    mv   s0, sp
    li   s11, 10
    addi a0, s11, -1
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    addi a0, s11, -10
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, -2147483648
    add  a0, s11, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 7
    sw   t0, 28(s0)
    li   s11, 1
    addi t0, s11, 1
    slli t0, t0, 2
    add  t0, s0, t0
    lw   a0, 20(t0)
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    mv   a0, s11
    addi sp, sp, -4
    sw   s11, 0(sp)
    mv   t2, s0
    jal  ra, F_1
    lw   s11, 0(sp)
    addi sp, sp, 4
    mv   t0, a0
    mv   a0, s11
    addi sp, sp, -4
    sw   t0, 0(sp)
    mv   t2, s0
    jal  ra, F_1
    lw   t0, 0(sp)
    addi sp, sp, 4
    addi sp, sp, -4
    sw   t0, 0(sp)
    mv   t2, s0
    jal  ra, F_1
    lw   t0, 0(sp)
    addi sp, sp, 4
    mul  t0, t0, a0
    li   a0, 2
    addi sp, sp, -4
    sw   t0, 0(sp)
    mv   t2, s0
    jal  ra, F_1
    lw   t0, 0(sp)
    addi sp, sp, 4
    add  s11, t0, a0
    mv   a0, s11
    li   a7, 1
    ecall
    li   a7, 10
    ecall
