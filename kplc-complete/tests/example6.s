.text
    j    main

# FUNCTION F (khong frame)
F_1:
    mv   s11, a0
    mv   s10, a1
    li   s9, 10
    mv   a0, s9
    ret

# PROCEDURE P
P_2:
    addi sp, sp, -64
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    mv   s11, a0
    li   t0, 97
    sw   t0, 60(s0)
    li   t0, 10
    addi a1, s0, 60
    mv   a0, t0
    lw   t2, 12(s0)
    jal  ra, F_1
    mv   s11, a0
    lw   ra, 8(s0)
    addi sp, s0, 64
    lw   s0, 4(s0)
    ret

# PROGRAM EXAMPLE6
main:
    addi sp, sp, -420
    mv   s0, sp
    li   a0, 10
    mv   t2, s0
    jal  ra, P_2
    li   a7, 10
    ecall
