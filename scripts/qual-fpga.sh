#!/bin/bash
set -eu
source scripts/env
mkdir -p build/qual
yosys -ql build/qual/xc7.log -p 'read_verilog -sv rtl/core/*.sv; chparam -set PRIV 1 -set EXT 1 -set C 1 -set SERVER 1 -set RESET_PC 4096 core; synth_xilinx -family xc7 -top core -noiopad -noclkbuf; check -assert; tee -o build/qual/xc7.txt stat -tech xilinx'
for lines in 64 256 1024; do
    out=build/qual/xc7-$lines
    yosys -ql "$out.log" -p "read_verilog -sv rtl/server/line_cache.sv; chparam -set LINES $lines line_cache; synth_xilinx -family xc7 -top line_cache -noiopad -noclkbuf; check -assert; tee -o $out.txt stat -tech xilinx"
done
