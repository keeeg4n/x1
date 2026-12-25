#!/bin/bash
set -eu
mkdir -p .tools/os
(
    cd .tools/os
    if ! sha256sum --quiet -c ../../scripts/os.sha256; then
        mapfile -t packages < ../../scripts/os.lock
        apt-get download "${packages[@]}"
        sha256sum --quiet -c ../../scripts/os.sha256
    fi
    while read -r hash package; do
        dpkg-deb -x "$package" ..
    done < ../../scripts/os.sha256
    if ! test -d linux-source-6.12; then
        tar -xf ../usr/src/linux-source-6.12.tar.xz
    fi
    if ! test -d buildroot; then
        git clone --depth 1 --branch 2025.02.2 https://github.com/buildroot/buildroot.git buildroot
    fi
    test "$(git -C buildroot rev-parse HEAD)" = 6824cf90ae0fb88c63f8f2f8cfde0ee105eb3317
    # This package uses GCC directly and never invokes libtool. Allow the
    # locally installed file utility without changing the host system.
    sed -i 's|check_prog_host "/usr/bin/file"|check_prog_host "file"|' buildroot/support/dependencies/dependencies.sh
)
