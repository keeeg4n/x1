#!/bin/bash
set -eu
q=build/physical/tools/usr
export LD_LIBRARY_PATH="$PWD/$q/lib/x86_64-linux-gnu"
if [[ ${1:-} == -version ]]; then exec "$q/bin/openroad" -version; fi
exec "$q/bin/openroad" -no_init -no_splash -threads 2 -exit "$@"
