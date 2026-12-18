.text
    j    main

# FUNCTION F
F_1:
    addi sp, sp, -24
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    sw   a1, 20(s0)
    li   t0, 10
    sw   t0, 0(s0)
    lw   a0, 0(s0)
    lw   ra, 8(s0)
    addi sp, s0, 24
    lw   s0, 4(s0)
    ret

# PROCEDURE P
P_2:
    addi sp, sp, -64
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    li   t0, 97
    sw   t0, 60(s0)
    li   t0, 10
    addi t1, s0, 60
    mv   a1, t1
    mv   a0, t0
    lw   t2, 12(s0)
    jal  ra, F_1
    mv   t0, a0
    sw   t0, 16(s0)
    lw   ra, 8(s0)
    addi sp, s0, 64
    lw   s0, 4(s0)
    ret

# PROGRAM EXAMPLE6
main:
    addi sp, sp, -420
    mv   s0, sp
    li   t0, 10
    mv   a0, t0
    mv   t2, s0
    jal  ra, P_2
    li   a7, 10
    ecall
