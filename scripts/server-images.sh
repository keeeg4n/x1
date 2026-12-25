#!/bin/bash
set -eu
source scripts/env
o=$PWD/build/server
mkdir -p "$o"
riscv64-unknown-elf-gcc -march=rv64i_zicsr -mabi=lp64 -nostdlib -Ttext=0x1000 simulation/server-reset.S -o "$o/reset.elf"
riscv64-unknown-elf-objcopy -O binary "$o/reset.elf" "$o/reset.bin"
if [[ ${1:-} == reset ]]; then exit; fi
b=$PWD/.tools/server/busybox-1.37.0
make -s -C "$b" ARCH=riscv CROSS_COMPILE=riscv64-unknown-elf- CC=$PWD/scripts/musl-gcc busybox.links
r=$o/root
mkdir -p "$r"/{dev,proc,sys,tmp,usr/bin,usr/sbin,bin,sbin,etc}
cp "$b/busybox" "$r/bin/"
while read -r name; do
    [[ $name == /bin/busybox ]] || ln -sfn /bin/busybox "$r$name"
done <"$b/busybox.links"
cat >"$r/init" <<'INIT'
#!/bin/sh
export PATH=/bin:/sbin:/usr/bin:/usr/sbin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
export PS1='x1# '
exec setsid cttyhack /bin/sh -i
INIT
chmod 755 "$r/init"
printf 'nod /dev/console 0600 0 0 c 5 1\nnod /dev/null 0666 0 0 c 1 3\nnod /dev/ttyS0 0600 0 0 c 4 64\n' > "$o/devices"
cd .tools/server/linux-source-6.12
LC_ALL=C sh usr/gen_initramfs.sh -o "$o/root.cpio" -u squash -g squash -d 1 "$r" "$o/devices"
