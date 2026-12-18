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
    li   t0, 1
    li   t1, 2
    li   t3, 3
    li   t4, 4
    li   t5, 5
    li   t6, 6
    li   s1, 7
    li   s2, 8
    li   s3, 9
    li   s4, 10
    lw   s5, 16(s0)
    add  s4, s4, s5
    add  s3, s3, s4
    add  s2, s2, s3
    add  s1, s1, s2
    add  t6, t6, s1
    add  t5, t5, t6
    add  t4, t4, t5
    add  t3, t3, t4
    add  t1, t1, t3
    add  t0, t0, t1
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
    li   t1, 0
    bne  t0, t1, L3
    li   t0, 0
    sw   t0, 0(s0)
    j    L4
L3:
    li   t0, 1
    li   t1, 2
    li   t3, 3
    li   t4, 4
    li   t5, 5
    li   t6, 6
    li   s1, 7
    li   s2, 8
    li   s3, 9
    li   s4, 10
    lw   s5, 16(s0)
    mv   a0, s5
    addi sp, sp, -40
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    sw   t3, 8(sp)
    sw   t4, 12(sp)
    sw   t5, 16(sp)
    sw   t6, 20(sp)
    sw   s1, 24(sp)
    sw   s2, 28(sp)
    sw   s3, 32(sp)
    sw   s4, 36(sp)
    mv   t2, s0
    jal  ra, LEAF_2
    lw   t0, 0(sp)
    lw   t1, 4(sp)
    lw   t3, 8(sp)
    lw   t4, 12(sp)
    lw   t5, 16(sp)
    lw   t6, 20(sp)
    lw   s1, 24(sp)
    lw   s2, 28(sp)
    lw   s3, 32(sp)
    lw   s4, 36(sp)
    addi sp, sp, 40
    mv   s5, a0
    lw   s6, 16(s0)
    li   s7, 1
    sub  s6, s6, s7
    mv   a0, s6
    addi sp, sp, -44
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    sw   t3, 8(sp)
    sw   t4, 12(sp)
    sw   t5, 16(sp)
    sw   t6, 20(sp)
    sw   s1, 24(sp)
    sw   s2, 28(sp)
    sw   s3, 32(sp)
    sw   s4, 36(sp)
    sw   s5, 40(sp)
    lw   t2, 12(s0)
    jal  ra, DEEP_1
    lw   t0, 0(sp)
    lw   t1, 4(sp)
    lw   t3, 8(sp)
    lw   t4, 12(sp)
    lw   t5, 16(sp)
    lw   t6, 20(sp)
    lw   s1, 24(sp)
    lw   s2, 28(sp)
    lw   s3, 32(sp)
    lw   s4, 36(sp)
    lw   s5, 40(sp)
    addi sp, sp, 44
    mv   s6, a0
    add  s5, s5, s6
    add  s4, s4, s5
    add  s3, s3, s4
    add  s2, s2, s3
    add  s1, s1, s2
    add  t6, t6, s1
    add  t5, t5, t6
    add  t4, t4, t5
    add  t3, t3, t4
    add  t1, t1, t3
    add  t0, t0, t1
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
    li   t0, 0
    sw   t0, 16(s0)
    li   t0, 1
    sw   t0, 20(s0)
L5:
    lw   t0, 20(s0)
    li   t1, 200
    blt  t1, t0, L6
    li   t0, 100
    li   t1, 200
    li   t3, 300
    li   t4, 400
    li   t5, 500
    li   t6, 600
    li   s1, 700
    li   s2, 800
    li   s3, 900
    li   s4, 1000
    li   s5, 3
    mv   a0, s5
    addi sp, sp, -40
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    sw   t3, 8(sp)
    sw   t4, 12(sp)
    sw   t5, 16(sp)
    sw   t6, 20(sp)
    sw   s1, 24(sp)
    sw   s2, 28(sp)
    sw   s3, 32(sp)
    sw   s4, 36(sp)
    mv   t2, s0
    jal  ra, DEEP_1
    lw   t0, 0(sp)
    lw   t1, 4(sp)
    lw   t3, 8(sp)
    lw   t4, 12(sp)
    lw   t5, 16(sp)
    lw   t6, 20(sp)
    lw   s1, 24(sp)
    lw   s2, 28(sp)
    lw   s3, 32(sp)
    lw   s4, 36(sp)
    addi sp, sp, 40
    mv   s5, a0
    li   s6, 3
    mv   a0, s6
    addi sp, sp, -44
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    sw   t3, 8(sp)
    sw   t4, 12(sp)
    sw   t5, 16(sp)
    sw   t6, 20(sp)
    sw   s1, 24(sp)
    sw   s2, 28(sp)
    sw   s3, 32(sp)
    sw   s4, 36(sp)
    sw   s5, 40(sp)
    mv   t2, s0
    jal  ra, DEEP_1
    lw   t0, 0(sp)
    lw   t1, 4(sp)
    lw   t3, 8(sp)
    lw   t4, 12(sp)
    lw   t5, 16(sp)
    lw   t6, 20(sp)
    lw   s1, 24(sp)
    lw   s2, 28(sp)
    lw   s3, 32(sp)
    lw   s4, 36(sp)
    lw   s5, 40(sp)
    addi sp, sp, 44
    mv   s6, a0
    sub  s5, s5, s6
    add  s4, s4, s5
    add  s3, s3, s4
    add  s2, s2, s3
    add  s1, s1, s2
    add  t6, t6, s1
    add  t5, t5, t6
    add  t4, t4, t5
    add  t3, t3, t4
    add  t1, t1, t3
    add  t0, t0, t1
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
