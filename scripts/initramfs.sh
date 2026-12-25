#!/bin/bash
set -eu
out="$PWD/build"
export LC_ALL=C
printf 'nod /dev/console 0600 0 0 c 5 1\n' > "$out/devices"
cd .tools/os/linux-source-6.12
sh usr/gen_initramfs.sh -o "$out/initramfs.cpio" -u squash -g squash -d 1 "$out/rootfs/target" "$out/devices"
