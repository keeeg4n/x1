.section .init,"ax"
.globl _start
_start:
    li a0,0x10000000
    la a1,handler
    csrw mtvec,a1
    csrr t1,mtvec
    bne t1,a1,fail
    li t0,128
    csrw mie,t0
    ld t0,8(a0)
    addi t0,t0,50
    sd t0,24(a0)
    csrsi mstatus,8
    li a2,0
loop:
    addi a2,a2,1
    bnez s1,done
    j loop
done:
    li t0,1
    bne s1,t0,fail
    beqz a2,fail
    csrr t0,mstatus
    andi t0,t0,8
    beqz t0,fail
    sd s1,16(a0)
    ebreak
handler:
    csrr s2,mcause
    li s3,0x8000000000000007
    bne s2,s3,fail
    csrr s2,mepc
    la s3,loop
    bltu s2,s3,fail
    la s3,done
    bgeu s2,s3,fail
    li s2,-1
    sd s2,24(a0)
    addi s1,s1,1
    mret
fail:
    .word 0
