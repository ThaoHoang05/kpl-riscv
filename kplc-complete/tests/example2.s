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
    bne  t0, zero, L2
    li   t0, 1
    sw   t0, 0(s0)
    j    L3
L2:
    lw   t0, 16(s0)
    lw   t1, 16(s0)
    addi a0, t1, -1
    addi sp, sp, -4
    sw   t0, 0(sp)
    lw   t2, 12(s0)
    jal  ra, F_1
    lw   t0, 0(sp)
    addi sp, sp, 4
    mul  t0, t0, a0
    sw   t0, 0(s0)
L3:
    lw   a0, 0(s0)
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret

# PROGRAM EXAMPLE2
main:
    addi sp, sp, -20
    mv   s0, sp
    li   t0, 1
    sw   t0, 16(s0)
L4:
    lw   t0, 16(s0)
    li   t1, 7
    blt  t1, t0, L5
    li   a0, 10
    li   a7, 11
    ecall
    lw   a0, 16(s0)
    mv   t2, s0
    jal  ra, F_1
    li   a7, 1
    ecall
    lw   t0, 16(s0)
    addi t0, t0, 1
    sw   t0, 16(s0)
    j    L4
L5:
    li   a7, 10
    ecall
