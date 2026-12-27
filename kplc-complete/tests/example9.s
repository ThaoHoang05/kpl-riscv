.text
    j    main

# PROCEDURE PSUM1
PSUM1_2:
    addi sp, sp, -28
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    mv   s11, a0
    mv   s9, zero
    li   s10, 1
L3:
    blt  s11, s10, L4
    add  s9, s9, s10
    addi s10, s10, 1
    j    L3
L4:
    lw   t0, 12(s0)
    lw   t0, 12(t0)
    lw   t0, 24(t0)
    add  a0, s9, t0
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 12(s0)
    lw   t1, 12(s0)
    lw   t1, 12(t1)
    lw   t1, 24(t1)
    add  t1, s9, t1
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
    mv   s11, a0
    mv   s10, a1
    mv   a0, s11
    addi sp, sp, -8
    sw   s10, 0(sp)
    sw   s11, 4(sp)
    lw   t2, 12(s0)
    jal  ra, PSUM1_2
    lw   s10, 0(sp)
    lw   s11, 4(sp)
    addi sp, sp, 8
    sw   zero, 0(s10)
    li   s9, 1
L6:
    blt  s11, s9, L7
    lw   t0, 0(s10)
    add  t0, t0, s9
    sw   t0, 0(s10)
    addi s9, s9, 1
    j    L6
L7:
    lw   t0, 0(s10)
    lw   t1, 12(s0)
    lw   t1, 12(t1)
    lw   t1, 24(t1)
    add  t0, t0, t1
    sw   t0, 0(s10)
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
    mv   s11, a0
    addi a1, s0, 20
    mv   a0, s11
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
    sw   a0, 24(s0)
    li   a7, 5
    ecall
    mv   s11, a0
    mv   a0, s11
    mv   t2, s0
    jal  ra, FSUM_1
    li   a7, 1
    ecall
    li   a0, 10
    li   a7, 11
    ecall
    li   a7, 10
    ecall
