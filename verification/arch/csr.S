#include "riscv_test.h"
RVTEST_CODE_BEGIN
    la t0,fail
    csrw mtvec,t0
    li t1,-1
    csrw menvcfg,t1
    csrr t0,menvcfg
    bnez t0,fail
    csrw senvcfg,t1
    csrr t0,senvcfg
    bnez t0,fail
    csrw mhpmcounter3,t1
    csrr t0,mhpmcounter3
    bnez t0,fail
    csrw mhpmevent31,t1
    csrr t0,mhpmevent31
    bnez t0,fail
    csrw mcycle,t1
    csrr t0,mcycle
    bne t0,t1,fail
    csrwi minstret,0
    nop
    csrr t0,minstret
    li t1,1
    bne t0,t1,fail
    csrw mscratch,zero
    csrrwi t0,mscratch,7
    bnez t0,fail
    csrrci t0,mscratch,2
    li t1,7
    bne t0,t1,fail
    csrrsi t0,mscratch,8
    li t1,5
    bne t0,t1,fail
    csrr t0,mscratch
    li t1,13
    bne t0,t1,fail
    RVTEST_PASS
fail:
    li gp,1
    RVTEST_FAIL
RVTEST_DATA_END
