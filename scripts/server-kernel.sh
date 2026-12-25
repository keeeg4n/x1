#!/bin/bash
set -eu
source scripts/env
export ARCH=riscv CROSS_COMPILE=riscv64-unknown-elf-
export KBUILD_BUILD_USER=x1 KBUILD_BUILD_HOST=rtl KBUILD_BUILD_VERSION=1
export KBUILD_BUILD_TIMESTAMP="2026-01-01 00:00:00 UTC" SOURCE_DATE_EPOCH=1767225600
dir=.tools/server/linux-source-6.12
test -d "$dir" || tar -xf .tools/usr/src/linux-source-6.12.tar.xz -C .tools/server
cp software/linux/x1_defconfig "$dir/.config"
cd "$dir"
scripts/config -e SMP --set-val NR_CPUS 8 -e HZ_100 -e RISCV_ISA_C -e RISCV_SBI \
    -e PROC_FS -e SYSFS -e BINFMT_SCRIPT -e PRINTK -e TTY -d VT -e DEVTMPFS \
    -e UNIX98_PTYS -e TMPFS -e MULTIUSER -e POSIX_TIMERS -e FILE_LOCKING \
    -e FUTEX -e EPOLL -e SIGNALFD -e TIMERFD -e EVENTFD -e ADVISE_SYSCALLS \
    -e SYSCTL -e KERNEL_UNCOMPRESSED -d FPU -d RISCV_ISA_V
make LD=riscv64-linux-gnu-ld olddefconfig
make -j5 LD=riscv64-linux-gnu-ld Image
