#!/bin/bash
set -eu
source scripts/env
case $1 in 1|2|4|8) ;; *) exit 2;; esac
case $2 in 0|1) ;; *) exit 2;; esac
mkdir -p build/server
extra=()
if [[ ${3:-} == fp ]]; then
    source scripts/hardfloat.sh
    extra=(verification/server/fp.vlt -DX1_FP -I"$h" -I"$h/RISCV" "${files[@]}" rtl/fpu/*.sv)
fi
if [[ ${3:-} == qual ]]; then extra=(verification/server/qual.vlt -DX1_QUAL -CFLAGS -DX1_QUAL); fi
verilator "${extra[@]}" --cc --exe --build -j 5 --top-module server -GN="$1" -GCACHE="$2" \
    --Mdir build/server/v"$1-$2${3:-}" -CFLAGS "-DX1_COUNT=$1" \
    rtl/{core,peripherals,server}/*.sv "$PWD/simulation/server.cpp"
