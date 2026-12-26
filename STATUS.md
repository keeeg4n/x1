# x1 v0.5.0 release · 2026-12-26

The [optimization study](reports/v5/README.md) compares v0.5.0 with the tagged v0.4.0 baseline at `2d07219`. Iterative division, staged multiplication, synchronous cache arrays, M predecode, PMP priority and compact translation tags are active. No ISA or memory map change. The reference boot, cached Linux and BusyBox on one and eight harts, verify-all, extended Spike, directed arithmetic, bounded cache checks, PMP equivalence, server and optional FP regressions passed.

Core mapped area fell 19.8–24.2%. Setup estimates improved across all three libraries. Every 100 MHz trial has an open hold path and SKY130 also misses setup. The one-hart stream and CoreMark take more cycles. Energy per writeback depends on workload and library. The [comparison CSV](reports/v5/comparison.csv) distinguishes measured cycles from projections. No full-chip clock or power claim.

The [eight-hart console](reports/v5/console-8-1-64-0.txt) reached X1_OK at 149,060,833 cycles, up 23.95% from the [matched baseline](reports/v5/baseline-8.txt). The [one-hart run](reports/v5/console-1-1-64-0.txt) took 138,686,703 cycles, up 20.26%. The 100 MHz setup margins are −30.919 ns on SKY130, +4.238 ns on Nangate45 and +4.552 ns on ASAP7. The respective hold margins are −1.480, −0.321 and −0.294 ns. The SKY130 peripheral route has 14 spacing violations and two shorts.

# x1 v0.4.0 qualification · 2026-12-26

The verified design remains v0.3.0 at eb7022294555562f373a93fbab7c16418fee4e25. The v0.4.0 tag preserves this qualification snapshot without synthesizable RTL changes. See the [engineering report](reports/qual/README.md) and [counter data](reports/qual/all.csv). The baseline verification, server, cache and FP checks passed. Integer Spike coverage reached 485,102 retirements over 204 programs. Optional F/D remains separate.

Eight harts achieved 7.91× speedup for a partitioned streaming sum and 1.31× for shared counters at three added wait clocks. One cached hart ran C benchmarks and BusyBox workloads. The [physical study](reports/x1-physical-characterization.md) covers mapped core activity, global routing and separate timer/UART routing across three libraries. SKY130 peripheral routing has 16 open violations. Full-system closure and an FPGA board fit remain open. Existing release boots and their limitations follow.

# x1 v0.3.0 status · 2026-12-25

The release milestone is Linux SMP and BusyBox on eight cached RTL harts. See the [release transcript](reports/server-8.txt) and [reproduction instructions](README.md).

## Single-hart reference

Phase 7 Linux simulation and phases 3–6 server integration, with ongoing phase 2/3 correctness and phase 9 verification. The Verilated x1 core executed OpenSBI 1.6 and Linux 6.12.107, unpacked a Buildroot 2025.02.2 initramfs and ran a freestanding LP64 PID 1. The serial command uname returned Linux 6.12.107 riscv64. See [console evidence](reports/linux-console.txt). This result is independent of QEMU.

## Configurations

- Bare-metal x1_soc retains the RV64I pipeline, 4 KiB boot ROM, 16 KiB SRAM, timer, GPIO, serial TX/RX FIFOs and original diagnostic fault stops.
- Extended core adds RV64M, word and doubleword AMOs, LR/SC, integer C, FENCE.I, machine and supervisor CSR banks, interrupt prioritization, trap delegation, M/S/U, 16 PMP entries and Sv39 with hardware walks and eight-entry split TLBs. OpenSBI identifies privileged version 1.12. Full 1.13 compliance is unverified.
- The Linux platform models 512 MiB of RAM, page-table read ports, CLINT and polled 8250 MMIO in C++. Linux reports a missing serial IRQ and uses polling. The init program supports uname and help. It has no general shell, networking, U-Boot stage or persistent storage.

## Passing checks

The checked 512 MiB Linux run reached the second prompt at simulator cycle index 77,461,252 with 59,271,689 retired instructions and 23 user ECALLs. See [events](reports/linux-events.txt) and [input hashes](reports/linux.sha256). The clock counter starts at zero and includes reset. These numbers describe RTL execution only.

- Legacy RV32 and RV64I regressions. The original C ROM and UART hashes are unchanged. Boot retired 1,279 instructions in 11,145 clocks, including UART waits. Verilator lint, Icarus programs, ten fault/reset cases, serial tests, 3,584 seeded ALU comparisons, 2,048 randomized stalled retirements and selected Yosys SAT properties passed.
- [Spike differential](reports/spike.txt) matched 229,390 retirements across 137 programs, including 50 upstream RV64I architectural tests with matching final signatures. The remaining 87 cover base instructions, FENCE.I, M, A and C. Misaligned data traps are verified separately. This is scoped differential testing, without certification.
- Upstream machine mcsr, zicntr, pmpaddr and instret_overflow passed. Local traps, vector priority, CSR forms, mode transitions, PMP matching and lock, split-fetch fault reporting, translation and TLB tests passed. Corrected two regression failures involving stale PMP simulation sensitivity and second-half fault address reporting.
- Yosys coarse structural checks passed with 1,013 cells for x1_soc and 3,189 cells for the extended core, including abstract memory and arithmetic operators. The default CPU mapped to 22,522 generic cells and passed the timer program in 99 clocks. The extended core still uses combinational multiply and divide. No timing, power, FPGA or physical signoff.

## Cached server

The [server](docs/server.md) is a parallel configuration. It adds RTL serial TX/RX, per-hart timer and software interrupts, hardware wake from WFI, a blocking external memory interface and broadcast invalidation. Split 4 KiB L1s and a 16 KiB unified L2 per hart share a 64 KiB L3. The backing memory and page-table ports are simulation resources. The [eight-hart boot](reports/server-8.txt) used 64 MiB RAM and zero added latency. Linux 6.12.107 reported eight CPUs online. BusyBox returned riscv64, 0-7 and 8 via the serial pins. The run reached the completion marker after 119,802,433 clocks with 148,693,592 combined WB retirements. The release rerun reproduced the integer server transcript and counters after the optional FP and simulator updates. The [one-hart BusyBox test](reports/server-1.txt) returned riscv64, online CPU 0 and one processor after 115,217,410 clocks. See [boot hashes](reports/server.sha256).

- Icarus unit tests, 1/2/4/8-hart runs, seeded latency tests, 64/128/512 MiB backing stores and an eight-step two-cache SAT property passed. The [benchmark](reports/server-benchmark.txt) reached 736 retirements in 6,079 bypass clocks and 1,884 cached clocks. This is one synthetic workload.
- Optional F/D passed 23 upstream programs and a seeded sequence, 6,483 Spike-matched retirements including FP writes. The cached one-hart test passed disabled FS, reserved rounding mode, dirty status, flags and arithmetic checks. Fixed an unknown NaN payload when the first iterative operation was square root of a negative number. Linux still uses IMAC LP64.
- Yosys check -assert passed on the [eight-hart server](reports/server-8-yosys.txt) with 27,952 coarse cells and [separate FP core](reports/fp-yosys.txt) with 7,794. Memory and arithmetic operators are abstract. No mapped server timing or energy result.

## Tools and remaining work

Debian 13.7 WSL2 amd64, 10 logical CPUs, 11 GiB RAM. Icarus 12.0, Verilator 5.032, Yosys 0.52, cocotb 2.0.1, Python 3.13.5, GCC 14.2.0, RISC-V binutils 2.44 and DTC 1.7.2. See scripts/debian.lock, scripts/os.lock and the [source manifest](third_party/README.md). Tool archives were verified locally. GitHub Actions have not run remotely.

No known failure in the recorded passing suites. Linux warns that the UART has no IRQ and uses polling. Privileged corners, exhaustive RVC, full RVFI, formal system coherence, LP64D Linux, memory-controller integration and synchronous memories remain open. Sv39 uses software A/D faults. No PCIe, physical DDR controller or Ethernet. Physical tools and PDK, FPGA board choice and repository licensing remain pending. See [roadmap](ROADMAP.md).
