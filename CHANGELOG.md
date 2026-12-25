# Changes

## 2026-12-25

Added RV64I bring-up pipeline, machine timer interrupt subset, ROM, SRAM, serial FIFOs, GPIO, compiled boot, randomized verification, structural synthesis, reference boot and local setup. Preserved the RV32 experiment.

## 2026-12-25 · Linux bring-up

Added IMAC, Zifencei, M/S/U traps, PMP, split TLBs, Sv39 walks and a configurable simulation platform. Added pinned Spike and architecture tests, OpenSBI boot, cross-built Linux and a Buildroot external PID 1 package. Corrected stale PMP simulation decisions and the reported address for a fault in the second half of a cross-page instruction.
