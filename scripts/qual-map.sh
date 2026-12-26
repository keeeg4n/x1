#!/bin/bash
set -euo pipefail
source scripts/env
export TCL_LIBRARY="$root/share/tcltk/tcl8.6"
q=build/qual
p=$q/orfs/flow/platforms
export TOP=${1:-core} TECH=${2:-nangate45}
export OUT=$q/$TOP-$TECH
if [[ $TOP == core ]]; then OUT=$OUT-fast; fi
case $TECH in
    nangate45) LIB=$p/nangate45/lib/NangateOpenCellLibrary_typical.lib; PERIOD=100 ;;
    sky130hd) LIB=$p/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib; PERIOD=100 ;;
    asap7)
        LIB=$q/asap7.lib
        PERIOD=100000
        python3 scripts/qual-lib.py "$p/asap7/lib/NLDM" > "$LIB" ;;
    *) exit 2 ;;
esac
if [[ $TOP == core ]]; then PERIOD=$((PERIOD*10)); fi
export LIB PERIOD
case $TOP in
    core) design='read_verilog -sv rtl/core/*.sv; chparam -set SERVER 1 -set RESET_PC 4096 -set PRIV 1 -set EXT 1 -set C 1 core' ;;
    devices) design='read_verilog -sv rtl/peripherals/*.sv rtl/server/devices.sv; chparam -set HARTS 8 devices' ;;
    *) exit 2 ;;
esac
speed=
synth="synth -flatten -top $TOP -noabc"
if [[ $TOP == core ]]; then
    speed=-fast
    synth="synth -top core -run :fine; memory_map; opt -full; techmap; opt_expr; clean; flatten; clean"
fi
yosys -ql "$OUT.log" -p "$design; $synth; dfflibmap -liberty $LIB; abc $speed -liberty $LIB; clean; stat -liberty $LIB; write_verilog -simple-lhs -noattr -noexpr -nodec $OUT.v"
sta -no_init -exit scripts/qual-sta.tcl > "$OUT.sta" 2>&1
grep -E 'Chip area' "$OUT.log"
grep -E 'slack |^Total ' "$OUT.sta"
grep -q 'slack (' "$OUT.sta"
grep -q '^Total ' "$OUT.sta"
if grep -Eq '^Error|^Warning:.*(not found|not linked)' "$OUT.sta"; then exit 1; fi
if grep 'Area for cell type' "$OUT.log" | grep -vF '$scopeinfo'; then exit 1; fi
