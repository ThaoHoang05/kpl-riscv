.text
    j    main

# FUNCTION ONE
ONE_1:
    addi sp, sp, -16
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    li   t0, 1
    sw   t0, 0(s0)
    lw   a0, 0(s0)
    lw   ra, 8(s0)
    addi sp, s0, 16
    lw   s0, 4(s0)
    ret

# PROGRAM DEEP
main:
    addi sp, sp, -20
    mv   s0, sp
    li   t0, 2
    sw   t0, 16(s0)
    lw   t0, 16(s0)
    lw   t1, 16(s0)
    addi t1, t1, 1
    add  t0, t0, t1
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    lw   t1, 16(s0)
    add  t0, t1, t0
    mv   a0, t0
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
    addi t0, t0, 1
    mv   a0, t0
    li   a7, 1
    ecall
    li   a7, 10
    ecall
