#!/bin/bash
# Baseline replay uses the *same* boot binaries as check-server. No image builds.
set -euo pipefail
source scripts/env
n=${1:?hart count}
case $n in 1|8) ;; *) exit 2;; esac
dir=build/v5/baseline-$n
mkdir -p "$dir" reports/v5
git archive 2d07219d9c29c1471b2e03c0158e2f8db09aeb32 rtl simulation | tar -xf - -C "$dir"
sha256sum -c --quiet reports/v5/linux.sha256
verilator --cc --exe --build -j 3 --top-module server -GN="$n" -GCACHE=1 \
    --Mdir "$dir/obj" -CFLAGS "-DX1_COUNT=$n -I$PWD/$dir/simulation" \
    "$dir"/rtl/{core,peripherals,server}/*.sv "$PWD/$dir/simulation/server.cpp"
unset X1_LATENCY_SEED X1_INTERACTIVE
export X1_INPUT=$'uname -m; cat /sys/devices/system/cpu/online; grep -c ^processor /proc/cpuinfo; echo X1_OK\r'
export X1_STOP=$'\nX1_OK'
"$dir/obj/Vserver" 64 0 300000000 .tools/usr/lib/riscv64-linux-gnu/opensbi/generic/fw_jump.bin \
    .tools/server/linux-source-6.12/arch/riscv/boot/Image "build/server/$n-64.dtb" > "$dir/console.raw"
tr -d '\r' <"$dir/console.raw" > "$dir/console.txt"
python3 verification/server/console.py "$n" "$dir/console.txt"
cp "$dir/console.txt" "reports/v5/baseline-$n.txt"
