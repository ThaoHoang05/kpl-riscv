.text
    j    main

# PROGRAM EXAMPLE1
main:
    addi sp, sp, -16
    mv   s0, sp
    li   a7, 10
    ecall
