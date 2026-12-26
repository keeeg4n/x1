#!/bin/bash
# Compare PMP with the frozen qualification revision, including CSR outputs.
set -euo pipefail
source scripts/env
mkdir -p build/v5
git show 2d07219:rtl/core/pmp.sv >build/v5/pmp-reference.sv
yosys -ql build/v5/pmp-merge.log -p '
    read_verilog -sv build/v5/pmp-reference.sv
    rename pmp reference
    read_verilog -sv rtl/core/pmp.sv
    proc
    memory_map
    opt_clean
    equiv_make reference pmp compare
    hierarchy -top compare
    opt_merge
    opt_clean
    equiv_simple -short
    equiv_induct -seq 2
    equiv_status -assert
'
tail -8 build/v5/pmp-merge.log
