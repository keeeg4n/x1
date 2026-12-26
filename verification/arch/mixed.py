"""Short register dependency chains with overlapping naturally aligned data."""
from pathlib import Path
import random

ops = """add sub xor or and sll srl sra slt sltu addw subw sllw srlw sraw
         mul mulh mulhu mulhsu div divu rem remu mulw divw divuw remw remuw""".split()
for seed in (17, 983, 2026):
    rng = random.Random(seed)
    lines = ['#include "riscv_test.h"', 'RVTEST_RV64U', 'RVTEST_CODE_BEGIN',
             'la s0,scratch']
    regs = [f'x{i}' for i in range(9, 16)]
    for reg in regs:
        lines.append(f'li {reg}, {rng.getrandbits(64)}')
    for _ in range(4096):
        d, x, y = rng.choices(regs, k=3)
        kind = rng.randrange(10)
        if kind < 6:
            lines.append(f'{rng.choice(ops)} {d},{x},{y}')
        elif kind < 9:
            width = rng.randrange(4)
            op = rng.choice(('l','s')) + 'bhwd'[width]
            lines.append(f'{op} {d},{rng.randrange(0,64,1<<width)}(s0)')
        else:
            lines.append(f'amoadd.d.aqrl {d},{x},(s0)')
    lines.extend(['RVTEST_PASS', 'RVTEST_CODE_END', '.data', 'RVTEST_DATA_BEGIN',
                  '.balign 64', 'scratch: .zero 64', 'RVTEST_DATA_END'])
    Path(f'build/arch/mixed-{seed}.S').write_text('\n'.join(lines)+'\n')
