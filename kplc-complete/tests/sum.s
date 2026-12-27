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
    addi t0, t0, 1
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
    li   t0, 7
    sw   t0, 28(s0)
    li   t0, 6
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
    addi t1, t1, -1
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
    lw   t0, 16(s0)
    lw   t1, 20(s0)
    add  t0, t0, t1
    addi t0, t0, 1
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 28(s0)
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
    addi t0, t0, 100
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
    li   t0, 13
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
    mv   a0, zero
    li   a7, 1
    ecall
L3:
    li   a7, 10
    ecall
