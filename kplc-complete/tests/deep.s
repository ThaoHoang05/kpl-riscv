.text
    j    main

# FUNCTION ONE (khong frame)
ONE_1:
    li   s11, 1
    mv   a0, s11
    ret

# PROGRAM DEEP
main:
    li   s11, 2
    addi t0, s11, 1
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  t0, s11, t0
    add  a0, s11, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    mv   t2, s0
    jal  ra, ONE_1
    mv   t0, a0
    addi t0, t0, 20
    addi t0, t0, 19
    addi t0, t0, 18
    addi t0, t0, 17
    addi t0, t0, 16
    addi t0, t0, 15
    addi t0, t0, 14
    addi t0, t0, 13
    addi t0, t0, 12
    addi t0, t0, 11
    addi t0, t0, 10
    addi t0, t0, 9
    addi t0, t0, 8
    addi t0, t0, 7
    addi t0, t0, 6
    addi t0, t0, 5
    addi t0, t0, 4
    addi t0, t0, 3
    addi t0, t0, 2
    addi a0, t0, 1
    li   a7, 1
    ecall
    li   a7, 10
    ecall
