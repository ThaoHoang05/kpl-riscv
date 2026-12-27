.text
    j    main

# PROGRAM EXAMPLE2
main:
    li   a7, -4044
    add  sp, sp, a7
    mv   s0, sp
    li   a7, 5
    ecall
    mv   s10, a0
    li   a7, 5
    ecall
    mv   s11, a0
    li   a7, 5
    ecall
    mv   s9, a0
    mv   s8, zero
L1:
    addi t0, s10, -1
    blt  t0, s8, L2
    mv   s7, zero
L3:
    addi t0, s11, -1
    blt  t0, s7, L4
    mv   s6, zero
L5:
    addi t0, s9, -1
    blt  t0, s6, L6
    li   a7, 400
    mul  t0, s8, a7
    add  t0, s0, t0
    li   a7, 40
    mul  t1, s7, a7
    add  t0, t0, t1
    slli t1, s6, 2
    add  t0, t0, t1
    li   a7, 5
    ecall
    sw   a0, 28(t0)
    addi s6, s6, 1
    j    L5
L6:
    addi s7, s7, 1
    j    L3
L4:
    addi s8, s8, 1
    j    L1
L2:
    mv   s5, zero
    mv   s8, zero
L7:
    addi t0, s10, -1
    blt  t0, s8, L8
    mv   s7, zero
L9:
    addi t0, s11, -1
    blt  t0, s7, L10
    mv   s6, zero
L11:
    addi t0, s9, -1
    blt  t0, s6, L12
    li   a7, 400
    mul  t0, s8, a7
    add  t0, s0, t0
    li   a7, 40
    mul  t1, s7, a7
    add  t0, t0, t1
    slli t1, s6, 2
    add  t0, t0, t1
    lw   t0, 28(t0)
    add  s5, s5, t0
    addi s6, s6, 1
    j    L11
L12:
    addi s7, s7, 1
    j    L9
L10:
    addi s8, s8, 1
    j    L7
L8:
    mv   a0, s5
    li   a7, 1
    ecall
    li   a7, 10
    ecall
