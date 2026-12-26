#!/bin/bash
set -euo pipefail
mkdir -p build/physical
cd build/physical
rev=26Q4-4849-gaa87c1b836
if [[ ! -e openroad.tgz ]]; then
    curl -fLsS "https://github.com/The-OpenROAD-Project/OpenROAD/releases/download/$rev/openroad-$rev-linux-x86_64.tar.gz" -o openroad.tgz
fi
while read -r sum file; do
    if [[ ! -e $file && $file == *.deb ]]; then
        IFS=_ read -r name version arch <<< "$file"
        apt-get download "$name=$version"
    fi
done < ../../scripts/physical.sha256
sha256sum -c ../../scripts/physical.sha256
mkdir -p tools
tar xzf openroad.tgz -C tools
while read -r sum file; do
    if [[ $file == *.deb ]]; then dpkg-deb -x "$file" tools; fi
done < ../../scripts/physical.sha256
