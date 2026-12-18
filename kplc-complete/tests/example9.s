.text
    j    main

# PROCEDURE PSUM1
PSUM1_2:
    addi sp, sp, -28
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    li   t0, 0
    sw   t0, 24(s0)
    li   t0, 1
    sw   t0, 20(s0)
L3:
    lw   t0, 20(s0)
    lw   t1, 16(s0)
    blt  t1, t0, L4
    lw   t0, 24(s0)
    lw   t1, 20(s0)
    add  t0, t0, t1
    sw   t0, 24(s0)
    lw   t0, 20(s0)
    addi t0, t0, 1
    sw   t0, 20(s0)
    j    L3
L4:
    lw   t0, 24(s0)
    lw   t1, 12(s0)
    lw   t1, 12(t1)
    lw   t1, 24(t1)
    add  t0, t0, t1
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 12(s0)
    lw   t1, 24(s0)
    lw   t3, 12(s0)
    lw   t3, 12(t3)
    lw   t3, 24(t3)
    add  t1, t1, t3
    sw   t1, 0(t0)
    lw   ra, 8(s0)
    addi sp, s0, 28
    lw   s0, 4(s0)
    ret

# PROCEDURE PSUM2
PSUM2_5:
    addi sp, sp, -28
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    sw   a1, 20(s0)
    lw   t0, 16(s0)
    mv   a0, t0
    lw   t2, 12(s0)
    jal  ra, PSUM1_2
    lw   t0, 20(s0)
    li   t1, 0
    sw   t1, 0(t0)
    li   t0, 1
    sw   t0, 24(s0)
L6:
    lw   t0, 24(s0)
    lw   t1, 16(s0)
    blt  t1, t0, L7
    lw   t0, 20(s0)
    lw   t1, 20(s0)
    lw   t1, 0(t1)
    lw   t3, 24(s0)
    add  t1, t1, t3
    sw   t1, 0(t0)
    lw   t0, 24(s0)
    addi t0, t0, 1
    sw   t0, 24(s0)
    j    L6
L7:
    lw   t0, 20(s0)
    lw   t1, 20(s0)
    lw   t1, 0(t1)
    lw   t3, 12(s0)
    lw   t3, 12(t3)
    lw   t3, 24(t3)
    add  t1, t1, t3
    sw   t1, 0(t0)
    lw   ra, 8(s0)
    addi sp, s0, 28
    lw   s0, 4(s0)
    ret

# FUNCTION FSUM
FSUM_1:
    addi sp, sp, -24
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    sw   a0, 16(s0)
    lw   t0, 16(s0)
    addi t1, s0, 20
    mv   a1, t1
    mv   a0, t0
    mv   t2, s0
    jal  ra, PSUM2_5
    lw   a0, 0(s0)
    lw   ra, 8(s0)
    addi sp, s0, 24
    lw   s0, 4(s0)
    ret

# PROGRAM EXAMPLE2
main:
    addi sp, sp, -28
    mv   s0, sp
    li   a7, 5
    ecall
    mv   t0, a0
    sw   t0, 24(s0)
    li   a7, 5
    ecall
    mv   t0, a0
    sw   t0, 16(s0)
    lw   t0, 16(s0)
    mv   a0, t0
    mv   t2, s0
    jal  ra, FSUM_1
    mv   t0, a0
    mv   a0, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   a7, 10
    ecall
