"""Compare identical scopes only. Keep cycle changes separate from clock scaling."""
import csv
import re
from pathlib import Path

root = Path('reports')
out = root/'v5'

def physical(file):
    with file.open() as f:
        reader = csv.reader(f)
        assert next(reader)[3:] == ['sky130hd','nangate45','asap7']
        return {tuple(row[:3]):row[3:] for row in reader}

def workloads(file):
    with file.open() as f:
        return {(r['case'],int(r['n'])):r for r in csv.DictReader(f)
                if r['seed']=='fixed' and r['ram']=='64' and r['delay']=='3'}

old = physical(root/'x1-physical-characterization.csv')
new = physical(out/'physical.csv')
before = workloads(root/'qual'/'all.csv')
after = workloads(out/'matrix.csv') | workloads(out/'bench.csv')
clock = ('core','global routing','setup_proxy_MHz')
with (out/'comparison.csv').open('w') as f:
    w = csv.writer(f,lineterminator='\n')
    w.writerow(['block_or_case','scope','metric','technology','v0.4','v0.5','change_percent'])
    def compare(name,scope,metric,tech,a,b):
        a,b = float(a),float(b)
        w.writerow([name,scope,metric,tech,f'{a:.12g}',f'{b:.12g}',f'{100*(b/a-1):.4f}' if a else 'NA'])
    for name,scope,metric in old:
        key = (name,scope,metric)
        if key not in new or name.startswith('rank ') or metric.lower() in ('launch','capture','startpoint','endpoint'):
            continue
        for t,a,b in zip(['sky130hd','nangate45','asap7'],old[key],new[key]):
            if 'NA' not in (a,b):
                compare(*key,t,a,b)
    for key,b in after.items():
        a=before[key]
        name,n=key
        scope=f'{n} hart RTL'
        for m in ('clocks','retired','ipc'):
            compare(name,scope,m,'RTL',a[m],b[m])
        for t,x,y in zip(['sky130hd','nangate45','asap7'],old[clock],new[clock]):
            compare(name,scope,'us_at_isolated_setup_proxy',t,
                    int(a['clocks'])/float(x),int(b['clocks'])/float(y))
    for n in (1,8):
        def boot(path):
            text=path.read_text()
            online='0' if n==1 else '0-7'
            assert f'\nriscv64\n{online}\n{n}\nX1_OK\n' in text, path
            return int(re.search(r'^cycles=(\d+)',text,re.M)[1])
        first=boot(out/f'baseline-{n}.txt')
        last=boot(out/f'console-{n}-1-64-0.txt')
        compare('linux',f'{n} hart 64 MiB delay 0 X1_OK','clocks','RTL',first,last)
