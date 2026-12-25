#include "riscv_test.h"
RVTEST_CODE_BEGIN
    la t0,handler
    ori t0,t0,1
    csrw mtvec,t0
    li s0,0
    li a0,11
    li a1,0
    ecall
    li a0,3
    la a1,1f
1:  ebreak
    li a0,2
    li a1,0
    .word 0
    li a0,4
    li a1,3
    ld zero,3(zero)
    li a0,7
    li a1,0
    sd a0,0(zero)
    li a0,5
    ld zero,0(zero)
    li t0,6
    bne s0,t0,fail
    csrr t0,misa
    andi t0,t0,256
    beqz t0,fail
    li t0,5
    csrw mcountinhibit,t0
    csrw minstret,t0
    csrr t1,minstret
    bne t0,t1,fail
    csrw mcountinhibit,zero
    RVTEST_PASS
fail:
    li gp,9
    RVTEST_FAIL
.balign 4
handler:
    csrr t0,mcause
    bne t0,a0,fail
    csrr t0,mtval
    bne t0,a1,fail
    csrr t0,mepc
    addi t0,t0,4
    csrw mepc,t0
    addi s0,s0,1
    mret
RVTEST_DATA_END
