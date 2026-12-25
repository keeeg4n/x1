.section .init,"ax"
.globl _start
_start:
    li a0,0x10000
    li t0,-1
    sd t0,0(a0)
    sb zero,1(a0)
    sh zero,2(a0)
    sw zero,4(a0)
    ld t1,0(a0)
    li t2,255
    bne t1,t2,fail
    lb t1,0(a0)
    bne t1,t0,fail
    lbu t1,0(a0)
    bne t1,t2,fail
    sh t0,6(a0)
    lh t1,6(a0)
    bne t1,t0,fail
    lhu t1,6(a0)
    li t2,65535
    bne t1,t2,fail
    sw t0,4(a0)
    lw t1,4(a0)
    bne t1,t0,fail
    lwu t1,4(a0)
    srli t2,t0,32
    bne t1,t2,fail
    addi zero,t2,1
    bge t0,zero,fail
    bltu t0,zero,fail
    blt t0,zero,skip
    sd zero,1(a0)
skip:
    jal ra,subtest
    fence
    li a0,0x10000000
    li a1,1
    sd a1,16(a0)
    ebreak
subtest:
    ori t1,ra,1
    jalr zero,0(t1)
fail:
    .word 0
