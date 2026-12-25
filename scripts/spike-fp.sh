#!/bin/bash
set -eu
source scripts/env
mkdir -p .tools/spike-fp
cd .tools/spike-fp
test -f Makefile || ../spike-src/configure --without-boost CXXFLAGS='-O1 -g0'
overlaps=$(sed -n 's/^DECLARE_OVERLAP_INSN[^(]*(\([^,]*\),.*/\1/p' ../spike-src/riscv/overlap_list.h | xargs)
make -j4 spike -W ../spike-src/riscv/riscv.mk.in 'riscv_insn_list=$(sort $(riscv_insn_ext_i) $(riscv_insn_ext_f) $(riscv_insn_ext_d) $(riscv_insn_ext_m) $(riscv_insn_ext_a) $(riscv_insn_ext_c) $(riscv_insn_priv) '"$overlaps"')'
