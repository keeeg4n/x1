# x1 status · 2026-12-25

Phase 7 single-hart Linux simulation, with ongoing phase 2/3 correctness and phase 9 verification. The Verilated x1 core executed OpenSBI 1.6 and Linux 6.12.107, unpacked a Buildroot 2025.02.2 initramfs and ran a freestanding LP64 PID 1. The serial command uname returned Linux 6.12.107 riscv64. See [console evidence](reports/linux-console.txt). This result is independent of QEMU.

## Configurations

- Bare-metal x1_soc retains the RV64I pipeline, 4 KiB boot ROM, 16 KiB SRAM, timer, GPIO, serial TX/RX FIFOs and original diagnostic fault stops.
- Extended core adds RV64M, word and doubleword AMOs, LR/SC, integer C, FENCE.I, machine and supervisor CSR banks, interrupt prioritization, trap delegation, M/S/U, 16 PMP entries and Sv39 with hardware walks and eight-entry split TLBs. OpenSBI identifies privileged version 1.12. Full 1.13 compliance is unverified.
- The Linux platform models 512 MiB of RAM, page-table read ports, CLINT and polled 8250 MMIO in C++. Linux reports a missing serial IRQ and uses polling. The init program supports uname and help. It has no general shell, networking, U-Boot stage or persistent storage.

## Passing checks

The checked 512 MiB Linux run reached the second prompt at simulator cycle index 77,461,252 with 59,271,689 retired instructions and 23 user ECALLs. See [events](reports/linux-events.txt) and [input hashes](reports/linux.sha256). The clock counter starts at zero and includes reset. These numbers describe RTL execution only.

- Legacy RV32 and RV64I regressions. The original C ROM and UART hashes are unchanged. Boot retired 1,279 instructions in 11,145 clocks, including UART waits. Verilator lint, Icarus programs, ten fault/reset cases, serial tests, 3,584 seeded ALU comparisons, 2,048 randomized stalled retirements and selected Yosys SAT properties passed.
- [Spike differential](reports/spike.txt) matched 229,390 retirements across 137 programs, including 50 upstream RV64I architectural tests with matching final signatures. The remaining 87 cover base instructions, FENCE.I, M, A and C. Misaligned data traps are verified separately. This is scoped differential testing, without certification.
- Upstream machine mcsr, zicntr, pmpaddr and instret_overflow passed. Local traps, vector priority, CSR forms, mode transitions, PMP matching and lock, split-fetch fault reporting, translation and TLB tests passed. Corrected two regression failures involving stale PMP simulation sensitivity and second-half fault address reporting.
- Yosys coarse structural checks passed with 982 cells for x1_soc and 3,155 cells for the extended core, including abstract memory and arithmetic operators. The default CPU mapped to 22,401 generic cells and passed the timer program in 99 clocks. The extended core still uses combinational multiply and divide. No timing, power, FPGA or physical signoff.

## Tools and remaining work

Debian 13.7 WSL2 amd64, 10 logical CPUs, 11 GiB RAM. Icarus 12.0, Verilator 5.032, Yosys 0.52, cocotb 2.0.1, Python 3.13.5, GCC 14.2.0, RISC-V binutils 2.44 and DTC 1.7.2. See scripts/debian.lock, scripts/os.lock and the [source manifest](third_party/README.md). Tool archives were verified locally. GitHub Actions have not run remotely.

No currently reproduced failure in the passing suites. Privileged corner cases, fully randomized instruction sequences, exhaustive RVC checks, full RVFI and external bus contention remain open. The minimal boot depends on host models and a single master. Sv39 uses software A/D faults. No caches, hardware floating point, SMP, PCIe, DDR controller or Ethernet. Physical tools and PDK, FPGA board choice and repository licensing remain pending. See ROADMAP.md for next tasks.
