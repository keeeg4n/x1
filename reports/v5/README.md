# x1 v0.5.0 optimization study

The [v0.4.0 baseline](../x1-physical-characterization.md) is commit `2d07219`. The v0.3.0 release tag and the baseline reports are unchanged. This release retains the ISA, memory map, firmware and core-count options.

**Decision.** The CPU now has a much shorter setup path and roughly 20–24% less mapped cell area. Synchronous cache access and blocking arithmetic reduce IPC. The 100 MHz trial has unresolved hold paths on every library. Clock closure and energy efficiency of the complete eight-hart design remain open.

[Before and after CSV](comparison.csv) · [Physical data](physical.csv) · [RTL matrix](matrix.csv) · [C workloads](bench.csv) · [Baseline counters](../qual/all.csv)

## Measurement sequence

1. Replace single-cycle M logic. Capture forwarded operands on issue, multiply four 32-bit limbs in parallel, register the partial products and combine them in a separate stage. The pipelined datapath has one outstanding instruction. EX waits while MEM and WB drain. A restoring divider runs 32 or 64 steps on magnitudes with one final selected-result sign correction. A zero divisor bypasses iteration. The response remains stable until taken or flushed.
2. Replace asynchronous array reads with synchronous data, tag and snoop reads. Compare the sampled set with the live index and bypass the registered fill. The cache can reuse a read within the same set. The LLC holds its grant during lookup. Suppress a matching pending invalidation immediately and clear the valid bit on the next edge. [Protocol](../../docs/cache-coherence.md).
3. Register M decode in ID, remove flush muxes from arithmetic data registers, parallelize PMP priority selection and omit the redundant index bits from TLB tags. The walk identity keeps the full tag. No additional general pipeline stage was added. The third step was measured as a group, so the effects of its individual edits cannot be separated.

| One cached integer hart, cycles | v0.4 | Arithmetic only | With sync cache | Final |
|---|---:|---:|---:|---:|
| Checked arithmetic loop, 8,309 writebacks | 8,446 | 14,590 | 15,137 | 15,137 |
| Partitioned sum, 49,177 writebacks | 68,653 | 68,659 | 84,935 | 84,935 |

[Arithmetic](arith-trace.txt) · [Cache](cache-trace.txt) · [Final](final-trace.txt). The arithmetic loop adds exactly three cycles per multiply across 2,048 multiplies in step one. Step two adds set-change waits on instructions and loads. Arithmetic-only mapping ran before the server storage change. The storage change is outside the standalone CPU mapping. Intermediate evidence is retained as a snapshot. The final build runs the complete combination.

## CPU timing and area

Typical 25 °C conditions, SKY130 HD at 1.80 V, Nangate45 at 1.10 V and predictive ASAP7 RVT at 0.70 V. Same Yosys fast mapping, zero IO delay and 35% starting floorplan utilization as the baseline. Pre-layout periods use OpenSTA. Global-route estimates include placement, load repair, clock distribution and estimated wire RC. The frequency proxy is 1,000 divided by setup period in ns. A faster isolated core cannot establish the frequency of the memory system.

| CPU metric | SKY130 HD | Nangate45 | ASAP7 |
|---|---:|---:|---:|
| Pre-layout required ns, baseline | 401.747 | 143.061 | 120.078 |
| Pre-layout required ns, arithmetic only | 71.081 | 47.537 | 12.282 |
| Pre-layout required ns, final | 74.662 | 38.033 | 10.124 |
| Isolated muldiv ns, baseline → final | 390.81 → 27.61 | 136.35 → 12.53 | 154.75 → 3.16 |
| Global-route setup ns, baseline → final | 362.966 → 40.919 | 57.653 → 5.761 | 60.007 → 5.448 |
| Setup proxy MHz, baseline → final | 2.755 → 24.439 | 17.345 → 173.580 | 16.665 → 183.566 |
| 100 MHz setup slack, ns | −30.919 | +4.238 | +4.552 |
| 100 MHz hold slack, ns | −1.480 | −0.321 | −0.294 |
| Standard cells, baseline → final | 166,614 → 123,392 | 181,706 → 134,265 | 178,299 → 131,029 |
| Cell area mm², baseline | 1.034905 | 0.209814 | 0.015843 |
| Cell area mm², arithmetic only | 0.825404 | 0.166302 | 0.011910 |
| Cell area mm², final | 0.830284 | 0.166880 | 0.012013 |
| Eight CPU copies mm², final | 6.64227 | 1.33504 | 0.09610 |

[Intermediate maps](arith-map.txt) in Nangate45, ASAP7, SKY130 order. The grouped control changes cost a small amount of area and made SKY130's pre-layout setup estimate worse. Nangate45 arithmetic-only STA ran from ea[12] to a partial-product register. The final pre-layout path ends at satp[0]. The SKY130 pre-layout path ends at exception[1]. Memory qualification and pipeline control now affect the register enables.

The 100 MHz experiment reloads each routed database and re-estimates parasitics with a propagated 10 ns clock. No retuning or hold repair is implied. Rounding and RC reconstruction can shift slack slightly. [SKY130](physical/core-sky130hd.100.txt) traverses ea[12] to ea[47]. [Nangate45](physical/core-nangate45.100.txt) traverses ea[13] to bad_target[10]. These point to forwarded execution and target selection. [ASAP7](physical/core-asap7.100.txt) reports inverted-Q launch _256494_ and capture _255582_. Flattening obscures this RTL identity. Minimum-delay paths start on page-table inputs with zero input delay. Real source clocks, input delays, integrated timing, detailed routing, multiple corners and hold repair are required. No frequency in this report is a production rating.

## Power and energy

One hart with SERVER, PRIV, EXT and C enabled, reset at 0x1000, optional FP disabled. Each comparison uses a 1 MHz modeled clock and the same test program and time window. The 2,048-cycle windows starting at cycle 64 cover different amounts of useful work after the changes. The new arithmetic window retired 1,103 instructions and the stream window retired 1,187. WB is the RTL writeback-event counter. At 1 MHz, mW divided by WB per cycle gives nJ/WB.

| One core, baseline → final | SKY130 HD | Nangate45 | ASAP7 |
|---|---:|---:|---:|
| WFI mW, mapped | 0.3020 → 0.3302 | 4.9753 → 3.7627 | 0.02221 → 0.01942 |
| Arithmetic mW, mapped | 0.9111 → 0.4628 | 5.0289 → 3.8050 | 0.04798 → 0.02365 |
| Arithmetic nJ/WB, mapped | 0.9367 → 0.8593 | 5.1703 → 7.0650 | 0.04933 → 0.04391 |
| Streaming nJ/WB, mapped | 0.6020 → 0.6546 | 7.0632 → 6.5768 | 0.03777 → 0.03582 |
| Streaming nJ/WB, CTS and placement RC | 1.1648 → 1.4846 | 7.6124 → 7.2328 | 0.06312 → 0.07757 |

All nine two-state mapped replays matched the selected RTL observations (PC, retired count, sleeping, request and write enable). The SAIF models omit glitches and use modeled activity on 997 unannotated pins per core. Caches and fabric are outside core power. The placement experiment uses the routed database with placement-estimated RC. Dynamic power decreases on the arithmetic trace but the lower IPC raises leakage energy per writeback on Nangate45. The CTS results also show how clock and wire loads can reverse an apparent gain. Idle SKY130 power rose. Energy at 100 MHz, peak package power and measured silicon power are unavailable.

The [clock-gating experiment](gate.txt) maps enable groups of at least 16 bits onto library clock-gating cells. Each pass found 94 groups covering 6,979 flops. These exploratory netlists were excluded from the characterization. Safe wake-up, scan overrides, gating checks, equivalence, CTS and fresh activity replay must precede a savings claim. The design uses synchronous enables throughout.

## Memory and FPGA

All 1/2/4/8-hart scaling rows use 64 MiB, fixed three added external clocks and no random seed. Each hart has 4 KiB I, 4 KiB D and 16 KiB L2. The harts share 64 KiB L3. Line width is 64 bytes. The memory sweep also covers 128 and 512 MiB, delays 0, 12 and 40, plus seeded stress at delay 11 with seeds 17, 983 and 2026. See [raw counters](matrix.txt).

| XC7 independent block | Baseline LC | Final LC | Final RAMB18E1 |
|---|---:|---:|---:|
| [CPU](xc7.txt) | 37,247 | 18,803 | 0 |
| [64 lines](xc7-64.txt) | 435 | 917 | 15 |
| [256 lines](xc7-256.txt) | 951 | 1,343 | 18 |
| [1,024 lines](xc7-1024.txt) | 3,837 | 2,912 | 32 |

The cache data now infers block RAM. Each CPU still uses 16 DSP48E1. Replication gives 416 RAMB18E1 and 128 DSPs before integration. Synchronous outputs, fill bypass and validity tracking add flops. The 512-bit port underutilizes shallow blocks. Synthesis selected the physical memory decomposition. The lane test exercises all eight 64-bit slices of every set and consecutive snoops. No board fit or routed FPGA clock has been established.

The isolated 64-line standard-cell area increased to 1.5051 / 0.3340 / 0.02220 mm². Pre-layout periods of 666.6 / 667.3 / 307.1 ns reflect unbuffered, expanded register banks. The v0.4 replication model gives 102.93 / 21.64 / 1.477 mm² for server logic, up from 102.67 / 21.34 / 1.441. These totals use 128-line proxies for deeper arrays and duplicate bypass and control logic. The CPU area reduction does not establish a full-chip area reduction.

The data port now allows one synchronous read or full-line write each clock. The snoop tag port still needs a second read or replicated tags. The pinned SKY130 HD platform has no matching RAM views. Nangate45 supplies FakeRAM 64×64, 256×16 and 1024×32 shapes. ASAP7 supplies 64×256 and 256×256 shapes, with four depth banks for L3. Their data-only LEF scenarios are recorded in the physical CSV. These research placeholders lack validated physical implementation for this design. A real macro flow needs port and enable mapping, tag replication, depth mux timing, halos, MBIST, clock loads and correlated power views.

## Throughput and execution time

| Fixed work, 3 added clocks | Baseline cycles | Final cycles | Baseline aggregate IPC | Final aggregate IPC |
|---|---:|---:|---:|---:|
| scale, 1 hart | 68,653 | 84,935 | 0.7163 | 0.579 |
| scale, 2 harts | 34,357 | 42,503 | 1.4321 | 1.1577 |
| scale, 4 harts | 17,222 | 21,297 | 2.8604 | 2.3131 |
| scale, 8 harts | 8,678 | 10,809 | 5.6886 | 4.5671 |
| contended, 1 hart | 14,428 | 16,485 | 0.3926 | 0.3436 |
| contended, 2 harts | 8,836 | 10,387 | 0.6474 | 0.5509 |
| contended, 4 harts | 9,365 | 10,795 | 1.1623 | 0.8877 |
| contended, 8 harts | 11,039 | 11,041 | 1.8766 | 1.2164 |
| coremark, 1 hart | 573,113 | 690,144 | 0.6619 | 0.5497 |

Eight-hart speedup changes from 7.91× to 7.86× for partitioned sums and 1.31× to 1.49× for shared counters. The latter changes by only two cycles at eight harts. More stalls on the one-hart reference inflate that speedup. Aggregate IPC includes polling and failed retries. At eight harts the stream's wait percentage grew from the baseline as synchronous lookups added latency. The critical test is elapsed time at a closed clock.

The CoreMark harness uses 20.42% more cycles with identical retired work. All 19 Embench workloads take more cycles, ranging from +8.30% on aha-mont64 to +84.90% on ud, median +18.92%. The [qualified harness restrictions](../qual/README.md) still apply, including the abbreviated CoreMark run. The binary checksum comparison used [the original manifest](../qual/inputs.sha256).

At a fixed 100 MHz, the eight-hart sum would take 86.78 → 108.09 µs and CoreMark 5.731 → 6.901 ms. Those times are mathematical projections. Scaling by each standalone CPU setup proxy instead gives 3,150 → 442 µs for the sum on SKY130, 500 → 62 µs on Nangate45 and 521 → 59 µs on ASAP7. The comparison CSV uses cycles divided by MHz. Neither model includes a closed memory path or a change to the memory delay measured in cycles. Clocking faster with fixed external latency in ns could cost further cycles.

## Verification

make doctor and make regression passed. The [reference transcript](reference-linux.txt) and [boot counters](reference-boot.txt) document the independent Linux platform. The [verification summary](verify.txt) records selected checks from verify-all, machine tests, Spike comparisons, optional FP and the cached one-hart FP test. The original integer and extended workloads matched 485,102 retirements in 204 programs, including 13 M architectural programs with 139,231 retirements. An additional [corner test](corners.txt) covers 225 ordered operand pairs across all 13 M instructions, then dependencies and a discarded x0 result. It matched 4,905 retirements in three more Spike programs. This samples the specified corner classes and does not exhaust the 128-bit operand space. The control test checks killing an in-flight divide, holding a result under backpressure and cancelling an unconsumed response.

[Server tests](server.txt) include the eight-step two-client safety check and a reachable shared hit, plus directed arbitration, locked operations and error tests. The fabric test now explicitly requires no completion and no external request in the first cycle of a changed-set lookup. The subsequent data, response ownership, error and fairness checks remain. [Eight-hart structural synthesis](stat-8.txt) is separate from physical synthesis. FP is excluded from the integer SMP and power results.

The [PMP equivalence check](pmp-proof.txt) proved all 950 comparison points against the v0.4.0 module using Yosys equiv_make, common-logic merging and SAT. The proof covers this module only. The independent CLINT/UART reroute reproduced 16 SKY130 violations, including two shorts, and zero router violations on Nangate45 and ASAP7. [SKY130 violations](physical/devices-sky130hd.drc) exclude that block from extracted timing. The two clean router runs yielded 2.3054 and 1.404 ns respectively after extraction. Foundry checks and full CPU detailed routing remain open.

## Linux boot cycles

Both cached boots use the same binaries for each revision, fixed zero added delay, 64 MiB, default caches, Linux 6.12.107, OpenSBI 1.6 and the serial X1_OK endpoint. The console check validates the kernel CPU count, sysfs online range and /proc/cpuinfo count. The matching [image hashes](linux.sha256) include the v0.4 qualification initramfs. Its hash differs from the older [release manifest](../server.sha256), so the v0.4 columns below come from fresh isolated replays. The archived eight-hart count of 119,802,433 is excluded. Boot counts include UART activity and scheduling. They represent one run per configuration.

| Configuration | v0.4 clocks | v0.5 clocks | Change |
|---|---:|---:|---:|
| [Reference Buildroot](reference-linux.txt), separate platform | [77,461,252](../linux-events.txt) | [78,613,616](reference-boot.txt) | +1.49% |
| Cached one-hart BusyBox | [115,323,908](baseline-1.txt) | [138,686,703](console-1-1-64-0.txt) | +20.26% |
| Cached eight-hart BusyBox | [120,257,935](baseline-8.txt) | [149,060,833](console-8-1-64-0.txt) | +23.95% |

## Remaining decisions

First recover useful work per cycle by measuring fetch lookahead and repeated data-set transitions. Then evaluate whether independent instructions can overlap multiplication while preserving hazards and precise exceptions. Use the same matched boot tests and energy windows. Retain a conservative clock target until a real SRAM path, external timing, clock uncertainty and hold fixes have been verified together. Full SoC frequency, area, energy and die dimensions remain unavailable.

## Reproduction

Debian 13 WSL2, 10 logical processors and 11 GiB RAM. Use the [repository setup](../../README.md) and the pinned versions from [qualification](../qual/README.md). The runs used Verilator 5.032, Icarus 12.0, Yosys 0.52, Spike 78cc59e5, OpenSTA 2.0.17 and OpenROAD 26Q4-4849-gaa87c1b836. OpenROAD used two threads and routing seed 17. The independent detailed routing limit was eight iterations. See the [physical input hashes](physical/inputs.sha256), [Linux image hashes](linux.sha256), [mapped cells](physical/mapping.txt) and [v0.4 physical methods](../x1-physical-characterization.md). The commands below reproduce the final configuration. The measured campaign ran these steps in batches.

```sh
make doctor verify-all
make qual-arch test-m-corners check-pmp-v5
make test-server formal-cache test-cache-latency
make synth-server HARTS=8
make test-fp server-fp synth-fp
make qual-matrix qual-bench qual-check qual-fpga
make check-server HARTS=8
make check-server HARTS=1
cp build/server/console-{1,8}-1-64-0.txt reports/v5/
make boot-baseline-v5 HARTS=8
make boot-baseline-v5 HARTS=1
make qual-map physical-setup physical-map
make clockgate-study physical-power physical-route physical-100
make compare-v5
```

Keep image builds, shared architecture runners and large mapping jobs sequential. The baseline replay extracts RTL and simulator sources with git archive into isolated build directories and checks image hashes before execution. Restore the pinned artifacts if a checksum differs. The original baseline export lives under reports/physical. The v0.5 export reads the measured matrix, trace windows and route logs. The CSV includes sensitivity scenarios for replicated blocks and uniformly modeled activity. Only the gate SAIF and CTS activity rows reflect workload switching. Raw traces and databases remain under build. The report and intermediate stage extracts are reviewed snapshots.
