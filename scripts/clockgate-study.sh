#!/bin/bash
# Isolated synthesis experiment only. Never replace the simulation netlists.
set -euo pipefail
source scripts/env
q=build/qual
p=$q/orfs/flow/platforms
mkdir -p build/v5
for t in sky130hd nangate45 asap7; do
    case $t in
        sky130hd) lib=$p/$t/lib/sky130_fd_sc_hd__tt_025C_1v80.lib ;;
        nangate45) lib=$p/$t/lib/NangateOpenCellLibrary_typical.lib ;;
        asap7) lib=$q/asap7.lib ;;
    esac
    log=build/v5/gate-$t.log
    yosys -ql "$log" -p "read_verilog -sv rtl/core/*.sv; chparam -set SERVER 1 -set RESET_PC 4096 -set PRIV 1 -set EXT 1 -set C 1 core; synth -top core -run :fine; memory_map; opt -full; techmap; opt -full; flatten; opt_clean; clockgate -liberty $lib -min_net_size 16; stat"
    echo "$t"
    grep -Ei 'converted|chosen|clockgate|CLKGATE|dlclkp|ICG' "$log" | tail -6
done
