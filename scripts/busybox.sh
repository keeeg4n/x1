#!/bin/bash
set -eu
source scripts/env
cc=$PWD/scripts/musl-gcc
cd .tools/server/busybox-1.37.0
export ARCH=riscv CROSS_COMPILE=riscv64-unknown-elf-
make clean
make defconfig
sed -i 's/# CONFIG_STATIC is not set/CONFIG_STATIC=y/;s/^CONFIG_TC=y/# CONFIG_TC is not set/' .config
sed -i -E 's/^(CONFIG_SHA[0-9]+_HWACCEL)=y/# \1 is not set/' .config
make -j5 CC="$cc" busybox
