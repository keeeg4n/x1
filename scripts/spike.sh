#!/bin/bash
set -eu
source scripts/env
fetch_revision() {
    if ! test -d ".tools/$1/.git"; then
        git init -q ".tools/$1"
        git -C ".tools/$1" remote add origin "https://github.com/riscv-software-src/$2.git"
        git -C ".tools/$1" fetch --depth=1 origin "$3"
        git -C ".tools/$1" checkout --detach FETCH_HEAD
    fi
    test "$(git -C ".tools/$1" rev-parse HEAD)" = "$3"
}
fetch_revision tests riscv-tests d11abcf43810c3f3abcb3e033d4b7de165cd07e7
fetch_revision spike-src riscv-isa-sim 78cc59e5ef665e37cb397f14d32713a85f56bde3
if ! test -d .tools/act/.git; then
    git clone --depth=1 --filter=blob:none --sparse --branch ctp-release-b8d57df-2025-11-07 https://github.com/riscv-non-isa/riscv-arch-test.git .tools/act
    git -C .tools/act sparse-checkout set riscv-test-suite/rv64i_m/I riscv-test-suite/env
fi
test "$(git -C .tools/act rev-parse HEAD)" = 241b1fe294567751bd3ae6f338b1dbfc40c41a20
git -C .tools/spike-src submodule update --init --depth 1
mkdir -p .tools/spike
cd .tools/spike
test -f Makefile || ../spike-src/configure --without-boost CXXFLAGS='-O1 -g0'
overlaps=$(sed -n 's/^DECLARE_OVERLAP_INSN[^(]*(\([^,]*\),.*/\1/p' ../spike-src/riscv/overlap_list.h | xargs)
make -j6 spike -W ../spike-src/riscv/riscv.mk.in 'riscv_insn_list=$(sort $(riscv_insn_ext_i) $(riscv_insn_ext_m) $(riscv_insn_ext_a) $(riscv_insn_ext_c) $(riscv_insn_priv) '"$overlaps"')'
