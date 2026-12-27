.text
    j    main

# PROCEDURE HANOI
HANOI_1:
    addi sp, sp, -28
    sw   s0, 4(sp)
    sw   ra, 8(sp)
    sw   t2, 12(sp)
    mv   s0, sp
    mv   s11, a0
    mv   s10, a1
    mv   s9, a2
    beq  s11, zero, L2
    addi t0, s11, -1
    li   t1, 6
    sub  t1, t1, s10
    sub  a2, t1, s9
    mv   a1, s10
    mv   a0, t0
    addi sp, sp, -12
    sw   s9, 0(sp)
    sw   s10, 4(sp)
    sw   s11, 8(sp)
    lw   t2, 12(s0)
    jal  ra, HANOI_1
    lw   s9, 0(sp)
    lw   s10, 4(sp)
    lw   s11, 8(sp)
    addi sp, sp, 12
    lw   t0, 12(s0)
    lw   t1, 12(s0)
    lw   t1, 16(t1)
    addi t1, t1, 1
    sw   t1, 16(t0)
    li   a0, 10
    li   a7, 11
    ecall
    lw   t0, 12(s0)
    lw   a0, 16(t0)
    li   a7, 1
    ecall
    mv   a0, s11
    li   a7, 1
    ecall
    mv   a0, s10
    li   a7, 1
    ecall
    mv   a0, s9
    li   a7, 1
    ecall
    addi t0, s11, -1
    li   t1, 6
    sub  t1, t1, s10
    sub  t1, t1, s9
    mv   a2, s9
    mv   a1, t1
    mv   a0, t0
    lw   t2, 12(s0)
    jal  ra, HANOI_1
L2:
    lw   ra, 8(s0)
    addi sp, s0, 28
    lw   s0, 4(s0)
    ret

# PROGRAM EXAMPLE3
main:
    addi sp, sp, -36
    mv   s0, sp
    li   s11, 1
L3:
    li   t0, 4
    blt  t0, s11, L4
    li   t0, 1
    sw   t0, 16(s0)
L5:
    lw   t0, 16(s0)
    li   t1, 4
    blt  t1, t0, L6
    li   a0, 32
    li   a7, 11
    ecall
    lw   t0, 16(s0)
    addi t0, t0, 1
    sw   t0, 16(s0)
    j    L5
L6:
    li   a7, 12
    ecall
    mv   s8, a0
    mv   a0, s8
    li   a7, 11
    ecall
    addi s11, s11, 1
    j    L3
L4:
    li   s10, 1
    li   s9, 2
    li   s11, 2
L7:
    li   t0, 4
    blt  t0, s11, L8
    sw   zero, 16(s0)
    mv   a2, s9
    mv   a1, s10
    mv   a0, s11
    addi sp, sp, -12
    sw   s9, 0(sp)
    sw   s10, 4(sp)
    sw   s11, 8(sp)
    mv   t2, s0
    jal  ra, HANOI_1
    lw   s9, 0(sp)
    lw   s10, 4(sp)
    lw   s11, 8(sp)
    addi sp, sp, 12
    li   a0, 10
    li   a7, 11
    ecall
    addi s11, s11, 1
    j    L7
L8:
    li   a7, 10
    ecall
