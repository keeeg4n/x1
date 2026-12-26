#!/bin/bash
set -euo pipefail
source scripts/env
q=build/physical
mkdir -p "$q"
unset X1_LATENCY_SEED
# Keep instrumentation out of the baseline simulator.
sed '/^#include "Vserver.h"/a #include "verilated_vcd_c.h"
    /Vserver s;/a\    Verilated::traceEverOn(true); VerilatedVcdC trace; s.trace(\&trace,5); trace.open(getenv("TRACE"));
    /^        s.clk=1;/i\        trace.dump(1000000UL*cycle);
    /^        s.clk=1;/{n;a\        trace.dump(1000000UL*cycle+500000);
    }
    /return !passed;/i\    trace.close(); if(getenv("IDLE")) return !s.sleeping;
' simulation/server.cpp > "$q/trace.cpp"
verilator --trace --trace-depth 5 --cc --exe --build -j 3 --top-module server -GN=1 -GCACHE=1 --Mdir "$q/obj" -CFLAGS "-DX1_COUNT=1 -I$PWD/simulation" rtl/{core,peripherals,server}/*.sv "$PWD/$q/trace.cpp"
printf '.global _start\n_start: wfi\nj _start\n' > "$q/idle.S"
riscv64-unknown-elf-gcc -nostdlib -march=rv64ima_zicsr -mabi=lp64 -Ttext=0x80000000 "$q/idle.S" -o "$q/idle"
riscv64-unknown-elf-objcopy -O binary "$q/idle" "$q/idle.bin"
TRACE=$q/idle.vcd IDLE=1 "$q/obj/Vserver" 64 3 4096 "$q/idle.bin"
TRACE=$q/stream.vcd "$q/obj/Vserver" 64 3 100000 build/qual/scale-1.bin
python3 scripts/physical-load.py > "$q/load.S"
riscv64-unknown-elf-gcc -nostdlib -march=rv64ima_zicsr -mabi=lp64 -Ttext=0x80000000 "$q/load.S" -o "$q/load"
riscv64-unknown-elf-objcopy -O binary "$q/load" "$q/load.bin"
TRACE=$q/load.vcd "$q/obj/Vserver" 64 3 30000 "$q/load.bin"
