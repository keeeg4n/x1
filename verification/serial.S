.section .init,"ax"
.globl _start
_start:
    li a0,0x10000000
    li a1,0xa5
    sb a1,0(a0)
1:  lbu t0,1(a0)
    andi t0,t0,4
    beqz t0,1b
    lbu t0,0(a0)
    bne t0,a1,fail
    lbu t0,1(a0)
    andi t0,t0,4
    bnez t0,fail
    li a1,1
    sd a1,16(a0)
    ebreak
fail:
    .word 0
