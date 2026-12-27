.text
    j    main

# FUNCTION F (khong frame)
F_1:
    mv   s11, a0
    mv   a0, s10
    ret

# PROGRAM EXAMPLE5
main:
    li   a7, 10
    ecall
