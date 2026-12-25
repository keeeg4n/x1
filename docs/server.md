# Server simulation

## Recorded boots

The [one-hart](../reports/server-1.txt) and [eight-hart](../reports/server-8.txt) runs both used CACHE=1, SERVER_MIB=64 and LATENCY=0. The eight-hart kernel reported eight CPUs. At the ash prompt the driver sent uname, read the online CPU range from sysfs and counted processor entries in procfs. The results were riscv64, 0-7 and 8. The host stopped on the newline-prefixed X1_OK response. All eight retirement counters advanced. The independent console checker passed both transcripts. The [image hashes](../reports/server.sha256) identify the inputs.

## Reproduction

Use the Debian 13 toolchain in the README. Run `make setup setup-linux spike` first. The fast path `make test-server` needs only the base simulation and cross-compiler tools. The server setup downloads the pins in scripts/server-setup.sh, builds musl, BusyBox and a separate SMP Linux tree. The original Buildroot image and Linux tree remain independent. See [licenses](../third_party/README.md).

| Target | Inputs and checks |
|---|---|
| make server-units | Icarus tests for devices, line storage and the fabric |
| make benchmark-server | Fresh bare-metal images and a paired bypass/cache run followed by cached SMP |
| make test-server | Units, benchmarks, RAM sizes, variable latency, atomic and message-passing tests |
| make setup-server | Verifies sources and builds software in .tools/server |
| make check-server HARTS=8 | Rebuilds the DTB and cpio, checks the kernel count, online range, processor count, command output and per-hart activity |
| make run-server | Same simulation with optional X1_INPUT and X1_STOP strings or X1_INTERACTIVE=1 for stdin |
| make spike-fp | Builds a separate Spike binary from the pinned Spike checkout |
| make test-fp | Upstream and seeded instruction tests including FP destination traces |
| make server-fp | One cached hart, F/D instructions, memory waits and a checked completion store |
| make synth-server HARTS=8 | Coarse integer server hierarchy and structural check |
| make synth-fp | Separate F/D core hierarchy and structural check |

HARTS defaults to 1. The supported values are 1, 2, 4 and 8. CACHE defaults to 1 and setting it to 0 bypasses all levels. SERVER_MIB is a runtime integer from 64 through 2048, default 64. Both host storage and DTB change together. The separate v0.2.0 runner defaults to 512 MiB. LATENCY adds a fixed number of wait clocks to each external transaction. With X1_LATENCY_SEED the simulator instead draws 0 through LATENCY from a deterministic 32-bit linear congruential generator. The checked Linux target unsets the seed. SERVER_LIMIT defaults to 300 million clocks. Exceeding it is a failure.

## Boundary

Every CPU, cache, arbiter, UART and timer instance in rtl/server is synthesizable RTL. A C++ process supplies a clock and reset, byte-addressable ROM/RAM, two page-table read ports per hart, and the remote end of a serial connection. It checks stalled external transactions for stability. It samples the transmit pin at bit centers and drives receive start, data and stop bits. No software UART register writes are intercepted. The 10 MHz timebase in the DTB is a simulation convention. The fixed serial bit interval is eight clocks. DLAB registers store probe values without retiming the transmitter. Linux uses polling, with a missing serial IRQ warning. RX and TX have four-entry queues. This subset lacks full 16550 interrupt and modem behavior.

The kernel and firmware use integer RV64IMAC LP64. Each hart starts at 0x1000, reads mhartid and enters the generic OpenSBI jump firmware with the same DTB address. OpenSBI HSM starts secondary harts. Linux mounts a generated newc archive. Its init script mounts proc and sysfs and launches BusyBox ash through setsid and cttyhack. The static BusyBox 1.37.0 build includes the default applet set except tc, with hardware-specific SHA acceleration disabled. The shell has a RAM-backed filesystem. Network and persistent block devices are absent. This path skips U-Boot.

## Counter interpretation

Read the pairs in the logs as hits/misses. I counts successful fetch probes including repeated or speculative probes. D counts completed RAM reads, including atomic reads. L2 counts completed private lookups after L1 bypass or miss. L3 includes completed external read refills and can include discarded speculative fetches. Stores bypass lookup counters. An AMO takes the bus even when a private tag matches. Counters report physical tag matches, so a match on a bypassed AMO can still require downstream traffic. Stalls count cycles with a waiting instruction lookup or unacknowledged data request, at most once per cycle per hart. They omit other pipeline bubbles and translation stalls. Retired counts WB events. All counters are 64-bit RTL outputs. They are separate from architectural HPM CSRs.

## Limits

A shared bus orders stores and ownership changes. Direct mapping and broadcast invalidate simplify verification but limit scalability. The hardware uses combinational reads and arithmetic, with unconstrained cache and page-walker wiring. Synchronous memory macros, a timed DDR controller, platform interrupts, DMA coherence, sustained workload performance, LP64D Linux, FPGA timing and physical signoff remain open.
