#!/bin/bash
set -euo pipefail
source scripts/env
export TCL_LIBRARY="$root/share/tcltk/tcl8.6"
mkdir -p build/physical
p=build/qual/orfs/flow/platforms
tech=$1
PERIOD=1000
case $tech in
    nangate45) LIB=$p/nangate45/lib/NangateOpenCellLibrary_typical.lib ;;
    sky130hd) LIB=$p/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib ;;
    asap7) LIB=build/qual/asap7.lib; PERIOD=1000000 ;;
    *) exit 2 ;;
esac
export TOP PERIOD LIB OUT
shift
for block in "$@"; do
    TOP=$block
    OUT=build/physical/$block-$tech
    pre='read_verilog -sv rtl/core/*.sv rtl/server/*.sv rtl/peripherals/*.sv'
    case $block in
        fabric) pre+='; chparam -set N 8 fabric; hierarchy -top fabric; proc; expose -evert -sep _ fabric/c:io fabric/c:llc' ;;
        tile) pre+='; hierarchy -top tile; proc; expose -evert -sep _ tile/c:cpu tile/c:ic tile/c:dc tile/c:l2' ;;
        cache*) TOP=line_cache; pre+="; chparam -set LINES ${block#cache} line_cache" ;;
        devices|core) OUT=build/qual/$block-$tech; if [[ $block == core ]]; then OUT+=-fast; fi ;;
        machine) pre+='; chparam -set PRIV 1 -set EXT 1 -set C 1 machine; hierarchy -top machine; proc; expose -evert -sep _ machine/t:pmp' ;;
        sv39|pmp|decompress|execute|amo|muldiv) ;;
        *) exit 2 ;;
    esac
    if [[ $block != core && $block != devices ]]; then
        yosys -ql "$OUT.log" -p "$pre; synth -top $TOP -run :fine; memory_map; opt -full; techmap; opt_expr; clean; flatten; clean; dfflibmap -liberty $LIB; abc -fast -liberty $LIB; clean; stat -liberty $LIB; write_verilog -simple-lhs -noattr -noexpr -nodec $OUT.v"
    fi
    log=build/physical/$block-$tech.sta
    sta -no_init -exit scripts/physical.tcl > "$log" 2>&1
    if grep '^Error' "$log"; then exit 1; fi
    grep -E 'slack |^Total ' "$log"
    grep -q '^Total ' "$log"
done
