# x1 v0.4.0 physical characterization

26 December 2026 · Debian 13 WSL2 · 10 logical CPUs · 11 GiB RAM

**Decision.** The longest standalone CPU paths involve operand forwarding and the combinational arithmetic result. The existing asynchronous cache arrays dominate a standard-cell implementation. The next useful physical experiment is a timed memory subsystem plus the CPU, followed by detailed routing of that integrated design. None of the three runs establishes an achievable production clock, die size or power envelope for the complete eight-hart SoC.

This study uses v0.3.0 RTL at eb7022294555562f373a93fbab7c16418fee4e25 under the v0.4.0 qualification setup. No processor RTL was changed. [Comparison CSV](x1-physical-characterization.csv) · [mapping evidence](physical/mapping.txt) · [RTL qualification](qual/README.md) · [raw counters](qual/all.csv).

## Main comparison

Each column represents a particular library, voltage and flow. SKY130 HD is the 130 nm library. Nangate45 is a non-manufacturable 45 nm research library. ASAP7 is predictive 7 nm. Each uses its typical 25 °C Liberty corner. Cell area excludes whitespace. Timing and power rows have deliberately different measurement boundaries.

| Metric and boundary | SKY130 HD | Nangate45 | ASAP7 RVT |
|---|---:|---:|---:|
| Nominal modeled voltage, V | 1.80 | 1.10 | 0.70 |
| Core standard cells, mapped | 166,614 | 181,706 | 178,299 |
| Core MOS devices from CDL | 1,163,983 | 1,187,140 | NA |
| Core mapped area, mm² | 1.03491 | 0.209814 | 0.015843 |
| Eight core copies, mm² | 8.27924 | 1.67851 | 0.126743 |
| Core pre-layout data arrival, ns | 401.345 | 142.935 | 120.048 |
| Core pre-layout required period, ns | 401.747 | 143.061 | 120.078 |
| Core pre-layout setup estimate, MHz | 2.489 | 6.990 | 8.328 |
| Core after global routing, required period, ns | 362.966 | 57.653 | 60.007 |
| **Core after global routing, setup estimate, MHz** | **2.755** | **17.345** | **16.665** |
| Core WFI power at 1 MHz, mW | 0.3020 | 4.9753 | 0.02221 |
| Busy core dynamic at 1 MHz, mW | 0.91070 | 0.24240 | 0.03446 |
| Busy core leakage at 1 MHz, mW | 0.000390 | 4.78652 | 0.01352 |
| **Busy core total at 1 MHz, mW** | **0.91109** | **5.02891** | **0.04798** |
| Busy core energy, nJ per WB event | 0.9367 | 5.1703 | 0.04933 |
| Busy core performance, MIPS/W | 1,068 | 193.4 | 20,271 |
| Busy core density, W/mm² of cell area | 0.000880 | 0.02397 | 0.003029 |
| Busy core IPC × global-route frequency, MIPS | 2.680 | 16.871 | 16.209 |
| Eight-hart stream IPC × core global-route frequency, MIPS | 15.67 | 98.67 | 94.80 |
| Complete SoC maximum clock, area, die dimensions, power | NA | NA | NA |

**Evidence levels**

- **RTL measurement** means simulated clocks and writeback events. No silicon was measured.
- **Pre-layout** means Yosys/ABC netlists plus Liberty STA or activity-based power. Main-table power uses mapped gates without routed interconnect. Busy denotes the checked arithmetic workload, with 0.97265625 WB per clock.
- **Physical estimate** uses actual placement, cell resizing, clock-tree synthesis (CTS) and estimated RC from placement or global routing. Only detailed-route results with parasitic extraction are labeled extracted. No core reached that stage.
- **Projection** includes every eight-copy result, scaled cache bank estimate and IPC × frequency product. NA means unavailable. A time in ns converts to MHz as 1,000 divided by ns. Divide MHz by 1,000 for GHz.

## Timing and implementation

### Single integer core

The block is hart 0 with SERVER, PRIV, EXT and C enabled, RESET_PC 0x1000 and no optional F/D. It exposes instruction, data and translation ports. Caches, timer, interconnect and backing storage are outside its boundary. Yosys 0.52 and ABC fast mapping supplied the existing netlists. OpenSTA 2.0.17 reran maximum-delay analysis. OpenROAD 26Q4-4849-gaa87c1b836 used its embedded timing engine for physical trials.

| Physical observation | SKY130 HD | Nangate45 | ASAP7 |
|---|---:|---:|---:|
| Block floorplan side, µm | 1,723.56 | 778.255 | 216.757 |
| Placed and buffered cell area, mm² | 1.14020 | 0.218114 | 0.017666 |
| Reported utilization after placement, % | 39 | 36 | 39 |
| Clock sinks | 6,749 | 6,749 | 6,749 |
| Clock buffers created | 791 | 555 | 671 |
| Placement RC period, ns | 358.499 | 57.465 | 58.204 |
| Global-route RC period, ns | 362.966 | 57.653 | 60.007 |
| Detailed-route core delay and signoff Fmax | NA | NA | NA |

[SKY130 run](physical/core-sky130hd.txt) · [Nangate45 run](physical/core-nangate45.txt) · [ASAP7 run](physical/core-asap7.txt)

The common 1 MHz trial constraint sets a 1,000 ns period, with zero input and output delay, no external capacitive load, no jitter, no additional uncertainty and no intentional timing exceptions inside the core. Subtract worst maximum-path slack from the trial period to infer the required period. This is a one-corner setup estimate. No frequency sweep, multi-corner setup/hold closure, extracted clock skew signoff, IR drop or thermal derating was performed. Actual board and memory timings can materially lower these estimates.

The floorplan used 35% initial utilization, square aspect ratio, 2 µm core space and placement density 0.52. Repair, placement and CTS added area. The global-route estimates can be faster than the unbuffered estimates because load repair alters drive and fanout, and the STA engines differ. The initial mapping includes severely loaded minimum-drive gates. Interpreting the difference as a benefit of wire delay would be incorrect. The 45 nm versus 7 nm ordering is specific to this experiment.

### Critical path

The first maximum-delay path on SKY130 begins at ea[12] and ends at ea[36]. On Nangate45 it begins at ea[12] and ends at ea[35] in this rerun. After global routing the paths move to rd_w[0] → ea[59] and rd_w[4] → ea[63]. ASAP7 uses inverted register outputs. Its reported global-route path is _352518_/QN → _351753_/D. The retained raw timing identifiers avoid guessing RTL names lost in flattening.

The [core](../rtl/core/core.sv) compares the destination tag, selects forwarded operands and chooses the result before registering ea. The [arithmetic unit](../rtl/core/muldiv.sv) forms magnitudes, computes quotient and remainder combinationally, restores signs and selects word or doubleword results. Each operation has one pipeline stage available. An isolated mapping of this unit requires 390.81, 136.35 and 154.75 ns respectively. That independently identifies a timing risk. Flattening, renamed wires and load differences prevent assigning an exact fraction of the integrated path to division alone.

The 128-line diagnostic cache alone required 722.63, 335.62 and 111.29 ns before buffering. Deep asynchronous read muxes, address fanout and snoop matching can dominate the CPU once integrated. The fabric critical endpoints include response[0], driven by a shared 512-bit response selection. Its isolated maximum paths were 37.94, 64.95 and 16.48 ns. External ready, snoop and page-walk timing remain unconstrained at system level.

## Activity-based power and energy

### What ran

Verilator 5.032 ran a cached integer hart, 64 MiB simulated RAM, 4 KiB each I/D L1, private 16 KiB L2, shared 64 KiB L3, fixed three extra clocks per external transfer and no random seed. Three traces used a common 1 µs clock. The exact windows start at cycle 64 and cover 2,048 clocks through cycle 2,111. WFI keeps the clock running. The stream reads the partitioned-sum input. The compute workload uses a 64-fold unrolled multiply, XOR, add and OR loop with a separately calculated final register check. Its full simulation completed 8,309 WB events in 8,446 clocks. The window contains 1,992 WB events. This high-utilization test leaves peak current unknown.

A first attempt to propagate partial RTL VCD directly through each gate design failed to converge within 50 passes. Those estimates were discarded. For the retained results the [replay script](../scripts/physical-replay.py) lowers the Liberty functions from Yosys JSON and the [test-only evaluator](../verification/server/power.cpp) replays the sampled core inputs through every mapped primitive. All nine replays matched RTL PC, cumulative retirements, sleep, request and write-enable signals throughout the sample. Formal netlist equivalence remains open.

The evaluator records stable per-cycle transition counts and duty factors in SAIF, with two clock edges per cycle. OpenROAD annotated 574,831, 618,358 and 655,910 pins respectively, leaving 997 unannotated in each design. Unannotated activity is modeled. This two-state, zero-delay method omits intra-cycle glitches, unknown propagation, short-circuit detail beyond library models and power-grid losses. Combinational division and long mux networks may glitch heavily. WFI keeps counter and clock activity. The results are conditional estimates.

| Core power at 1 MHz, mW | SKY130 HD | Nangate45 | ASAP7 |
|---|---:|---:|---:|
| Idle dynamic | 0.301625 | 0.047021 | 0.008278 |
| Idle leakage | 0.000399 | 4.92824 | 0.013932 |
| Idle total | 0.302024 | 4.97526 | 0.022209 |
| Streaming total, mapped | 0.431193 | 5.05946 | 0.027053 |
| Arithmetic total, mapped | 0.911086 | 5.02891 | 0.047982 |
| Streaming total, placed with clock tree | 0.834352 | 5.45284 | 0.045214 |
| Of which clock group | 0.285930 | 0.082840 | 0.012610 |
| Streaming energy with placement RC, nJ/WB | 1.1648 | 7.6124 | 0.06312 |

[SKY130 activity](physical/sky130hd-activity.txt) · [Nangate45 activity](physical/nangate45-activity.txt) · [ASAP7 activity](physical/asap7-activity.txt)

The placed power trial reloads the buffered global-route database and estimates **placement RC**, with propagated clocks and stream SAIF. Added cells leave 11,415, 10,699 and 32,629 pins unannotated. The clock group is included in the placed total. Clock-pin power inside sequential cells can also appear in the sequential group. The original vectorless physical power reports sometimes failed to converge. Only the converged SAIF scenarios support the core power comparison.

Dynamic power sums library internal and switching terms. Energy per instruction uses total watts divided by WB/s. Performance per watt uses millions of WB events per second divided by watts. WFI energy per instruction is undefined at zero IPC. At 1 MHz, modeled Nangate45 leakage dominates. Its state-dependent leakage makes streaming total power slightly higher than arithmetic total power even though arithmetic switching is higher. Neither leakage ordering nor performance per watt should be generalized to another temperature, frequency or fabrication process.

### Throughput and eight-core projections

The whole-stream measurements were 49,177 / 68,653 = 0.7163 WB/clock on one hart and 49,366 / 8,678 = 5.6886 on eight. Shared atomic work retired 20,716 / 11,039 = 1.8766 on eight. All used the cache and delay settings above. Aggregate IPC includes polling and retries. The arithmetic power window's IPC is separate from those whole-program measurements.

| Projection | SKY130 HD | Nangate45 | ASAP7 |
|---|---:|---:|---:|
| One stream × global-route clock, MIPS | 1.973 | 12.425 | 11.937 |
| Eight-hart stream × same clock, MIPS | 15.67 | 98.67 | 94.80 |
| Eight copies at WFI, mW at 1 MHz | 2.4162 | 39.8021 | 0.17768 |
| Eight copies at arithmetic load, dynamic mW | 7.28556 | 1.93916 | 0.27569 |
| Eight copies at arithmetic load, leakage mW | 0.00312 | 38.29215 | 0.10816 |
| Eight copies at arithmetic load, total mW | 7.28868 | 40.23131 | 0.38385 |
| Eight copies at stream activity, mW | 3.44954 | 40.47567 | 0.21642 |
| Eight-hart stream, core-only nJ/WB | 0.6064 | 7.1152 | 0.03804 |
| Eight-hart stream, core-only MIPS/W | 1,649 | 140.5 | 26,285 |

The single-issue ceiling is one WB per cycle per hart. Actual throughput projections use measured IPC multiplied by the isolated core setup estimate. The eight-core power rows assume eight independent copies with the single-hart activity distribution. Shared stalls and clock distribution can change this distribution. Cache and interconnect energy are excluded. No throughput estimate establishes an eight-core system clock.

## Eight-hart subsystem and memory budget

### Area and transistor inventory

The standard-cell scenario below has five independently measured ingredients. It combines the core, two depths of the [line cache](../rtl/server/line_cache.sv), [tile logic](../rtl/server/tile.sv), the [eight-way fabric](../rtl/server/fabric.sv) and the shared devices block. Yosys exposed the child-instance connections as ports before mapping the tile and fabric. This prevents counting the same CPU, cache or device twice. It also removes cross-boundary optimization and wiring loads. Only the separate blocks were synthesized.

| Area in mm² | SKY130 HD | Nangate45 | ASAP7 |
|---|---:|---:|---:|
| Eight CPU copies | 8.2792 | 1.67851 | 0.126743 |
| One 64-line cache, mapped | 1.46073 | 0.307363 | 0.020506 |
| One 128-line diagnostic bank, mapped | 2.94254 | 0.610992 | 0.040848 |
| L1 total, 16 × 4 KiB | 23.3717 | 4.91781 | 0.328103 |
| L2 total, 8 × 16 KiB, projected | 47.0806 | 9.77588 | 0.653563 |
| L3 total, 1 × 64 KiB, projected | 23.5403 | 4.88794 | 0.326781 |
| **Cache hierarchy, projected** | **93.9926** | **19.5816** | **1.30845** |
| Shared fabric alone | 0.026890 | 0.006093 | 0.000398 |
| Fabric plus 8 tile interfaces | 0.360359 | 0.069614 | 0.005023 |
| Eight-hart CLINT/UART | 0.042327 | 0.008601 | 0.000567 |
| **Server logic cell sum, projected** | **102.6745** | **21.3384** | **1.44078** |
| Complete SoC with working SRAM, memory and I/O | NA | NA | NA |

The RTL has 256 KiB of cache data, excluding tags and metadata. I and D arrays each use 64 lines, L2 uses 256, and L3 uses 1,024. The model charges two 128-line instances for each L2 and eight for L3. It preserves total data bits but repeats counters, decoders and control, changes the tag width and omits bank-select muxes. This is an area and activity sensitivity model. It cannot predict the timing of the actual deeper arrays. SRAM macro area is excluded from the standard-cell sum.

| Component inventory | SKY130 HD | Nangate45 | ASAP7 |
|---|---:|---:|---:|
| Eight cores, cells | 1,332,912 | 1,453,648 | 1,426,392 |
| Cache hierarchy, projected cells | 7,521,176 | 11,836,352 | 11,907,288 |
| Tile interfaces and fabric, cells | 72,389 | 68,183 | 59,317 |
| Devices, cells | 5,388 | 5,319 | 5,076 |
| Server logic sum, projected cells | 8,931,865 | 13,363,502 | 13,398,073 |
| Eight cores, estimated MOS devices | 9,311,864 | 9,497,120 | NA |
| Cache hierarchy, projected MOS devices | 105,503,520 | 114,292,368 | NA |
| Tile interfaces and fabric, estimated MOS devices | 402,947 | 384,416 | NA |
| Server logic sum, projected MOS devices | 115,267,337 | 124,224,472 | NA |

Counts exclude Yosys scope metadata. For SKY130 and Nangate45 the script joins every used library cell to its CDL subcircuit, counting MOS statements with explicit multiplicity m. The count represents schematic device instances. Filler, tap, decoupling, post-placement repair and routed clock cells are outside this inventory. The pinned ASAP7 platform lacks a matching transistor-level cell inventory. No area-to-transistor conversion is assumed.

### SRAM and routing sensitivity

The current data array has an asynchronous read. Tags also serve a simultaneous snoop lookup. A typical synchronous single-port macro cannot be substituted without resolving latency, port conflicts and refill/invalidation semantics. A compatible compiler, bit masks, test wrapper, timing and power views and a verified memory interface are required to claim manufacturable cache area.

The following **placeholder LEF exercise** charges only the shapes of the pinned fake memories. It excludes tags, muxes, read ports, validity, periphery outside those shapes and wiring. It is neither a compatible SRAM implementation nor a lower bound. No corresponding SKY130 memory set was selected.

| FakeRAM data footprints, mm² | SKY130 HD | Nangate45 | ASAP7 |
|---|---:|---:|---:|
| L1 combined | NA | 0.62021 | 0.04980 |
| L2 combined | NA | 0.80769 | 0.04469 |
| L3 | NA | 0.26250 | 0.02234 |

Nangate45 packs 128 × 64×64, 256 × 256×16 and 16 × 1,024×32 bit macros respectively. ASAP7 uses 32 × 64×256, 16 × 256×256 and 8 × 256×256. The large difference from synthesized register banks explains why extrapolating an entire die from CPU cells is unreliable.

| Mathematical server-logic floorplan | SKY130 HD | Nangate45 | ASAP7 |
|---|---:|---:|---:|
| Cell sum / 55% utilization, mm² | 186.68 | 38.80 | 2.620 |
| Equivalent square side, mm | 13.66 | 6.23 | 1.619 |
| Cell sum / 35% utilization, mm² | 293.36 | 60.97 | 4.117 |
| Equivalent square side, mm | 17.13 | 7.81 | 2.029 |
| Complete SoC die width × height | NA | NA | NA |

The two utilization choices reserve space for routing and placement. No statistical confidence interval is implied. No full-chip CTS, power grid, macro halos, pad ring, physical DDR controller, PHYs, clock source, DFT, package or implementation of the simulation-only page-table ports was supplied. Neither utilization factor covers those unknowns. The backing RAM resides in the host simulator. There is no basis to count it as on-chip storage.

### Uniform-activity sensitivity at 1 MHz

A separate, internally consistent OpenSTA scenario applies 0.1 transitions per clock and 0.5 duty to isolated blocks, at their nominal voltage. The table uses the same replication model as the area budget. Do not combine these totals with the SAIF core rows. In particular the unbuffered cache address nets have very high capacitive load and potentially out-of-range library interpolation. Uniform activity overstates switching on dormant storage. The Nangate45 128-line bank returned 28.55 mW versus 7.64 mW at 64 lines. This nonlinearity is a warning against treating bank scaling as measured workload power.

| Projected block power, mW | SKY130 HD | Nangate45 | ASAP7 |
|---|---:|---:|---:|
| Eight cores | 8.821 | 39.418 | 0.4611 |
| L1 combined | 81.664 | 122.193 | 2.1748 |
| L2 combined | 193.340 | 456.862 | 5.1808 |
| L3 | 96.670 | 228.431 | 2.5904 |
| All caches, dynamic | 371.640 | 421.850 | 6.9519 |
| All caches, leakage | 0.03442 | 385.636 | 2.9940 |
| All caches, total | 371.674 | 807.486 | 9.9459 |
| Fabric alone | 0.03035 | 0.15689 | 0.001625 |
| Fabric plus tile interfaces, dynamic | 0.26324 | 0.22882 | 0.009183 |
| Fabric plus tile interfaces, leakage | 0.000123 | 1.55322 | 0.007830 |
| Fabric plus tile interfaces, total | 0.26336 | 1.78204 | 0.017013 |
| Devices | 0.08409 | 0.19026 | 0.002593 |
| **Server logic dynamic** | **380.805** | **424.901** | **7.1843** |
| **Server logic leakage** | **0.03763** | **423.976** | **3.2423** |
| **Server logic total** | **380.842** | **848.877** | **10.4267** |
| Cell-area density, W/mm² | 0.00371 | 0.03978 | 0.00724 |
| Conditional nJ/WB using 5.6886 WB/clock | 66.95 | 149.22 | 1.833 |
| Conditional MIPS/W | 14.94 | 6.70 | 545.59 |

These are deliberately coarse sensitivity numbers. They assume the integrated server can sustain 1 MHz, omit clock distribution and inter-block RC, and use a hypothetical switching distribution. They do not establish complete SoC power. Thermal power density requires a physical floorplan, spatial workload activity and package data. Standalone caches and arbiters do not retire instructions, so an intrinsic IPC, instruction energy or MIPS/W for those units is undefined. Attributing their energy to delivered CPU work requires simultaneous activity traces of the integrated system.

## Detailed routing trial

The smaller eight-hart CLINT/UART block exercised detailed signal routing and extraction independently of the core. The runner used two OpenROAD threads, routing seed 17 and a detailed routing iteration cap of 8. All three trials used 81 clock buffers and 804 sinks.

| Devices block | SKY130 HD | Nangate45 | ASAP7 |
|---|---:|---:|---:|
| Global-route required period, ns | 10.629 | 2.277 | 1.429 |
| Final reported signal wire length, µm | 217,963 | 95,319 | 25,213 |
| Vias | 44,430 | 46,604 | 59,528 |
| Router violations | 16 | 0 | 0 |
| Extracted setup estimate, ns | NA | 2.3054 | 1.404 |
| Extracted setup estimate, MHz | NA | 433.76 | 712.25 |

[SKY130 log](physical/devices-sky130hd.txt) · [Nangate45 log](physical/devices-nangate45.txt) · [ASAP7 log](physical/devices-asap7.txt)

The SKY130 result has [14 spacing errors and two shorts](physical/devices-sky130hd.drc). The first extraction attempt also encountered a missing linked SKY130 HS rule file in the sparse checkout. The pinned rules were located and verified. The runner now skips extraction when violations remain. A separate SKY130 platform-track trial was stopped after its first pass still had 7,224 violations. The router warned about unsupported LEF58 enclosure definitions. Nangate45 and ASAP7 completed OpenRCX extraction and SPEF readback. ASAP7 issued LEF precision and Liberty output timing warnings. Zero violations here means zero reported by this router. Power rails, foundry DRC, LVS, antenna, extraction correlation and signoff remain unverified.

The much larger CPU blocks stopped at global routing for the comparison. A Nangate45 detailed-route attempt was stopped during pin access after preserving the placement and global-route databases. The isolated device clocks cannot be used as CPU clock limits.

## Ten most expensive components by metric

Each column ranks eleven independently mapped blocks by descending cost. Values show one instance. Delay is the isolated required period in ns. Power is total mW under the uniform 1 MHz model. These independent tests locate expensive functions. Summing them would misrepresent the flattened design. The parent CPU and the alternate 128-line cache depth are excluded to avoid duplicate entries. Actual integrated path contributions and workload power by internal block remain unavailable without hierarchical path and switching attribution.

Here cache64 is one 4 KiB cache, muldiv is multiply/divide, pmp is physical memory protection, machine is privileged control with PMP removed, tile is interface logic with the CPU and caches removed, fabric excludes devices and LLC, devices is the timer/UART, sv39 is one translation walker, execute is integer execution, amo is atomic arithmetic and decompress expands compressed instructions.

### SKY130 HD

| Rank | Area, mm² | Delay, ns | Power, mW |
|---:|---|---|---|
| 1 | cache64 1.4607 | muldiv 390.81 | cache64 5.104 |
| 2 | muldiv 0.41097 | cache64 335.98 | pmp 0.25188 |
| 3 | pmp 0.37192 | tile 49.347 | muldiv 0.20584 |
| 4 | machine 0.057312 | fabric 37.937 | machine 0.10615 |
| 5 | devices 0.042327 | sv39 21.956 | devices 0.084091 |
| 6 | tile 0.041684 | machine 21.606 | sv39 0.08127 |
| 7 | sv39 0.033202 | execute 15.907 | fabric 0.030351 |
| 8 | execute 0.031829 | pmp 13.037 | tile 0.029126 |
| 9 | fabric 0.02689 | amo 9.4846 | execute 0.016138 |
| 10 | amo 0.010201 | devices 7.6255 | amo 0.0051467 |

### Nangate45

| Rank | Area, mm² | Delay, ns | Power, mW |
|---:|---|---|---|
| 1 | cache64 0.30736 | muldiv 136.35 | cache64 7.6371 |
| 2 | muldiv 0.082225 | cache64 85.097 | muldiv 1.9436 |
| 3 | pmp 0.076701 | fabric 64.951 | pmp 1.7934 |
| 4 | machine 0.012398 | sv39 27.143 | machine 0.27955 |
| 5 | devices 0.0086006 | tile 26.829 | tile 0.20314 |
| 6 | tile 0.0079401 | pmp 21.7 | devices 0.19026 |
| 7 | sv39 0.0077712 | machine 15.592 | sv39 0.17258 |
| 8 | execute 0.0063252 | amo 5.3342 | fabric 0.15689 |
| 9 | fabric 0.0060933 | execute 5.2058 | execute 0.15354 |
| 10 | amo 0.0021293 | devices 2.2802 | amo 0.051273 |

### ASAP7 RVT

| Rank | Area, mm² | Delay, ns | Power, mW |
|---:|---|---|---|
| 1 | cache64 0.020506 | muldiv 154.75 | cache64 0.13592 |
| 2 | muldiv 0.0070918 | cache64 49.459 | muldiv 0.024059 |
| 3 | pmp 0.0055379 | fabric 16.48 | pmp 0.015568 |
| 4 | machine 0.0008045 | tile 11.029 | machine 0.0034255 |
| 5 | tile 0.00057804 | sv39 7.7161 | devices 0.0025927 |
| 6 | devices 0.00056738 | pmp 6.0599 | sv39 0.0025158 |
| 7 | sv39 0.00049623 | machine 3.8567 | tile 0.0019235 |
| 8 | execute 0.00048118 | amo 2.8558 | fabric 0.0016254 |
| 9 | fabric 0.00039843 | execute 2.7249 | execute 0.0013816 |
| 10 | amo 0.00015055 | devices 1.4456 | amo 0.00037622 |

## Engineering priorities

1. Constrain and time the real cache and translation interfaces. Storage dominates the register-based area scenario. Address fanout, snoop reads and the wide shared response can consume the entire CPU cycle budget. Measure simultaneous cache and fabric activity under private reads and shared writes. Arbitration delays waste clocked cycles even if the processor itself meets setup.
2. Trace the arithmetic path after load repair, preserving signal names and including operand forwarding. The single-cycle quotient network limits setup margins and may switch internally even when its result is unused. Measure glitch activity with delays before budgeting any savings from operand isolation.
3. Inspect PMP address matching, clock sinks and idle activity. PMP is third by isolated area in each library. WFI leaves the clock active. On Nangate45 leakage alone exceeds 95% of arithmetic power at 1 MHz, so suppressing toggles alone would have limited effect at that operating point.
4. Resolve peripheral shorts and spacing, then run full signal and power routing with compatible memory views. Check setup and hold across corners, clock uncertainty, IR drop, electromigration and thermal limits. Until those gates pass, maximum achievable frequency and full-load SoC efficiency remain unavailable.

## Reproduction and audit

Use the [repository setup](../README.md) on Debian 13 x86-64. Keep the suite sequential. The physical runs reuse existing maps and the one-hart stream image. Skip the first two preparation lines when those inputs already exist.

```sh
make setup setup-linux spike setup-server spike-fp
make qual-matrix qual-map
make physical-setup
make physical-map
make physical-power
make physical-route
make physical-results
sha256sum -c reports/physical/inputs.sha256
```

The [setup checksums](../scripts/physical.sha256) pin the OpenROAD executable archive and local dependencies. Platform files use OpenROAD-flow-scripts revision ab3f839e9229a2276ae3d50084233c7431d7bd2b. The analysis ran in batches on WSL. For a single rerun use `make physical-route TECH=nangate45 BLOCK=devices`. Keep other logs in place for the combined export. Inspect the final violation count even if routing exits successfully.

The [exporter](../scripts/physical-results.py) regenerates the CSV, evidence excerpts and [input manifest](physical/inputs.sha256). Preserve the original manifest separately when comparing independent runs. The Markdown is a reviewed snapshot. Raw logs, databases and traces remain under build/physical. Missing CSV entries marked NA indicate unavailable results or quantities without a physical definition at that boundary. The [mapping script](../scripts/physical-map.sh), [STA constraints](../scripts/physical.tcl) and [physical flow](../scripts/physical-road.tcl) define the exact cuts and analysis conditions.
