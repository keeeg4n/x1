#!/bin/bash
set -euo pipefail
export X1_STOP='x1> '
export X1_INPUT=$'uname\n'
bash scripts/run-platform "${MAX_CYCLES:-150000000}" 2>build/boot-events.log | tee build/console.raw
tr -d '\r' <build/console.raw >build/console.txt
grep -q '^OpenSBI v1.6' build/console.txt
grep -q '^Linux version 6.12.107' build/console.txt
grep -q '^Run /init as init process' build/console.txt
grep -qx 'x1 Buildroot' build/console.txt
grep -qx 'PID 1 online' build/console.txt
grep -qx 'x1> uname' build/console.txt
test "$(grep -cx 'Linux 6.12.107 riscv64' build/console.txt)" -eq 2
grep -E 'user_ecalls=[1-9]' build/boot-events.log
