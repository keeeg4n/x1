#!/bin/bash
set -euo pipefail
source scripts/env
q=build/qual
mkdir -p "$q"
unset X1_LATENCY_SEED
bash scripts/server-images.sh reset
for n in 1 2 4 8; do
    bash scripts/server-build.sh "$n" 1 qual
done
run_case() {
    local test=$1 n=$2 ram=$3 delay=$4 seed=$5 path=$q/$1-$2
    if [[ $test == edge ]]; then path=$path-$ram; fi
    riscv64-unknown-elf-gcc -nostdlib -march=rv64ima_zicsr -mabi=lp64 -DHARTS="$n" -DMIB="$ram" -Ttext=0x80000000 "verification/server/$test.S" -o "$path"
    riscv64-unknown-elf-objcopy -O binary "$path" "$path.bin"
    echo "case=$test n=$n ram=$ram delay=$delay seed=$seed"
    if [[ $seed != fixed ]]; then export X1_LATENCY_SEED=$seed; fi
    "build/server/v$n-1qual/Vserver" "$ram" "$delay" 2000000 "$path.bin"
    unset X1_LATENCY_SEED
}
{
    for n in 1 2 4 8; do run_case scale "$n" 64 3 fixed; done
    for n in 1 2 4 8; do run_case contended "$n" 64 3 fixed; done
    for ram in 64 128 512; do
        run_case edge 8 "$ram" 3 fixed
        for delay in 0 12 40; do run_case scale 8 "$ram" "$delay" fixed; done
    done
    for seed in 17 983 2026; do
        for test in shared message fenced; do run_case "$test" 8 64 11 "$seed"; done
    done
} | tee "$q/matrix.txt"
