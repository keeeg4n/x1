"""Generate a checked, cache-resident arithmetic loop for activity sampling."""
mask=(1<<64)-1
a,b,c,d=0x23456789,0x789abcdf,0x34567891,0x456789ab
print(f'''.global _start
_start:
    li a0,{a}
    li a1,{b}
    li a2,{c}
    li a3,{d}
    li t0,32
1:
    .rept 64
    mul a0,a0,a1
    xor a2,a2,a0
    add a3,a2,a3
    ori a1,a3,1
    .endr
    addi t0,t0,-1
    bnez t0,1b''')
for _ in range(32*64):
    a=a*b & mask
    c^=a
    d=(c+d) & mask
    b=d|1
for i,val in enumerate((a,b,c,d)):
    print(f'    li t1,0x{val:016x}\n    bne a{i},t1,2f')
print('''    li t0,0x80010000
    li t1,1
    sd t1,0(t0)
2:  j 2b''')
