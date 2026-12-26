# x1 v0.3.0

The [eight-hart x1 RTL](reports/server-8.txt) boots Linux 6.12.107 and an interactive BusyBox shell under Verilator. The original single-hart x1 RTL boots OpenSBI, Linux and a minimal Buildroot initramfs under Verilator. It also runs the original bare-metal C and serial-pin tests under Icarus. These configurations share a five-stage integer core. See [status](STATUS.md), [architecture](docs/architecture.md), [boot path](docs/boot-process.md), [memory maps](docs/memory-map.md) and [roadmap](ROADMAP.md).

## Architecture

| Component | v0.3.0 configuration |
|---|---|
| Cores | 1, 2, 4 or 8 homogeneous RV64 harts, five-stage in-order, little-endian |
| Linux ISA | RV64IMAC with Zicsr, Zifencei and Zicntr, LP64 ABI |
| Privilege and memory | M/S/U, 16 PMP entries, Sv39 hardware page walks, split TLBs, 4 KiB pages |
| Cache hierarchy | 4 KiB each L1I and L1D, 16 KiB private unified L2, 64 KiB shared L3, 64-byte lines |
| Coherence | Direct-mapped, write-through, snoop invalidation, serialized AMOs and LR/SC reservation tracking |
| Platform | RTL CLINT and polling serial UART, 64–2048 MiB runtime-configurable simulated RAM |
| Optional FP | F/D with Berkeley HardFloat, verified separately from integer Linux |

## Release evidence

The [eight-hart console](reports/server-8.txt) records OpenSBI 1.6, Linux SMP startup and BusyBox 1.37.0 on 64 MiB of simulated RAM. The shell reported `riscv64`, online CPUs `0-7` and eight processor entries. All eight retirement counters advanced. The [one-hart console](reports/server-1.txt) and [original Buildroot regression](reports/linux-console.txt) provide independent checks.

- [Integer differential tests](reports/spike.txt) matched Spike across 137 programs and 229,390 retirements. [F/D tests](reports/fp-tests.txt) matched 6,483 retirements across 23 upstream programs and one seeded sequence.
- [Server tests](docs/verification-plan.md) cover delayed memory, interrupts, atomic contention and message passing. A bounded eight-step SAT check covers two small cache instances.
- [Coarse Yosys synthesis](reports/server-8-yosys.txt) counted 27,952 cells for the eight-hart integer server. The [separate F/D core](reports/fp-yosys.txt) counted 7,794. These counts include abstract operators and memories.

### Cache benchmark

Run `make benchmark-server` to repeat the [shared-memory workload](reports/server-benchmark.txt). With one hart, 64 MiB RAM and three additional wait clocks per external transfer, both configurations reached the same mailbox update after 736 WB retirements.

| Cache setting | Simulated clocks | Stall clocks |
|---|---:|---:|
| Bypassed | 6,079 | 5,339 |
| Enabled | 1,884 | 814 |

The 3.23× cycle ratio applies to this synthetic workload only. DDR, FPGA timing, silicon power, server workload throughput and LP64D Linux remain unverified.

## Reproduce on Debian 13 amd64

Run from the repository root with Git, GNU Make, native GCC and G++, Perl, cpio, wget, Python 3.13 with uv or venv, libssl-dev, usual build utilities and configured apt metadata. The local setup uses a pinned Debian package cache and source checkouts. Keep .tools to rebuild offline if distribution mirrors rotate. The full Linux path has been exercised on Debian WSL2.

    make setup
    make doctor
    make spike
    make setup-linux
    make verify-all

Setup extracts dependencies into .tools and creates .venv. The Linux source and builds require several GiB. The kernel uses the bare-metal RISC-V compiler with Linux-targeting binutils for shared linking. Buildroot uses an external freestanding init package. No system installation is required when host prerequisites are present.

## Development commands

| Command | Scope |
|---|---|
| make sim | Compile RV64I C and check the exact UART pin transcript |
| make regression | Legacy RV32, bare-metal tests, randomized checks, privileged programs, PMP/MMU units, lint, formal, synthesis and gates |
| make arch | Compare architectural tests and riscv-tests with Spike |
| make machine-tests | Privileged programs plus four upstream machine tests |
| make linux | Build x1 simulator, kernel, reset ROM, DTB and initramfs |
| make run-linux | Boot the Verilated x1 core and check uname via the simulated serial console |
| make synth-extended | Coarse Yosys synthesis of the extended CPU |
| make clean | Remove build outputs, retaining .tools and .venv |

Use RAM_MIB=512 and MAX_CYCLES=150000000 by default for make run-linux. The transcript is build/console.txt and the simulator diagnostics are build/boot-events.log. The reset stub jumps to OpenSBI and directly on to the kernel. The simulation models RAM, CLINT and a polled UART. The prompt runs a minimal PID 1 command loop. The independent make reference target exercises QEMU only and is excluded from all x1 verification gates.

## Portable bare-metal setup

For Ubuntu 24.04 use the distribution packages below and then run make setup and make regression. Linux dependency locks are specific to Debian 13.

    sudo apt-get update
    sudo apt-get install -y git build-essential cmake ninja-build python3-venv libpython3-dev iverilog verilator yosys gcc-riscv64-unknown-elf binutils-riscv64-unknown-elf device-tree-compiler

The original [RV32 experiment](docs/legacy.md) remains at repository root. See [verification gates](docs/verification-plan.md) and the [third-party manifest](third_party/README.md). Original project licensing remains an owner decision.

## Cached server

The server build uses a separate top with 1, 2, 4 or 8 Verilated harts, coherent L1/L2/L3 caches, RTL CLINT and a serial pin console. The v0.2.0 boot stays available through `make run-linux`. Keep the same prerequisites as above, including `make setup-linux` and `make spike`. Building BusyBox also requires curl, bzip2 and RISC-V UAPI headers under /usr/include/riscv64-linux-gnu/asm. See [server builds](docs/server.md) for configuration and evidence.

    make test-server formal-cache
    make setup-server
    make check-server HARTS=1
    make check-server HARTS=8
    make spike-fp
    make test-fp server-fp
    make synth-server HARTS=8
    make synth-fp
    sha256sum -c reports/server.sha256

Use `X1_INTERACTIVE=1 make run-server HARTS=1` for line-oriented stdin after the BusyBox prompt. The simulation still has a cycle bound. Use Ctrl-C to leave. Logs and generated images live under build/server. Multi-hart boot can take a long time.

## v0.4.0 qualification in progress

The [engineering report](reports/qual/README.md) records tests on the v0.3.0 design, including fixed-work scaling, RTL counters, the Linux userspace interval, technology mapping and FPGA estimates. After the setup steps above, use `make qual-matrix` for the short local sweep. Run `make qualify` for the serial campaign, including external input downloads, verification, workloads and block synthesis. It leaves the two long `check-server` boots as separate commands. Keep builds sharing build/server or build/arch serial.
