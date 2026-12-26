# v0.4.0 qualification gates

- [x] Preserve v0.3.0 and repeat verify-all. Extend Spike traces and signature comparisons, seeded SMP stress and RAM edge tests.
- [x] Record fixed-work scaling, contention, stall signals, bandwidth, C workloads and one-hart Linux userspace intervals in the [qualification report](reports/qual/README.md).
- [x] Map the server core and timer/UART block against three libraries and measure independent XC7 core and cache resources.
- [ ] Expand trap-aware and privileged differential coverage, including compressed breakpoints. Add a memory-model oracle, fairness checks, multicore userspace workloads and longer runs.
- [x] Characterize core switching, global-route timing and peripheral routing across three platforms. See the [physical report](reports/x1-physical-characterization.md).
- [ ] Prove mapped equivalence, constrain real memory ports, resolve SKY130 routing errors, close integrated timing and power, and select an FPGA board. Keep architecture changes separate.

# Engineering gates after v0.3.0

1. Preserve the bare-metal RV32 and RV64I paths and the v0.2.0 OpenSBI, Linux and Buildroot boot. Require make verify-all and the existing Spike retirement counts.
2. Preserve the v0.3.0 server platform through make test-server, formal-cache and check-server. Completed the eight-hart RTL boot with matching Linux, sysfs and procfs counts in the [BusyBox transcript](reports/server-8.txt). Keep server logs separate from the tagged reference.
3. Extend the snoop protocol tests with standard RVWMO litmus cases, random instructions, bounded fairness and concurrent translation updates. Add full RVFI and privileged differential traces. Replace the extra PTW ports with backpressured requests. Validate the extended memory interface with external error injection.
4. Expand F/D special-case and rounding coverage. Enable FP in a separate Linux configuration and verify save/restore across tasks before claiming LP64D support.
5. Move to synchronous SRAMs, multicycle arithmetic, a platform interrupt controller and a board-specific FPGA path. Evaluate directory write-back, ECC, DMA isolation, Ethernet and storage. Qualify U-Boot separately.
6. Keep physical signoff and performance research distinct from RTL simulation. See [physical design](docs/physical-design.md).
