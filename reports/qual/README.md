# x1 v0.4.0 qualification and characterization

26 December 2026 · Debian 13 WSL2 · 10 logical CPUs · 11 GiB RAM

## Engineering decision

Keep **v0.3.0** (eb7022294555562f373a93fbab7c16418fee4e25) as the verified baseline. This campaign changes simulation, tests, benchmark ports and documentation only. No processor defect was reproduced that warranted an RTL change. No new release, board claim or fabrication decision follows.

The clearest scaling limit is shared work. Eight harts completed a partitioned sum **7.91×** faster than one. Two harts won the shared-counter test. At eight harts, nearly three quarters of its clocks had multiple requests outstanding. Increasing external delay to 12 clocks saturated the shared interface even for the partitioned sum. Investigate arbitration and retries before adding features. The implementation results also make combinational arithmetic, PMP and asynchronous arrays priorities for further study.

## Reproduce on WSL

Use the [Debian setup](../../README.md), including `make setup setup-linux spike` and `make setup-server spike-fp`. Retain the separate FP checkout. The [manifest](../../third_party/README.md) and scripts/qual-setup.sh pin test code and cell libraries in ignored local checkouts. Initial fetches need network access. All outputs are local. Run commands from the repository root, one at a time. The long jobs share generated files.

| Target | Work |
|---|---|
| `make doctor regression` | Host and short legacy gates |
| `make verify-all` | Legacy, Spike, machine programs, extended synthesis and Buildroot Linux |
| `make test-server formal-cache` then `make synth-server HARTS=8` | Cached RTL, bounded proof and structural checks |
| `make test-fp server-fp synth-fp` | Independent optional FP checks |
| `make qual-arch` | Mixed streams and extended upstream signature tests |
| `make qual-matrix` | 29 small cases, compiled separately from normal simulation |
| `make qual-bench` | Short CoreMark CRC check and all 19 Embench programs |
| `make qual-check` | Compare generated input hashes, counters and CSV with this capture after the three preceding targets |
| `make qual-linux` | One-hart Linux boot, serial markers, host validation and input hashes |
| `make qual-map BLOCK=devices TECH=nangate45` | Small mapping trial. Omit both options for all six mappings |
| `make qual-estimates` | After qual-check and all mappings, derive the [physical scenarios](estimates.csv) from fresh logs. To recalculate from retained evidence alone use `python3 scripts/qual-estimates.py reports/qual`. |
| `make qual-fpga` | Separate XC7 core and cache synthesis |
| `make qualify` | Serial orchestration of the above. Evidence here comes from individual runs |

The two full server release boots remain independent. Use `make check-server HARTS=1` and then `make check-server HARTS=8` for those. The [existing eight-hart transcript](../server-8.txt) is baseline evidence. This campaign ran a separate one-hart userspace workload. There was no new eight-hart Linux run.

Tools were Icarus 12.0, Verilator 5.032, Yosys 0.52 (fee39a3), OpenSTA 2.0.17, Python 3.13.5, cocotb 2.0.1, host and cross GCC 14.2.0, RISC-V binutils 2.44, DTC 1.7.2 and Spike 78cc59e5. The full matrix and workload runs write build/qual. [Input hashes](inputs.sha256), [Linux hashes](linux.sha256), [raw matrix](matrix.txt), [raw C workloads](bench.txt) and [derived counters](all.csv) identify the measured runs. Compare new runs with the pinned inputs before interpreting differences.

## Correctness

[Check excerpts](checks.txt) include the original release gates. The short suite kept RV32, RV64I halt-on-fault, serial pin and independent banner checks, 3,584 ALU comparisons (seed 81), 2,048 stalled retirements (seed 213), PMP, translation and trap checks. The default mapped CPU still passed in 99 clocks. The Buildroot boot repeated cycle index 77,461,252 with 59,271,689 retirements and 23 user ECALLs. The coarse eight-hart hierarchy had 27,952 cells and the separate F/D core 7,794. Both contain abstract operators.

| Differential set | Programs | Matching retirements |
|---|---:|---:|
| Existing I including FENCE.I, M, A, C instruction bodies | 87 | 28,049 |
| Existing upstream RV64I signatures | 50 | 201,341 |
| Added M signatures | 13 | 139,231 |
| Added A signatures | 18 | 19,674 |
| Added integer compressed signatures | 32 | 84,188 |
| Added Zifencei signature | 1 | 148 |
| Added dependency and memory streams | 3 | 12,471 |
| **Integer total** | **204** | **485,102** |
| Separate optional F/D and random FP | 24 | 6,483 |

Spike and Icarus compare ordered PC, encoding, integer destination and value, plus FP writes where applicable. All 114 architectural programs also compare final RAM signatures. Streams use 4,096 generated operations each, seeds 17, 983 and 2026, a small register set, overlapping aligned memory widths, AMOs and arithmetic. FP uses seed 0x5846. The four machine programs run separately. This does not establish ISA certification, full privileged equivalence or exhaustive RVC. Misaligned data is checked separately. C selection excludes Zcb combinations and the trap-dependent C.EBREAK case. The architectural harness is single-hart. FP results do not describe the integer SMP build.

Eight harts passed 512 AMO increments plus 512 successful LR/SC updates, a 256-step fenced token ring with byte false sharing, and four pairs running 256 fresh-address fenced store-buffering trials each. These ran at 64 MiB with independent repeats for seeds 17, 983, 2026. Each accepted transfer draws the next 0–11 clock delay using the simulator LCG. No pair observed two zero reads after both stores and full fences across 3,072 trials. An eight-step two-cache SAT check passed with a reachable shared hit. Completion and timeout checks exercise progress under these schedules. A full RVWMO oracle, unbounded fairness, translation races and system coherence proofs remain open.

## Scaling and bottlenecks

Unless stated otherwise, use 64 MiB RAM, fixed three added clocks per external transfer, no random seed, integer IMAC, 4 KiB I and 4 KiB D L1 plus 16 KiB L2 per hart, shared 64 KiB L3. All caches are direct mapped with 64-byte lines, write-through and no write allocation. Simulation starts cold, includes reset and setup, and stops on the final mailbox update. Reported clocks are deterministic execution counts, independent of host wall time.

The stream partitions 8,192 consecutive zero-filled doublewords. It adds each value and its one-based index, then checks each partial sum by formula. The data values limit sensitivity to misaddressing. The separate RAM edge test writes different values. Shared work holds the total at 512 loop iterations across harts, each with an AMO, retrying LR/SC and conflicting loads. It includes wakeup, barriers and polling. Speedup divides one-hart clocks by N-hart clocks within each workload.

| Work | Harts | Clocks | Speedup | Aggregate IPC | Wait % | RAM B/clock | Contention % |
|---|---:|---:|---:|---:|---:|---:|---:|
| Stream | 1 | 68,653 | 1.00 | 0.716 | 4.48 | 0.96 | 0 |
| Stream | 2 | 34,357 | 2.00 | 1.432 | 4.50 | 1.92 | 0.04 |
| Stream | 4 | 17,222 | 3.99 | 2.860 | 4.56 | 3.83 | 0.28 |
| Stream | 8 | 8,678 | 7.91 | 5.689 | 4.80 | 7.63 | 1.31 |
| Shared | 1 | 14,428 | 1.00 | 0.393 | 46.36 | 5.16 | 0 |
| Shared | 2 | 8,836 | 1.63 | 0.647 | 55.57 | 8.44 | 35.45 |
| Shared | 4 | 9,365 | 1.54 | 1.162 | 48.11 | 8.01 | 62.27 |
| Shared | 8 | 11,039 | 1.31 | 1.877 | 53.15 | 6.91 | 73.98 |

Shared retirements grew from 5,720 at two harts to 20,716 at eight. Extra polling, retries and setup contribute to IPC without increasing completed work. The eight-hart stream saw I/D/L2/L3 hit percentages of 99.97/87.41/0/2.08. The shared loop saw 99.95/39.94/23.06/68.42. More L3 hits did not compensate for serialization.

### Capacity and delay

Each row below produced the same clocks at 64, 128 and 512 MiB for the eight-hart stream. All three also passed a separate last-line versus low-address alias check in 192 clocks at delay 3. Capacity changes the allocated backing store. The stream never exceeds its 64 KiB data window, so these runs say little about large working sets, page pressure or real DRAM.

| Added clocks | Clocks | Aggregate IPC | Stall % | External busy % | Contention % | RAM B/clock |
|---:|---:|---:|---:|---:|---:|---:|
| 0 | 8,239 | 5.992 | 0.09 | 12.66 | 0.29 | 8.04 |
| 12 | 13,591 | 3.632 | 46.33 | 99.76 | 99.65 | 4.87 |
| 40 | 42,795 | 1.154 | 82.50 | 99.93 | 99.77 | 1.55 |

### Counter definitions

- IPC is total WB events divided by clocks. Wait, hazard and stall percentages divide summed hart samples by N times clocks. The core waiting signal covers backpressure, translation readiness and atomic phases. Hazard records the dependency predicate, including cycles when an older stall takes priority. The existing stall counter records fetch wait or unacknowledged data. These signals overlap. They cannot be summed to obtain pipeline loss.
- Hit percentages pool hit and miss counts before division. Fetch probes can repeat or be speculative. Tag hits can still require atomic bus traffic. Stores bypass lookup counters. See [server semantics](../../docs/server.md).
- Busy counts external valid clocks including ROM. Contention counts clocks with at least two requesting tile ports, sampled before external ready. This includes speculative and held requests. It gives neither individual arbitration latency nor fairness.
- Bandwidth counts accepted RAM read lines at 64 bytes and selected write bytes. It excludes ROM, MMIO, page-table side ports and protocol overhead. The model has a single blocking external path. Bytes per clock cannot establish DDR throughput.

## C workloads and Linux

All C runs used one cached server hart, the cache sizes above, 64 MiB RAM, fixed delay 3, RV64IMAC with Zicsr, LP64, GCC -O2, medany, no relaxation and freestanding static linkage with musl routines. The same reset-to-mailbox boundary includes initialization, warmup where present, verification and exit. Bare-metal images use a flat RAM layout. The linker's RWX warning reflects that layout. No OS protection is implied.

The CoreMark source ran the 2 KiB performance parameters for one iteration. The port uses pointer-width addressing and checks list, matrix and state CRCs e714, 1fd7 and 8e3a. Its run was too short for a standard score. The port's nominal tick conversion is only a simulation convention. Embench used GLOBAL_SCALE_FACTOR=1, one warmup call and each program's upstream verification. XGBoost's upstream threshold truncates to zero at this scale, so the harness also requires agreement with a native GCC run (126 of 128). No normalized suite score or per-second performance is reported.

| Program | Clocks | WB events | IPC | Stall % | D hit % |
|---|---:|---:|---:|---:|---:|
| coremark | 573,113 | 379,366 | 0.662 | 14.84 | 78.75 |
| aha-mont64 | 2,874,211 | 2,140,927 | 0.745 | 0.15 | 83.32 |
| crc32 | 6,482,940 | 4,380,275 | 0.676 | 16.22 | 49.99 |
| depthconv | 4,221,822 | 3,262,229 | 0.773 | 5.13 | 98.04 |
| edn | 4,259,166 | 3,251,420 | 0.763 | 8.18 | 96.37 |
| huffbench | 4,443,785 | 2,633,313 | 0.593 | 23.58 | 65.14 |
| matmult-int | 4,809,468 | 2,892,223 | 0.601 | 25.30 | 94.25 |
| md5sum | 3,679,897 | 2,861,615 | 0.778 | 8.47 | 98.59 |
| nettle-aes | 5,142,735 | 4,687,241 | 0.911 | 4.51 | 88.34 |
| nettle-sha256 | 5,502,224 | 4,658,978 | 0.847 | 10.37 | 81.95 |
| nsichneu | 4,225,283 | 2,557,413 | 0.605 | 0.46 | 99.80 |
| picojpeg | 6,549,704 | 3,894,636 | 0.595 | 29.36 | 68.74 |
| qrduino | 4,763,466 | 3,616,185 | 0.759 | 8.22 | 91.45 |
| sglib-combined | 5,066,157 | 2,641,066 | 0.521 | 28.52 | 72.85 |
| slre | 4,800,626 | 2,764,338 | 0.576 | 26.27 | 82.64 |
| statemate | 7,019,425 | 3,268,259 | 0.466 | 47.17 | 66.06 |
| tarfind | 2,107,501 | 1,222,112 | 0.580 | 27.83 | 32.02 |
| ud | 4,172,157 | 2,824,957 | 0.677 | 19.53 | 76.56 |
| wikisort | 3,781,561 | 2,133,536 | 0.564 | 25.94 | 82.26 |
| xgboost | 8,967,681 | 7,118,574 | 0.794 | 3.63 | 86.58 |

Statemate spent 47.17% of clocks in the memory stall condition. Matmult-int still stalled 25.30% despite a 94.25% D hit rate. Write-through traffic matters here, with 2,953,716 selected RAM write bytes and 278,400 RAM read bytes. A high read hit rate alone is insufficient for capacity planning.

### BusyBox on Linux 6.12.107

One hart, standard cached configuration, 64 MiB, fixed delay zero. The independent TX pin decoder timestamped marker newlines. The [console](user.txt) and [events](user.events) retain the results. From START_Q at 113,597,098 to MID_Q at 165,691,042, `wc -c < /bin/busybox` took **52,093,944 clocks** and returned the host-verified 1,104,440 bytes. Through END_Q at 171,768,066, the 100-step ash arithmetic loop took **6,077,024 clocks** and returned 100. These intervals include shell dispatch, kernel execution, scheduling, output and the next marker. The input echo precedes START_Q. Whole-run counters include boot and serial delays. The polled UART retains its missing IRQ warning.

An initial [failed pipeline](no-zero.txt) used /dev/zero, absent from the minimal initramfs. It reached the deadline with incomplete diagnostic output. The successful test uses an existing file. The checker removes carriage returns before matching timestamps because ash wraps long lines with additional carriage returns. No kernel, rootfs recipe or serial decoder behavior changed.

## Technology mapping and estimates

Yosys and ABC mapped a single hart's core with SERVER, PRIV, EXT and C enabled, HART=0, RESET_PC=0x1000, and separately the devices module with HARTS=8. Core mapping uses hierarchical coarse synthesis, memory expansion, techmap, flattening, library flip-flop mapping and fast ABC. An earlier full flatten-first optimization was stopped during OPT_MERGE. The device block uses ordinary flattened synthesis. [Area log excerpts](area.txt) include metadata cells named $scopeinfo with no physical area. The estimates sum Liberty areas of mapped hardware.

OpenSTA used typical libraries, ideal clocks, zero I/O delay, no external output load, no wire parasitics, and no layout. Clock periods for power are 1,000 ns for the core and 100 ns for devices. ASAP7 uses ps. Activity is a uniform 0.1 transitions per cycle with 0.5 duty, independent of the program. Power includes model leakage, internal and switching estimates. It excludes clock-tree implementation. Divide 1,000 by period minus worst setup slack in ns to estimate MHz. The initial 100 ns core trial had negative slack on all three libraries. A slower common clock provides a consistent power scenario.

| Core and timing evidence | Cell area µm² | Required ns | Estimated MHz | mW at 1 MHz | nJ/WB, one-hart stream |
|---|---:|---:|---:|---:|---:|
| [SKY130 HD TT 25°C 1.8 V](core-sky130hd-fast.sta) | 1,034,905 | 401.75 | 2.49 | 1.10 | 1.54 |
| [Nangate45 typical](core-nangate45-fast.sta) | 209,814 | 143.06 | 6.99 | 4.93 | 6.88 |
| [ASAP7 7.5T RVT TT NLDM](core-asap7-fast.sta) | 15,843 | 120.08 | 8.33 | 0.0576 | 0.0804 |

Energy per WB divides modeled watts by 1,000,000 times measured IPC (49,177/68,653). This mixes the core power model with observed cached execution throughput. Cache energy is excluded. Nangate45 leakage alone is about 4.58 mW at this corner. Treat leakage and all cross-library comparisons cautiously. The Nangate library is non-manufacturable and ASAP7 is predictive.

| Eight-hart CLINT/UART block | Area µm² | Required ns | mW at 10 MHz |
|---|---:|---:|---:|
| [SKY130 HD](devices-sky130hd.sta) | 42,327 | 7.63 | 0.841 |
| [Nangate45](devices-nangate45.sta) | 8,601 | 2.28 | 0.298 |
| [ASAP7](devices-asap7.sta) | 567 | 1.45 | 0.0148 |

**Eight-core sensitivity estimate.** Replicating the single core eight times without optimization gives 8.28, 1.68 and 0.127 mm² in table order. At the same uniform activity and 1 MHz, eight cores alone would draw 8.80, 39.44 and 0.461 mW. Dividing by the eight-hart stream's 5.689 WB per clock gives 1.55, 6.93 and 0.081 nJ/WB. The shared test's lower IPC increases those estimates to 4.69, 21.0 and 0.246 nJ/WB. None includes fabric, caches, devices, RAM, PTW service, pads, routing or power delivery. No full-chip frequency or die estimate is supported.

The long timing paths run between registers. On SKY130 and Nangate45 the paths begin at ea[12] and return to ea[36] and ea[37] respectively. Combinational multiply/divide, broadcast snoop and reset fanout, multiport PMP lookups and wide asynchronous memory paths warrant further investigation. The ASAP7 device path begins at reset. Buffering, realistic fanout and slew, macro timing and real port constraints could change rankings. Netlist equivalence, PVT sweeps, hold closure, routed extraction, activity annotation and thermal analysis remain open.

## FPGA resources

Yosys synth_xilinx mapped independent XC7 blocks with I/O pads and clock buffers excluded. LC is the Yosys estimated logic-cell count. Distributed memory primitives also consume LUT resources. These are pre-placement counts with no selected board or speed grade.

| Block | Copies in 8-hart hierarchy | Estimated LC each | FF each | Memory primitives each |
|---|---:|---:|---:|---|
| [Server CPU](xc7.txt) | 8 | 37,247 | 5,286 | 24 RAM32M |
| [64-line L1](xc7-64.txt) | 16 | 435 | 192 | 52 RAM64X1D, 512 RAM64X1S |
| [256-line L2](xc7-256.txt) | 8 | 951 | 384 | 100 RAM128X1D, 512 RAM256X1S |
| [1,024-line L3](xc7-1024.txt) | 1 | 3,837 | 1,152 | 384 RAM128X1D, 2,048 RAM256X1S |

Simple replication sums to 316,381 estimated LC and 49,584 FF before tile control, fabric, peripherals and board integration. Each CPU uses 16 DSP48E1 and 7,576 CARRY4, giving 128 DSPs and 60,608 CPU carry primitives across eight. Muldiv accounts for 19,885 estimated LC per CPU and PMP for 11,120. Cache data alone totals 256 KiB. The asynchronous cache mappings used distributed memory and no block RAM. Check SLICEM availability, carry-chain placement, routing and synchronous memory integration before board selection. No bitstream or FPGA clock rate was established.

## Next qualification gates

1. Add trap-aware differential checks and a memory-model oracle. Preserve every failing input before changing hardware.
2. Separate retries, grant latency, retirement bubbles and store traffic. Compare shared and private work across larger footprints and Linux worker counts.
3. Check mapped equivalence, then characterize the full memory subsystem and fabric with realistic timing, switching traces and physical constraints. Reassess arithmetic and memory changes only against this baseline.
