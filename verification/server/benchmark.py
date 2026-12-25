"""Require identical work and exercise each cache level without a speed threshold."""
from pathlib import Path
import re
import sys

runs = Path(sys.argv[1]).read_text().split('test=shared ')[1:]
if len(runs) != 5:
    sys.exit('expected two single-hart runs followed by 2, 4 and 8 harts')
previous = None
for run, harts, enabled in zip(runs, [1, 1, 2, 4, 8], [0, 1, 1, 1, 1]):
    if not run.startswith(f'harts={harts} cache={enabled} '):
        sys.exit('unexpected benchmark configuration')
    values = re.findall(r'hart=(\d+) retired=(\d+) stalls=(\d+) I=(\d+)/(\d+) D=(\d+)/(\d+) L2=(\d+)/(\d+)', run)
    if len(values) != harts:
        sys.exit('missing hart result')
    for i, row in enumerate(values):
        hart, retired, stalls, ih, im, dh, dm, lh, lm = map(int, row)
        if i != hart or not (retired and stalls and im and dm and lm):
            sys.exit(f'missing activity for hart {i}')
        if bool(ih) != enabled or bool(lh) != enabled or (dh and not enabled):
            sys.exit('unexpected private-cache activity')
        if harts == 1:
            if previous is not None and previous != retired:
                sys.exit('retirement count differs between cache settings')
            previous = retired
    if bool(int(re.search(r'l3=(\d+)/', run)[1])) != enabled:
        sys.exit('unexpected L3 activity')
print('PASS matched single-hart work and cache activity')
