#!/bin/bash
set -eu
source scripts/env
o=build/server
riscv64-unknown-elf-gcc -nostdlib -march=rv64ima_zicsr -mabi=lp64 -DHARTS=$1 -Ttext=0x80000000 verification/server/${5:-shared}.S -o "$o/shared$1"
riscv64-unknown-elf-objcopy -O binary "$o/shared$1" "$o/shared$1.bin"
echo "test=${5:-shared} harts=$1 cache=$2 MiB=$3 latency=$4"
"$o/v$1-$2/Vserver" "$3" "$4" 250000 "$o/shared$1.bin"
