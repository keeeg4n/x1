#!/bin/bash
set -euo pipefail
source scripts/env
unset X1_LATENCY_SEED X1_INTERACTIVE
q=build/qual
mkdir -p "$q"
bash scripts/server-images.sh
bash scripts/server-build.sh 1 1 qual
python3 scripts/server-dts.py 1 64 | dtc -I dts -O dtb -o "$q/linux.dtb"
export X1_INPUT='echo START_Q; wc -c < /bin/busybox; echo MID_Q; i=0; while [ $i -lt 100 ]; do i=$((i+1)); done; echo $i; echo END_Q'$'\r'
export X1_STOP=$'\nEND_Q\r\n'
images=(.tools/usr/lib/riscv64-linux-gnu/opensbi/generic/fw_jump.bin .tools/server/linux-source-6.12/arch/riscv/boot/Image "$q/linux.dtb")
sha256sum "${images[@]}" build/server/{reset.bin,root.cpio,root/bin/busybox} > "$q/linux.sha256"
build/server/v1-1qual/Vserver 64 0 200000000 "${images[@]}" > "$q/user.raw" 2> "$q/user.events"
python3 - <<'PY'
from pathlib import Path
import re
q = Path('build/qual')
lines = (q/'user.raw').read_bytes().decode().replace('\r','').split('\n')
times = list(map(int, re.findall(r'line_end=(\d+)', (q/'user.events').read_text())))
start, mid, end = [lines.index(k+'_Q') for k in ('START','MID','END')]
if int(lines[mid-1]) != Path('build/server/root/bin/busybox').stat().st_size or lines[end-1] != '100':
    raise SystemExit('bad userspace result')
print('wc clocks',times[mid]-times[start], 'ash clocks', times[end]-times[mid])
PY
