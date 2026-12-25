#include "riscv_test.h"
RVTEST_CODE_BEGIN
    la t0,mhandler
    csrw mtvec,t0
    li t0,-1
    csrw pmpaddr0,t0
    li t0,31
    csrw pmpcfg0,t0
    li t0,0x104
    csrw medeleg,t0
    la t0,supervisor
    csrw mepc,t0
    li t0,0x800
    csrw mstatus,t0
    mret
supervisor:
    la t0,shandler
    csrw stvec,t0
    sfence.vma
    la t0,user
    csrw sepc,t0
    sret
user:
    csrr t1,mstatus
    ecall
    j fail
shandler:
    csrr t0,scause
    li t1,2
    bne t0,t1,1f
    csrr t0,sepc
    addi t0,t0,4
    csrw sepc,t0
    li s0,1
    sret
1:  li t1,8
    bne t0,t1,fail
    beqz s0,fail
    ecall
    j fail
mhandler:
    csrr t0,mcause
    li t1,9
    bne t0,t1,fail
    RVTEST_PASS
fail:
    li gp,3
    RVTEST_FAIL
RVTEST_DATA_END
