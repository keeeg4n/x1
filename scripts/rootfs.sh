#!/bin/bash
set -eu
source scripts/env
export LC_ALL=C
export PATH="$root/bin:/usr/bin:/bin"
export GIT_CEILING_DIRECTORIES="$PWD/software:$PWD/build"
export MAGIC="$root/share/misc/magic.mgc"
br="$PWD/.tools/os/buildroot"
out="$PWD/build/rootfs"
ext="$PWD/software/buildroot"
make -C "$br" O="$out" BR2_EXTERNAL="$ext" BR2_DEFCONFIG="$ext/x1_defconfig" defconfig
make -C "$out" x1-init-rebuild
test -x "$out/target/init"
