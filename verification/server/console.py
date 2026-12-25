"""Check the pin-decoded transcript, including kernel and userspace CPU counts."""
from pathlib import Path
import re
import sys

n = int(sys.argv[1])
log = Path(sys.argv[2]).read_text().replace('\r', '')
online = '0' if n == 1 else f'0-{n - 1}'
required = ['OpenSBI v1.6', 'Linux version 6.12.107',
            f'smp: Brought up 1 node, {n} CPU' + ('s' if n > 1 else ''),
            'Run /init as init process', 'x1# uname -m',
            f'riscv64\n{online}\n{n}\nX1_OK\n']
start = 0
for marker in required:
    found = log.find('\n'+marker, start)
    if found < 0:
        sys.exit(f'missing or out of order: {marker!r}')
    start = found + len(marker)
ids = re.findall(r'^hart=(\d+) retired=[1-9]', log, re.M)
if ids != list(map(str, range(n))):
    sys.exit(f'unexpected set of active harts: {ids}')
print(f'PASS Linux and BusyBox on {n} hart(s)')
