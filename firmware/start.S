.section .init,"ax"
.globl _start
_start:
    la sp, _stack
    la t0, _bss
    la t1, _end
1:  bgeu t0,t1,2f
    sd zero,0(t0)
    addi t0,t0,8
    j 1b
2:  call main
    ebreak
