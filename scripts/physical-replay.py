"""Lower Liberty logic from Yosys JSON for two-state, zero-delay trace replay."""
from pathlib import Path
import sys
import json

q = Path('build/physical')
tech = sys.argv[1]
modules = json.loads((q/f'{tech}.json').read_bytes())['modules']
core = modules.pop('core')
ports = core['ports']
names = [name for name, p in ports.items() if p['direction']=='input']
checks = ['retired', 'pc', 'sleeping', 'request', 'we']
for test in ('idle','stream','load'):
    scope, ids, data = [], {}, {}
    with (q/f'{test}.vcd').open() as trace, (q/f'{tech}.{test}.bits').open('w') as out:
        samples = 0
        for line in trace:
            a = line.split()
            if not a: continue
            if a[0]=='$scope': scope.append(a[2])
            elif a[0]=='$upscope': scope.pop()
            elif a[0]=='$var' and scope[-1:] == ['cpu']:
                ids[a[4]] = a[3]
            elif line.startswith('b'): data[a[1]] = a[0][1:]
            elif line[0] in '01': data[a[0][1:]] = line[0]
            elif line[0]=='#' and int(line[1:])%1000000==500000:
                print(''.join(data[ids[n]][::-1] for n in names+checks),file=out)
                samples += 1
                if samples==2112: break
        assert samples==2112

def bit(v):
    if isinstance(v,int): return v
    if v=='1': return 1
    assert v in ('0','x')
    return 0

pins = {}
gates = {}
ffs = []
highest = max(b for w in core['netnames'].values() for b in w['bits'] if isinstance(b,int))
for inst,cell in core['cells'].items():
    lib = modules[cell['type']]
    wire = {}
    for pin, conn in cell['connections'].items():
        if conn: wire[lib['ports'][pin]['bits'][0]]=bit(conn[0])
    pins[inst]=[(pin,bit(v[0])) for pin,v in cell['connections'].items() if v]
    for c in lib['cells'].values():
        for v in c['connections'].values():
            if v[0] not in wire:
                highest+=1
                wire[v[0]]=highest
    for c in lib['cells'].values():
        t=c['type']
        w={k:wire[v[0]] for k,v in c['connections'].items()}
        if t=='$_DFF_P_':
            ffs.append((w['Q'],w['D']))
        else:
            op={'$_AND_':0,'$_OR_':1,'$_XOR_':2,'$_NOT_':3}[t]
            gates[w['Y']]=(op,w['A'],w.get('B',0))

ordered=[]
sys.setrecursionlimit(20000)
def visit(y):
    if y in gates:
        op,a,b=gates.pop(y)
        visit(a)
        visit(b)
        ordered.append((op,y,a,b))

for y in list(gates): visit(y)
def bits(keys):
    return [bit(i) for k in keys for i in ports[k]['bits']]
with (q/f'{tech}.graph').open('w') as out:
    print(highest+1, len(ordered),len(ffs),len(bits(names)),len(bits(checks)),*bits(['clk']),file=out)
    print(*bits(names+checks),file=out)
    for row in ordered+ffs: print(*row,file=out)
    for inst,con in pins.items():
        print(inst,len(con),' '.join(f'{k} {i}' for k,i in con),file=out)
