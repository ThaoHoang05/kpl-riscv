.text
    j    main

# PROGRAM EXAMPLE2
main:
    li   a7, -4044
    add  sp, sp, a7
    mv   s0, sp
    li   a7, 5
    ecall
    mv   t0, a0
    sw   t0, 20(s0)
    li   a7, 5
    ecall
    mv   t0, a0
    sw   t0, 16(s0)
    li   a7, 5
    ecall
    mv   t0, a0
    sw   t0, 24(s0)
    li   t0, 0
    li   a7, 4028
    add  a7, a7, s0
    sw   t0, 0(a7)
L1:
    li   a7, 4028
    add  a7, a7, s0
    lw   t0, 0(a7)
    lw   t1, 20(s0)
    li   t3, 1
    sub  t1, t1, t3
    blt  t1, t0, L2
    li   t0, 0
    li   a7, 4032
    add  a7, a7, s0
    sw   t0, 0(a7)
L3:
    li   a7, 4032
    add  a7, a7, s0
    lw   t0, 0(a7)
    lw   t1, 16(s0)
    li   t3, 1
    sub  t1, t1, t3
    blt  t1, t0, L4
    li   t0, 0
    li   a7, 4036
    add  a7, a7, s0
    sw   t0, 0(a7)
L5:
    li   a7, 4036
    add  a7, a7, s0
    lw   t0, 0(a7)
    lw   t1, 24(s0)
    li   t3, 1
    sub  t1, t1, t3
    blt  t1, t0, L6
    li   a7, 4028
    add  a7, a7, s0
    lw   t0, 0(a7)
    li   a7, 400
    mul  t0, t0, a7
    add  t0, s0, t0
    li   a7, 4032
    add  a7, a7, s0
    lw   t1, 0(a7)
    li   a7, 40
    mul  t1, t1, a7
    add  t0, t0, t1
    li   a7, 4036
    add  a7, a7, s0
    lw   t1, 0(a7)
    slli t1, t1, 2
    add  t0, t0, t1
    li   a7, 5
    ecall
    mv   t1, a0
    sw   t1, 28(t0)
    li   a7, 4036
    add  a7, a7, s0
    lw   t0, 0(a7)
    addi t0, t0, 1
    li   a7, 4036
    add  a7, a7, s0
    sw   t0, 0(a7)
    j    L5
L6:
    li   a7, 4032
    add  a7, a7, s0
    lw   t0, 0(a7)
    addi t0, t0, 1
    li   a7, 4032
    add  a7, a7, s0
    sw   t0, 0(a7)
    j    L3
L4:
    li   a7, 4028
    add  a7, a7, s0
    lw   t0, 0(a7)
    addi t0, t0, 1
    li   a7, 4028
    add  a7, a7, s0
    sw   t0, 0(a7)
    j    L1
L2:
    li   t0, 0
    li   a7, 4040
    add  a7, a7, s0
    sw   t0, 0(a7)
    li   t0, 0
    li   a7, 4028
    add  a7, a7, s0
    sw   t0, 0(a7)
L7:
    li   a7, 4028
    add  a7, a7, s0
    lw   t0, 0(a7)
    lw   t1, 20(s0)
    li   t3, 1
    sub  t1, t1, t3
    blt  t1, t0, L8
    li   t0, 0
    li   a7, 4032
    add  a7, a7, s0
    sw   t0, 0(a7)
L9:
    li   a7, 4032
    add  a7, a7, s0
    lw   t0, 0(a7)
    lw   t1, 16(s0)
    li   t3, 1
    sub  t1, t1, t3
    blt  t1, t0, L10
    li   t0, 0
    li   a7, 4036
    add  a7, a7, s0
    sw   t0, 0(a7)
L11:
    li   a7, 4036
    add  a7, a7, s0
    lw   t0, 0(a7)
    lw   t1, 24(s0)
    li   t3, 1
    sub  t1, t1, t3
    blt  t1, t0, L12
    li   a7, 4040
    add  a7, a7, s0
    lw   t0, 0(a7)
    li   a7, 4028
    add  a7, a7, s0
    lw   t1, 0(a7)
    li   a7, 400
    mul  t1, t1, a7
    add  t1, s0, t1
    li   a7, 4032
    add  a7, a7, s0
    lw   t3, 0(a7)
    li   a7, 40
    mul  t3, t3, a7
    add  t1, t1, t3
    li   a7, 4036
    add  a7, a7, s0
    lw   t3, 0(a7)
    slli t3, t3, 2
    add  t1, t1, t3
    lw   t1, 28(t1)
    add  t0, t0, t1
    li   a7, 4040
    add  a7, a7, s0
    sw   t0, 0(a7)
    li   a7, 4036
    add  a7, a7, s0
    lw   t0, 0(a7)
    addi t0, t0, 1
    li   a7, 4036
    add  a7, a7, s0
    sw   t0, 0(a7)
    j    L11
L12:
    li   a7, 4032
    add  a7, a7, s0
    lw   t0, 0(a7)
    addi t0, t0, 1
    li   a7, 4032
    add  a7, a7, s0
    sw   t0, 0(a7)
    j    L9
L10:
    li   a7, 4028
    add  a7, a7, s0
    lw   t0, 0(a7)
    addi t0, t0, 1
    li   a7, 4028
    add  a7, a7, s0
    sw   t0, 0(a7)
    j    L7
L8:
    li   a7, 4040
    add  a7, a7, s0
    lw   t0, 0(a7)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a7, 10
    ecall
