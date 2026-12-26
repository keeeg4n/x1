// Four independent pairs. Fresh x,y,results and rendezvous per trial.
.global _start
_start:
    srli t0,a0,1
    slli t0,t0,16
    li s0,0x80020000
    add s0,s0,t0
    andi t0,a0,1
    slli t0,t0,6
    add s1,s0,t0
    xori t0,t0,64
    add s2,s0,t0
    li s3,256
    li s4,1
loop:
    sd s4,0(s1)
    fence rw,rw
    ld t0,0(s2)
    sd t0,8(s1)
    addi t1,s0,128
    amoadd.d.aqrl zero,s4,(t1)
    li t2,2
1:  ld t3,0(t1)
    bne t2,t3,1b
    fence r,r
    ld t4,8(s2)
    or t4,t4,t0
    bne t4,s4,fail
    addi s0,s0,256
    addi s1,s1,256
    addi s2,s2,256
    addi s3,s3,-1
    bnez s3,loop
    li s0,0x80010000
    amoadd.d zero,s4,(s0)
fail:
    j fail
