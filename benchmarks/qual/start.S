.section .entry,"ax"
.global _start
_start:
    li sp,0x80100000
    call main
    bnez a0,1f
    li t0,0x80010000
    li t1,1
    sd t1,0(t0)
1:  j 1b
