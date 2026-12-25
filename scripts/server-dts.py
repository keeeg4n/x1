from pathlib import Path
import sys
n, mib = map(int, sys.argv[1:])
assert n in (1, 2, 4, 8) and 64 <= mib <= 2048
s = Path('simulation/x1.dts').read_text()
cpu = s[s.index('        cpu@0'):s.index('    };\n    soc')]
nodes = [cpu.replace('cpu@0', f'cpu@{i}').replace('reg = <0>', f'reg = <{i}>')
         .replace('intc:', f'intc{i}:') for i in range(n)]
s = s.replace(cpu, ''.join(nodes)).replace('single hart', f'{n} harts')
s = s.replace('&intc 3 &intc 7', ' '.join(f'&intc{i} 3 &intc{i} 7' for i in range(n)))
size = Path('build/server/root.cpio').stat().st_size
print(s.replace('0x20000000>', hex(mib << 20)+'>').replace('0x83100000', hex(0x83000000+size)))
