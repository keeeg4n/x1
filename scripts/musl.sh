#!/bin/bash
set -eu
source scripts/env
prefix=$PWD/.tools/server/sysroot
cd .tools/server/musl
CROSS_COMPILE=riscv64-unknown-elf- CC=riscv64-unknown-elf-gcc \
CFLAGS="-march=rv64imac -mabi=lp64 -mcmodel=medany -O2" \
./configure --target=riscv64-linux-musl --prefix="$prefix" --disable-shared --disable-wrapper
make -j5
make install
