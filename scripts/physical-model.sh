#!/bin/bash
set -eu
source scripts/env
p=build/qual/orfs/flow/platforms
case "$1" in
    sky130hd) lib=$p/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib ;;
    nangate45) lib=$p/nangate45/lib/NangateOpenCellLibrary_typical.lib ;;
    asap7) lib=build/qual/asap7.lib ;;
    *) exit 2 ;;
esac
yosys -ql build/physical/$1.json.log -p "read_liberty -ignore_miss_func -ignore_miss_data_latch -ignore_miss_dir $lib; read_verilog build/qual/core-$1-fast.v; hierarchy -check -top core; write_json build/physical/$1.json"
