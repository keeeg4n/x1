"""RV64M cross-product with upper-word garbage, overflow and zero divisors."""
from pathlib import Path

values = [0, 1, 2, -1, -2, -(1<<63), (1<<63)-1, -(1<<31), (1<<31)-1,
          0x80000000, 0xffffffff, 0xaaaaaaaa00000000, 0x5555555580000001,
          0xaaaaaaaaaaaaaaaa, 0x5555555555555555]
ops = 'mul mulh mulhsu mulhu div divu rem remu mulw divw divuw remw remuw'.split()
lines = ['#include "riscv_test.h"', 'RVTEST_RV64U', 'RVTEST_CODE_BEGIN']
for group in range(3):
    test = lines.copy()
    for x in values[group::3]:
        for y in values:
            test += [f'li a0,{x}', f'li a1,{y}']
            test.extend(f'{op} a2,a0,a1' for op in ops)
            test += ['mul a2,a2,a0', 'div a2,a2,a1', 'remu zero,a2,a1']
    test += ['RVTEST_PASS', 'RVTEST_CODE_END', '.data', 'RVTEST_DATA_BEGIN', 'RVTEST_DATA_END']
    Path(f'build/arch/m-corners-{group}.S').write_text('\n'.join(test)+'\n')
