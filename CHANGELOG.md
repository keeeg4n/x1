# Changes

## v0.5.0 · 2026-12-26

- Replaced combinational division with an iterative divider, staged multiplication, and moved RV64M decode earlier. Simplified PMP priority and translation tags.
- Added synchronous cache reads, refill bypass, snoop handling and XC7 block RAM inference. Estimated CPU logic cells fell from 37,247 to 18,803.
- Repeated [physical characterization](reports/v5/physical.csv) on SKY130, Nangate45 and ASAP7. Standalone setup frequency estimates improved 8.87×, 10.01× and 11.02× respectively. Mapped core area fell 19.8–24.2%.
- Preserved one- and eight-hart Linux and BusyBox. [Matched boot measurements](reports/v5/README.md#linux-boot-cycles) show cycle increases of 20.26% and 23.95%. Blocking arithmetic and cache lookup latency reduce IPC.
- All platforms have hold violations at 100 MHz. SKY130 also misses setup and has 16 peripheral routing violations. SRAM integration, full-system timing and silicon power remain open. See the [comparison](reports/v5/comparison.csv) for workload-dependent energy changes.

## v0.4.0 · 2026-12-26

Preserved v0.3.0 RTL and recorded the [qualification campaign](reports/qual/README.md) and [three-library physical baseline](reports/x1-physical-characterization.md) at `2d07219`. Added repeatable differential, multicore, benchmark and physical analysis workflows.

## v0.3.0 · 2026-12-25

Preserved v0.2.0 as a separate regression. Added server harts with per-hart CLINT, sleeping WFI, serial pins, shared external memory, snooping write-through caches, AMO arbitration, reservation invalidation, counters and a BusyBox root filesystem. Added optional HardFloat lanes and FP retirement checks. Fixed SC reservation lifetime during backpressure and deterministic exceptional divider results.

Verified Linux 6.12.107 with all eight harts online and a BusyBox 1.37.0 shell on Verilated RTL. Added the [cache benchmark](reports/server-benchmark.txt), bounded cache proof, randomized latency checks and [reproduction guide](docs/server.md).

## 2026-12-25

Added RV64I bring-up pipeline, machine timer interrupt subset, ROM, SRAM, serial FIFOs, GPIO, compiled boot, randomized verification, structural synthesis, reference boot and local setup. Preserved the RV32 experiment.

## 2026-12-25 · Linux bring-up

Added IMAC, Zifencei, M/S/U traps, PMP, split TLBs, Sv39 walks and a configurable simulation platform. Added pinned Spike and architecture tests, OpenSBI boot, cross-built Linux and a Buildroot external PID 1 package. Corrected stale PMP simulation decisions and the reported address for a fault in the second half of a cross-page instruction.
