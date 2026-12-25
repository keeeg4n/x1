#!/bin/bash
set -euo pipefail
log=build/server/console-$1-$2-$3-$4
unset X1_LATENCY_SEED X1_STOP X1_INPUT X1_INTERACTIVE
bash scripts/server-run.sh "$@" | tee "$log.raw"
tr -d '\r' <"$log.raw" >"$log.txt"
python3 verification/server/console.py "$1" "$log.txt"
