# Changes

## v0.3.0 · 2026-12-25

Preserved v0.2.0 as a separate regression. Added server harts with per-hart CLINT, sleeping WFI, serial pins, shared external memory, snooping write-through caches, AMO arbitration, reservation invalidation, counters and a BusyBox root filesystem. Added optional HardFloat lanes and FP retirement checks. Fixed SC reservation lifetime during backpressure and deterministic exceptional divider results.

Verified Linux 6.12.107 with all eight harts online and a BusyBox 1.37.0 shell on Verilated RTL. Added the [cache benchmark](reports/server-benchmark.txt), bounded cache proof, randomized latency checks and [reproduction guide](docs/server.md).

## 2026-12-25

Added RV64I bring-up pipeline, machine timer interrupt subset, ROM, SRAM, serial FIFOs, GPIO, compiled boot, randomized verification, structural synthesis, reference boot and local setup. Preserved the RV32 experiment.

## 2026-12-25 · Linux bring-up

Added IMAC, Zifencei, M/S/U traps, PMP, split TLBs, Sv39 walks and a configurable simulation platform. Added pinned Spike and architecture tests, OpenSBI boot, cross-built Linux and a Buildroot external PID 1 package. Corrected stale PMP simulation decisions and the reported address for a fault in the second half of a cross-page instruction.
