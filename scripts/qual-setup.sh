#!/bin/bash
set -euo pipefail
mkdir -p build/qual
cd build/qual
fetch() {
    local dir=$1 repo=$2 pin=$3
    if [[ ! -d $dir/.git ]]; then
        git init -q "$dir"
        git -C "$dir" remote add origin "https://github.com/$repo.git"
    fi
    if ! git -C "$dir" rev-parse --verify HEAD >/dev/null 2>&1; then
        git -C "$dir" fetch --filter=blob:none --depth=1 origin "$pin"
        if [[ $dir == orfs ]]; then
            git -C "$dir" sparse-checkout set flow/platforms/{nangate45,sky130hd,asap7}
        elif [[ $dir == act ]]; then
            git -C "$dir" sparse-checkout set riscv-test-suite/rv64i_m/{M,A,C,Zifencei} riscv-test-suite/env
        fi
        git -C "$dir" checkout --detach "$pin"
    fi
    [[ $(git -C "$dir" rev-parse HEAD) == "$pin" && -z $(git -C "$dir" status --porcelain) ]] ||
        { echo "Unexpected revision or local changes in $dir" >&2; exit 1; }
}
case $1 in
    act)
        fetch act riscv-non-isa/riscv-arch-test 241b1fe294567751bd3ae6f338b1dbfc40c41a20 ;;
    bench)
        fetch coremark eembc/coremark 96a71e474305e2ba177bcc5427a46f5429582bc8
        fetch embench-iot embench/embench-iot 09c2ed8c3b7008c95d08b038de4a3f6dc103ed70 ;;
    cells)
        fetch orfs The-OpenROAD-Project/OpenROAD-flow-scripts ab3f839e9229a2276ae3d50084233c7431d7bd2b ;;
    *) exit 2 ;;
esac
