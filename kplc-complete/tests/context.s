.text
    j    main

# FUNCTION LEAF
LEAF_2:
    addi sp, sp, -20
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    lw   t0, 16(s0)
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
    sw   t0, 0(s0)
    lw   a0, 0(s0)
    lw   ra, 8(s0)
    addi sp, s0, 20
    lw   s0, 4(s0)
    ret

# FUNCTION DEEP
DEEP_1:
    addi sp, sp, -24
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    lw   t0, 16(s0)
    sw   t0, 20(s0)
    lw   t0, 16(s0)
    bne  t0, zero, L3
    sw   zero, 0(s0)
    j    L4
L3:
    lw   t0, 16(s0)
    mv   a0, t0
    mv   t2, s0
    jal  ra, LEAF_2
    mv   t0, a0
    lw   t1, 16(s0)
    addi t1, t1, -1
    mv   a0, t1
    addi sp, sp, -4
    sw   t0, 0(sp)
    lw   t2, 12(s0)
    jal  ra, DEEP_1
    lw   t0, 0(sp)
    addi sp, sp, 4
    mv   t1, a0
    add  t0, t0, t1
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
    sw   t0, 0(s0)
L4:
    lw   a0, 0(s0)
    lw   ra, 8(s0)
    addi sp, s0, 24
    lw   s0, 4(s0)
    ret

# PROGRAM CTX
main:
    addi sp, sp, -24
    mv   s0, sp
    sw   zero, 16(s0)
    li   t0, 1
    sw   t0, 20(s0)
L5:
    lw   t0, 20(s0)
    li   t1, 200
    blt  t1, t0, L6
    li   t0, 3
    mv   a0, t0
    mv   t2, s0
    jal  ra, DEEP_1
    mv   t0, a0
    li   t1, 3
    mv   a0, t1
    addi sp, sp, -4
    sw   t0, 0(sp)
    mv   t2, s0
    jal  ra, DEEP_1
    lw   t0, 0(sp)
    addi sp, sp, 4
    mv   t1, a0
    sub  t0, t0, t1
    addi t0, t0, 1000
    addi t0, t0, 900
    addi t0, t0, 800
    addi t0, t0, 700
    addi t0, t0, 600
    addi t0, t0, 500
    addi t0, t0, 400
    addi t0, t0, 300
    addi t0, t0, 200
    addi t0, t0, 100
    sw   t0, 16(s0)
    lw   t0, 20(s0)
    addi t0, t0, 1
    sw   t0, 20(s0)
    j    L5
L6:
    lw   t0, 16(s0)
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   t0, 3
    mv   a0, t0
    mv   t2, s0
    jal  ra, DEEP_1
    mv   t0, a0
    mv   a0, t0
    li   a7, 1
    ecall
    li   a7, 10
    ecall
