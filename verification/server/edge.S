// Last eight doublewords of RAM and a low address with matching index.
.global _start
_start:
    li t0,0x80000000 + (MIB << 20) - 64
    slli t1,a0,3
    add t0,t0,t1
    li t2,0x8003ffc0
    add t2,t2,t1
    not t3,t0
    sd t0,0(t0)
    sd t3,0(t2)
    fence rw,rw
    ld t4,0(t0)
    bne t4,t0,fail
    ld t4,0(t2)
    bne t4,t3,fail
    li t0,0x80010000
    li t1,1
    amoadd.d zero,t1,(t0)
fail:
    j fail
