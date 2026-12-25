# Engineering gates

1. Completed RV64I C boot, UART/SRAM, timer and generic synthesis. Keep the original RV32 and bare-metal RV64I paths green.
2. Completed the initial single-hart Linux demonstration with RV64IMAC, privileged traps, PMP, Sv39, 512 MiB simulated RAM, OpenSBI and Buildroot PID 1. Preserve the checked uname exchange.
3. Extend the privileged test matrix. Exercise every WARL field, compressed illegal encodings, interrupt entry during stalled transfers, cross-page translation and randomized physical protection. Add full RVFI and independent privileged trace checking.
4. Replace host devices with synthesizable Linux-compatible peripherals. Add interrupt routing, backpressured walker interfaces, synchronous memories, timing-friendly arithmetic and a board-specific FPGA path. Integrate U-Boot and a larger userspace.
5. Validate F/D, LP64D, cache behavior, memory ordering and a coherent interconnect before scaling to 2/4/8 harts. Add ECC, DMA isolation, Ethernet and storage before server workloads.
6. Keep physical signoff and performance research distinct from behavioral simulation. See [physical design](docs/physical-design.md).
