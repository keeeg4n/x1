# x1

The single-hart x1 RTL boots OpenSBI, Linux and a minimal Buildroot initramfs under Verilator. It also runs the original bare-metal C and serial-pin tests under Icarus. The two configurations share a five-stage integer core. See [status](STATUS.md), [architecture](docs/architecture.md), [boot path](docs/boot-process.md), [memory maps](docs/memory-map.md) and [roadmap](ROADMAP.md).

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
