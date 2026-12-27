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
    addi t0, t0, 1
    sw   t0, 0(s0)
    lw   a0, 0(s0)
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret

# PROGRAM PEEP
main:
    addi sp, sp, -40
    mv   s0, sp
    li   t0, 10
    sw   t0, 16(s0)
    lw   t0, 16(s0)
    addi a0, t0, -1
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 16(s0)
    addi a0, t0, -10
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 16(s0)
    li   t1, -2147483648
    add  a0, t0, t1
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 7
    sw   t0, 28(s0)
    li   t0, 1
    sw   t0, 16(s0)
    lw   t0, 16(s0)
    addi t0, t0, 1
    slli t0, t0, 2
    add  t0, s0, t0
    lw   a0, 20(t0)
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   a0, 16(s0)
    mv   t2, s0
    jal  ra, F_1
    mv   t0, a0
    lw   a0, 16(s0)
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
    add  t0, t0, a0
    sw   t0, 16(s0)
    lw   a0, 16(s0)
    li   a7, 1
    ecall
    li   a7, 10
    ecall
