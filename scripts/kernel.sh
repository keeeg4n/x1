#!/bin/bash
set -eu
source scripts/env
export ARCH=riscv CROSS_COMPILE=riscv64-unknown-elf-
export KBUILD_BUILD_USER=x1 KBUILD_BUILD_HOST=rtl KBUILD_BUILD_VERSION=1
export KBUILD_BUILD_TIMESTAMP="2026-01-01 00:00:00 UTC"
export SOURCE_DATE_EPOCH=1767225600
cd .tools/os/linux-source-6.12
make LD=riscv64-linux-gnu-ld tinyconfig
scripts/config -e SERIAL_EARLYCON_RISCV_SBI -e RISCV_ISA_FALLBACK -e PRINTK -e BUG -e TTY -e SERIAL_8250 -e SERIAL_8250_CONSOLE \
    -e SERIAL_OF_PLATFORM -e RISCV_SBI_V01 -e RISCV_EMULATED_UNALIGNED_ACCESS -e RISCV_ISA_C \
    -e BLK_DEV_INITRD -e BINFMT_ELF -e DEVTMPFS -e PROC_FS -e SYSFS -e FUTEX \
    -e POSIX_TIMERS -e SYSCTL -e SHMEM -e TMPFS -e MULTIUSER -e KALLSYMS \
    -d FPU -d RISCV_ISA_V -d SMP -d RANDOMIZE_BASE -e STRICT_KERNEL_RWX \
    -d EFI -d STACKPROTECTOR -e RISCV_INTC -e SIFIVE_PLIC
make LD=riscv64-linux-gnu-ld olddefconfig
make LD=riscv64-linux-gnu-ld -j6 Image
