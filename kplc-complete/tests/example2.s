.text
    j    main

# FUNCTION F
F_1:
    addi sp, sp, -20
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    mv   s11, a0
    bne  s11, zero, L2
    li   s10, 1
    j    L3
L2:
    addi a0, s11, -1
    addi sp, sp, -4
    sw   s11, 0(sp)
    lw   t2, 12(s0)
    jal  ra, F_1
    lw   s11, 0(sp)
    addi sp, sp, 4
    mul  s10, s11, a0
L3:
    mv   a0, s10
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret

# PROGRAM EXAMPLE2
main:
    li   s11, 1
L4:
    li   t0, 7
    blt  t0, s11, L5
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
    li   a7, 1
    ecall
    addi s11, s11, 1
    j    L4
L5:
    li   a7, 10
    ecall
