#!/bin/bash
set -euo pipefail
source scripts/env
unset X1_LATENCY_SEED
q=build/qual
b=benchmarks/qual
c=$q/coremark
e=$q/embench-iot
sys=.tools/server/sysroot
cc=(riscv64-unknown-elf-gcc -march=rv64imac_zicsr -mabi=lp64 -mcmodel=medany -O2 -ffreestanding -nostdlib -mno-relax -Wl,-T,benchmarks/qual/link.ld,--gc-sections -ffunction-sections -isystem "$sys/include" "$b/start.S")
sed '/^#define NULL/d; s/typedef ee_u32 *ee_ptr_int;/typedef uintptr_t ee_ptr_int;/' "$c/barebones/core_portme.h" > "$q/core_portme.h"
export LC_ALL=C
gcc -O2 -DGLOBAL_SCALE_FACTOR=1 "$e/src/xgboost/"*.c "$b/reference.c" -o "$q/native"
reference=$("$q/native")
echo "xgboost host result $reference"
for directory in coremark "$e/src/"*/; do
    name=$(basename "$directory")
    if [[ $name == coremark ]]; then
        args=(-I"$q" -I"$c" -DHAS_FLOAT=0 -DHAS_TIME_H=0 -DMAIN_HAS_NOARGC=1 '-DCOMPILER_FLAGS="-O2"' "$c"/core_*.c "$b/port.c")
    else
        args=(-I"$e/support" -DNDEBUG -DGLOBAL_SCALE_FACTOR=1 "$e/support/beebsc.c" "$e/src/$name/"*.c "$b/embench.c")
    fi
    if [[ $name == xgboost ]]; then args+=("-DHOST_RESULT=$reference"); fi
    "${cc[@]}" "${args[@]}" -L"$sys/lib" -lc -lgcc -o "$q/$name.elf"
    riscv64-unknown-elf-objcopy -O binary "$q/$name.elf" "$q/$name.bin"
    echo "case=$name n=1 ram=64 delay=3 seed=fixed"
    build/server/v1-1qual/Vserver 64 3 50000000 "$q/$name.bin"
done | tee "$q/bench.txt"
