// Single-writer tokens circulate among harts. The producer writes the data
// first and the consumer must see it after observing its own token.
.section .text
.global _start
_start:
    li s0,0x80010000
    addi s1,s0,64
    addi s2,s0,128
    addi s3,s0,192
    add s3,s3,a0
    li t3,HARTS
    li t4,32
    mv a1,a0
next:
    ld t0,(s1)
    bne t0,a1,next
    fence r,rw
    ld t1,(s2)
    bne t1,a1,bad
    sb t4,(s3)
    addi t0,t0,1
    sd t0,(s2)
    fence rw,w
    sd t0,(s1)
    add a1,a1,t3
    addi t4,t4,-1
    bnez t4,next
    li t2,HARTS*32
wait_all:
    ld t0,(s1)
    bne t0,t2,wait_all
    fence r,rw
    addi t0,s0,192
    li t2,1
check:
    lbu t1,(t0)
    bne t1,t2,bad
    addi t0,t0,1
    addi t3,t3,-1
    bnez t3,check
    amoadd.d zero,t2,(s0)
bad:
    j bad
