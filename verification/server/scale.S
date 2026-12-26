// Contiguous partitions of [1,8192]. Verify each partial sum independently.
.global _start
_start:
    li t0,8192/HARTS
    mul t1,t0,a0
    add t2,t1,t0
    li t3,0
    li t4,0x80020000
    slli t5,t1,3
    add t4,t4,t5
1:  ld t5,0(t4)
    addi t4,t4,8
    addi t1,t1,1
    add t5,t5,t1
    add t3,t3,t5
    bne t1,t2,1b
    slli t2,t2,1
    sub t2,t2,t0
    addi t2,t2,1
    mul t2,t2,t0
    srli t2,t2,1
    bne t3,t2,2f
    li s0,0x80010000
    li t0,1
    amoadd.d zero,t0,(s0)
2:  wfi
    j 2b
