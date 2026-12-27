.text
    j    main

# PROGRAM SWAP
main:
    li   s11, 10
    li   s10, 20
    mv   t0, s11
    mv   s11, s10
    mv   s10, t0
    mv   a0, s11
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    mv   a0, s10
    li   a7, 1
    ecall
    li   a7, 10
    ecall
