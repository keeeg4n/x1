"""Calculate pre-layout scenarios from the recorded OpenSTA and Yosys outputs."""
from pathlib import Path
import csv
import re
import sys

folder = Path(sys.argv[1])
area = folder/'area.txt'
with (folder/'all.csv').open() as f:
    ipc = {(row['case'], int(row['n'])): int(row['retired']) / int(row['clocks'])
           for row in csv.DictReader(f) if row['delay'] == '3' and row['ram'] == '64'}

writer = csv.writer(sys.stdout, lineterminator='\n')
writer.writerow(['block', 'library', 'area_um2', 'required_ns', 'est_MHz',
                 'power_clock_MHz', 'power_mW', 'stream_nJ_per_WB',
                 'eight_stream_nJ_per_WB', 'eight_shared_nJ_per_WB'])
for block in ('core', 'devices'):
    for library in ('sky130hd', 'nangate45', 'asap7'):
        stem = f'{block}-{library}'
        suffix = '-fast' if block == 'core' else ''
        if area.exists():
            summary, = [part for part in area.read_text().strip().split('\n\n')
                        if part.startswith(stem)]
        else:
            summary = (folder/f'{stem}{suffix}.log').read_text()
        square_um = float(re.search(r'Chip area .*?: ([\d.]+)', summary)[1])
        text = (folder/f'{stem}{suffix}.sta').read_text()
        ns = 0.001 if library == 'asap7' else 1.0
        period = float(re.search(r'([\d.]+)\s+clock cpu \(rise edge\)', text.split('data arrival time')[1])[1])*ns
        slack = float(re.search(r'([-\d.]+)\s+slack \(', text)[1])*ns
        mw = float(re.search(r'^Total\s+\S+\s+\S+\s+\S+\s+(\S+)', text, re.M)[1])*1000
        mhz = 1000/period
        energy = [round(n*mw/(mhz*ipc[name, n]), 5)
                  for name, n in [('scale', 1), ('scale', 8), ('contended', 8)]]
        writer.writerow([block, library, square_um, round(period-slack, 5),
                         round(1000/(period-slack), 5), mhz, round(mw, 6),
                         *(energy if block == 'core' else ['', '', ''])])
