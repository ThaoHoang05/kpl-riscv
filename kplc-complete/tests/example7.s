.text
    j    main

# PROGRAM EXAMPLE2
main:
    li   s11, 1
L1:
    li   t0, 7
    blt  t0, s11, L2
    li   a0, 10
    li   a7, 11
    ecall
    mv   a0, s11
    li   a7, 1
    ecall
    addi s11, s11, 1
    j    L1
L2:
    li   a7, 10
    ecall
