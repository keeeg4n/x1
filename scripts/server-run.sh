#!/bin/bash
set -euo pipefail
source scripts/env
dir=build/server
python3 scripts/server-dts.py "$1" "$3" | dtc -I dts -O dtb -o "$dir/$1-$3.dtb"
export X1_INPUT="${X1_INPUT:-uname -m; cat /sys/devices/system/cpu/online; grep -c ^processor /proc/cpuinfo; echo X1_OK}"$'\r'
export X1_STOP="${X1_STOP:-$'\nX1_OK'}"
"$dir/v$1-$2/Vserver" "$3" "$4" "$5" .tools/usr/lib/riscv64-linux-gnu/opensbi/generic/fw_jump.bin \
    .tools/server/linux-source-6.12/arch/riscv/boot/Image "$dir/$1-$3.dtb"
