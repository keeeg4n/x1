#include "riscv_test.h"
RVTEST_CODE_BEGIN
    la t0,handler
    csrw mtvec,t0
    la a0,datum
    srli t0,a0,2
    csrw pmpaddr0,t0
    li t1,0x99
    csrw pmpcfg0,t1
    csrw pmpcfg0,zero
    csrw pmpaddr0,zero
    csrr t2,pmpaddr0
    bne t0,t2,fail
    csrr t2,pmpcfg0
    bne t1,t2,fail
    li s0,0
    sd zero,0(a0)
    ld t2,0(a0)
    li t0,51
    bne t2,t0,fail
    li t0,1
    bne t0,s0,fail
    sd t0,8(a0)
    RVTEST_PASS
fail:
    li gp,4
    RVTEST_FAIL
handler:
    csrr t0,mcause
    li t1,7
    bne t0,t1,fail
    csrr t0,mtval
    bne a0,t0,fail
    csrr t0,mepc
    addi t0,t0,4
    csrw mepc,t0
    addi s0,s0,1
    mret
.data
.balign 16
datum: .dword 51,0
RVTEST_DATA_END
