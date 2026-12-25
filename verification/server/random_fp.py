"""Generate deterministic bare-metal dataflow and rounding tests for Spike."""
import random

rng = random.Random(0x5846)
print("""
#include "riscv_test.h"
RVTEST_RV64UF
RVTEST_CODE_BEGIN
""")
for fmt, bits, move in [('s', 32, 'w'), ('d', 64, 'd')]:
    sign = 1 << (bits - 1)
    inf = 0x7f800000 if bits == 32 else 0x7ff0000000000000
    values = [0, sign, 1, sign + 1, inf, inf + sign, inf + 1, inf - 1,
              sign + inf - 1, inf - (inf >> (8 if bits == 32 else 11))]
    for i in range(32):
        print(f'li t0,{values[i] if i < len(values) else rng.getrandbits(bits)}')
        print(f'fmv.{move}.x f{i},t0')
    for i in range(150):
        a,b,c,d = rng.sample(range(32),4)
        op = rng.choice(['fadd','fsub','fmul','fdiv','fsqrt','fmadd','fmsub','fnmadd',
                         'fnmsub','fmin','fmax','fsgnj','fsgnjn','fsgnjx','fcvt'])
        print(f'fsrmi {i%5}')
        args = f'f{d},f{a},f{b}'
        if op == 'fsqrt':
            args = f'f{d},f{a}'
        elif op == 'fcvt':
            target = rng.choice(['w','wu','l','lu'])
            print(f'fcvt.{target}.{fmt} t1,f{a}')
            print(f'fcvt.{fmt}.{target} f{d},t1')
            continue
        elif op in ('fmadd','fmsub','fnmadd','fnmsub'):
            args += f',f{c}'
        print(f'{op}.{fmt} {args}')
        print('frflags t1')
        print('fsflagsi 0')
print("""
RVTEST_PASS
RVTEST_CODE_END
RVTEST_DATA_BEGIN
RVTEST_DATA_END
""")
