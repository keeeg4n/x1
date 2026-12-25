#include "riscv_test.h"
RVTEST_CODE_BEGIN
    la t0,handler
    csrw mtvec,t0
    la a0,instruction
    addi a1,a0,2
    srli t0,a1,2
    csrw pmpaddr0,t0
    li t0,0x91
    csrw pmpcfg0,t0
    jr a0
handler:
    csrr t0,mcause
    li t1,1
    bne t0,t1,fail
    csrr t0,mepc
    bne t0,a0,fail
    csrr t0,mtval
    bne t0,a1,fail
    RVTEST_PASS
fail:
    li gp,4
    RVTEST_FAIL
RVTEST_DATA_END
.text
    .org 4094
instruction:
    j fail
