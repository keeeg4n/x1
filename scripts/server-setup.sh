#!/bin/bash
set -eu
source scripts/env
mkdir -p .tools/server
cd .tools/server
if ! test -d musl/.git; then
    git clone --depth=1 --branch v1.2.5 https://github.com/ifduyue/musl.git musl
fi
test "$(git -C musl rev-parse HEAD)" = 0784374d561435f7c787a555aeab8ede699ed298
fetch() {
    if ! test -f "$1"; then
        curl -fLsS --retry 3 "$2" -o "$1.part"
        echo "$3  $1.part" | sha256sum -c -
        mv "$1.part" "$1"
    fi
    echo "$3  $1" | sha256sum -c -
}
fetch busybox.tar.bz2 https://busybox.net/downloads/busybox-1.37.0.tar.bz2 \
    3311dff32e746499f4df0d5df04d7eb396382d7e108bb9250e7b519b837043a4
fetch hardfloat.zip https://www.jhauser.us/arithmetic/HardFloat-1.zip \
    6b3757c9fbfa2230c6a2b84605e39372cb589dd7500e979c4f0b8ecc8a03b14b
test -d HardFloat-1 || unzip -qo hardfloat.zip
test -d busybox-1.37.0 || tar -xjf busybox.tar.bz2
