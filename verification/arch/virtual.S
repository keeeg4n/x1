#include "riscv_test.h"
RVTEST_CODE_BEGIN
    li t0,-1
    csrw pmpaddr0,t0
    li t0,31
    csrw pmpcfg0,t0
    la t0,bad
    csrw mtvec,t0
    li t0,0xa000
    csrw medeleg,t0
    la t0,supervisor
    csrw mepc,t0
    li t0,0x800
    csrw mstatus,t0
    mret
supervisor:
    la t0,handler
    csrw stvec,t0
    li t0,0x8000000000080001
    csrw satp,t0
    sfence.vma
    li a0,123
    sd a0,0(zero)
    ld a1,0(zero)
    bne a0,a1,bad
    la t0,leaf
    li t1,0x20001043
    sd t1,0(t0)
    sfence.vma
    li a2,15
    sd zero,0(zero)
    li a2,13
    li a3,4096
    ld a4,0(a3)
    li t0,2
    bne s0,t0,bad
    ld a1,0(zero)
    bne a0,a1,bad
    RVTEST_PASS
handler:
    csrr t0,scause
    bne a2,t0,bad
    csrr t0,sepc
    addi t0,t0,4
    csrw sepc,t0
    addi s0,s0,1
    sret
bad:
    li gp,2
    RVTEST_FAIL
.data
.balign 4096
    .dword 0x20000801,0,0x200000cf
.balign 4096
    .dword 0x20000c01
.balign 4096
leaf:
    .dword 0x200010c7
.balign 4096
    .dword 0
RVTEST_DATA_END
