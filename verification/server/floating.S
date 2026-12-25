.section .text
.global _start
_start:
    la t0,illegal
    csrw mtvec,t0
    li s1,0
    # Disabled FP and disabled FP CSR accesses must both trap.
    fmv.d.x f0,zero
    frflags t3
    li t0,2
    bne s1,t0,fail
    li t0,0x2000
    csrs mstatus,t0
    li s0,0x80010000
    li t0,9
    fcvt.d.w f0,t0
    fsqrt.d f1,f0
    fdiv.d f2,f0,f1
    fmadd.d f3,f2,f1,f0
    fsd f3,64(s0)
    fld f4,64(s0)
    fcvt.s.d f5,f4
    fcvt.w.s t1,f5
    li t2,18
    bne t1,t2,fail
    frflags t3
    bnez t3,fail
    fmv.w.x f6,zero
    fdiv.s f7,f5,f6
    frflags t3
    li t4,8
    bne t3,t4,fail
    csrr t0,mstatus
    bgez t0,fail
    # Dynamic rounding mode 5 is reserved.
    fsrmi 5
    fadd.s f7,f5,f5,dyn
    li t0,3
    bne t0,s1,fail
    fsrmi 0
    fclass.s t0,f7
    li t1,128
    bne t0,t1,fail
    li t0,1
    sd t0,0(s0)
fail:
    j fail

.balign 4
illegal:
    csrr t5,mcause
    li t6,2
    bne t5,t6,fail
    addi s1,s1,1
    csrr t5,mepc
    addi t5,t5,4
    csrw mepc,t5
    mret
