"""Extract ratios from raw server counters, preserving undefined rates."""
import csv
from pathlib import Path
import re
import sys


def parse(block):
    params, counters = block.split('\n', 1)
    row = dict(item.split('=') for item in params.split())
    n = int(row['n'])

    def values(key, count=1):
        matches = re.findall(rf'\b{key}=(\d+)', counters)
        if len(matches) != count:
            raise ValueError((params, key))
        return sum(map(int, matches))

    clocks = values('cycles')
    retired = values('retired', n)
    if list(map(int, re.findall(r'hart=(\d+)', counters))) != list(range(n)):
        raise ValueError(params)
    row.update(clocks=clocks, retired=retired, ipc=retired/clocks,
               stall_pct=100*values('stalls', n)/(n*clocks),
               wait_pct=100*values('waiting')/(n*clocks),
               hazard_pct=100*values('hazards')/(n*clocks))
    for level in ('I', 'D', 'L2', 'l3'):
        pairs = re.findall(rf'\b{level}=(\d+)/(\d+)', counters)
        if len(pairs) != (1 if level == 'l3' else n):
            raise ValueError((params, level))
        hits, misses = (sum(map(int, column)) for column in zip(*pairs))
        row[level+'_pct'] = 100*hits/(hits+misses) if hits+misses else 'NA'
    row.update(bytes_per_clock=(values('read_bytes')+values('write_bytes'))/clocks,
               busy_pct=100*values('busy')/clocks,
               contention_pct=100*values('contended')/clocks)
    return {k: round(v, 4) if isinstance(v, float) else v for k, v in row.items()}


rows = [parse('case='+part) for path in sys.argv[1:]
        for part in Path(path).read_text().split('case=')[1:]]
writer = csv.DictWriter(sys.stdout, fieldnames=rows[0].keys(), lineterminator="\n")
writer.writeheader()
writer.writerows(rows)
