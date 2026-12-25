#!/bin/bash
source scripts/env
uname -sr
grep PRETTY_NAME /etc/os-release
nproc
free -h
df -h .
failed=0
for t in git gcc g++ make python3 verilator iverilog vvp yosys cocotb-config riscv64-unknown-elf-{gcc,objcopy,objdump}; do
    command -v "$t" || { echo "required tool missing $t"; failed=1; }
done
for t in cmake ninja dtc z3 gtkwave sby spike qemu-system-riscv64 openroad openlane librelane sta klayout magic netgen-lvs; do
    command -v "$t" || echo "optional tool missing $t"
done
for path in lib/riscv64-linux-gnu/opensbi/generic/fw_dynamic.bin lib/u-boot/qemu-riscv64_smode/u-boot.bin; do
    test -f "$root/$path" || test -f "/usr/$path" || echo "missing $path"
done
test -f .tools/os/buildroot/Makefile || echo "Buildroot sources absent"
exit "$failed"
