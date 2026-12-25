#!/bin/bash
set -eu
source scripts/env
source scripts/hardfloat.sh
iverilog -g2012 -DX1_FP -I"$h" -I"$h/RISCV" -s run -o build/fp/run \
    rtl/{core,fpu}/*.sv "${files[@]}" verification/arch/run.sv
python3 verification/server/random_fp.py >build/fp/random-fp.S
python3 verification/arch/check.py f d random-fp
