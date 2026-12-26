"""Combine pinned RVT TT cell groups for ABC's single library input."""
import gzip
from pathlib import Path
import re
import sys

templates = {}
cells = []
for group in ('AO', 'OA', 'INVBUF', 'SIMPLE', 'SEQ'):
    path, = Path(sys.argv[1]).glob(f'asap7sc7p5t_{group}_RVT_TT_nldm_2*.lib*')
    with (gzip.open if path.suffix == '.gz' else open)(path, 'rt') as f:
        header, body = f.read().split('  cell (', 1)
    for name, template in re.findall(
            r'^  (\w+_template \(.*?\)) (\{.*?^  \})', header, re.M | re.S):
        if templates.setdefault(name, template) != template:
            raise ValueError(name)
    cells.append('  cell (' + body.rsplit('}', 1)[0])
for name, template in templates.items():
    if name not in header:
        header += f'  {name} {template}\n'
print(header, *cells, '}', sep='\n')
