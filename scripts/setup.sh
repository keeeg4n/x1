#!/bin/bash
set -euo pipefail
mkdir -p .tools
if [[ $(dpkg --print-architecture) == amd64 && -f /etc/debian_version ]] &&
   grep -q '^13\.' /etc/debian_version; then
    (
        cd .tools
        if ! sha256sum --quiet -c ../scripts/debian.sha256 2>/dev/null; then
            mapfile -t packages < ../scripts/debian.lock
            apt-get download "${packages[@]}"
            sha256sum --quiet -c ../scripts/debian.sha256
        fi
        while read -r hash package; do
            dpkg-deb -x "$package" .
        done < ../scripts/debian.sha256
        ln -sfn lib/x86_64-linux-gnu usr/x86_64-linux-gnu
    )
fi
source scripts/env
if command -v uv >/dev/null; then
    python3 -m venv --without-pip .venv
    UV_CACHE_DIR="$PWD/.tools/cache" uv pip install --python .venv/bin/python -r scripts/requirements.txt
else
    python3 -m venv .venv
    .venv/bin/python -m pip install -r scripts/requirements.txt
fi
bash scripts/doctor.sh
