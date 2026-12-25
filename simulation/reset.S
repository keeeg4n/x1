.section .text
.global _start
_start:
    li a0,0
    li a1,0x82200000
    li t0,0x80000000
    jr t0
