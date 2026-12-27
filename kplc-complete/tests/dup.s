.text
    j    main

# PROGRAM DUP
main:
    li   t0, 1
    li   t1, 2
    mv   s11, t0
    mv   s11, t1
    mv   a0, s11
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   s11, 5
    li   s10, 7
    li   t0, 9
    mv   t1, s11
    mv   s11, s10
    mv   s10, t1
    mv   s11, t0
    mv   a0, s11
    li   a7, 1
    ecall
    mv   a0, s10
    li   a7, 1
    ecall
    li   a7, 10
    ecall
