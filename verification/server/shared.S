#ifndef X1_TRIPS
#define X1_TRIPS 64
#endif
.section .text
.global _start
_start:
    li s0,0x80010000
    li s1,0x2000000
    li t0,8
    csrw mie,t0
    beqz a0,leader
    slli t1,a0,2
    add s1,s1,t1
    wfi
    lw t0,0(s1)
    beqz t0,fail
    sw zero,0(s1)
    j work
leader:
    li t0,HARTS
    li t1,1
1:  bge t1,t0,work
    addi s1,s1,4
    li t2,1
    sw t2,0(s1)
    addi t1,t1,1
    j 1b
work:
    addi s2,s0,64
    addi s3,s0,128
    li t0,X1_TRIPS
    li t3,1
    li t5,4096
    add t5,s0,t5
2:  amoadd.d zero,t3,(s2)
3:  lr.d t1,(s3)
    addi t1,t1,1
    sc.d t2,t1,(s3)
    bnez t2,3b
    ld t4,0(t5)
    li t6,4096
    add t6,t5,t6
    ld t4,0(t6)
    addi t0,t0,-1
    bnez t0,2b
    addi s4,s0,192
    amoadd.d zero,t3,(s4)
    li t2,HARTS
4:  ld t1,0(s4)
    bne t1,t2,4b
    li t2,HARTS*X1_TRIPS
    ld t1,0(s2)
    bne t1,t2,fail
    ld t1,0(s3)
    bne t1,t2,fail
    amoadd.d zero,t3,(s0)
fail:
    j fail
