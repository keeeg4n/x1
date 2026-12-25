#include "riscv_test.h"
RVTEST_CODE_BEGIN
    la t0,vectors
    ori t0,t0,1
    csrw mtvec,t0
    li t0,0x888
    csrw mie,t0
    li s0,0
    csrsi mstatus,8
resume:
    li t0,3
    bne s0,t0,fail
    csrr t0,mie
    bnez t0,fail
    RVTEST_PASS
.balign 64
vectors:
    j fail
    j fail
    j fail
    j software
    j fail
    j fail
    j fail
    j timer
    j fail
    j fail
    j fail
    j external
external:
    bnez s0,fail
    li a0,11
    j check
software:
    li t0,1
    bne t0,s0,fail
    li a0,3
    j check
timer:
    li t0,2
    bne t0,s0,fail
    li a0,7
check:
    csrr t0,mcause
    li t1,1
    slli t2,t1,63
    or t2,t2,a0
    bne t0,t2,fail
    sll t1,t1,a0
    csrc mie,t1
    csrr t0,mepc
    la t1,resume
    bne t0,t1,fail
    addi s0,s0,1
    mret
fail:
    li gp,8
    RVTEST_FAIL
RVTEST_DATA_END
