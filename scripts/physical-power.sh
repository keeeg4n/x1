#!/bin/bash
set -euo pipefail
q=build/physical
if [[ $# == 0 ]]; then set -- idle stream load; fi
g++ -O3 verification/server/power.cpp -o "$q/power"
for tech in asap7 sky130hd nangate45; do
    bash scripts/physical-model.sh "$tech"
    python3 scripts/physical-replay.py "$tech"
    for work in "$@"; do
        base=$q/$tech.$work
        "$q/power" "$q/$tech.graph" "$base.bits" > "$base.saif" 2> "$base.sim"
        TECH=$tech BLOCK=core SAIF=$work bash scripts/physical-road.sh scripts/physical-road.tcl > "$base.power" 2>&1
        grep -q '^Total ' "$base.power"
        if grep -Eq 'STA-2402|Annotated 0 pin' "$base.power"; then exit 1; fi
    done
done
