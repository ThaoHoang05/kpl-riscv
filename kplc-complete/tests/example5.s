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
    lw   a0, 0(s0)
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret

# PROGRAM EXAMPLE5
main:
    addi sp, sp, -16
    mv   s0, sp
    li   a7, 10
    ecall
