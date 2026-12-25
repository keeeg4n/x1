# Measurement protocol

Research goals only, eight cores at 2.5–3.2 GHz and 35–65 W on an advanced process. Compare M1 on identical inputs with checksums, compiler flags, repetitions, thermal state and matched power boundaries. Report jobs/s and joules/job. Separate RTL cycles, FPGA clocks, extracted estimates and silicon. Track IPC, CPI, stall reasons, branch penalties, miss rates, bandwidth and scaling as features arrive. Boot includes serial waits. Defer STREAM, kernel builds and databases until supported.

## Cached RTL comparison

Use make benchmark-server with the same shared.S binary for both one-hart measurements, 64 MiB of simulated RAM and three wait cycles per external request. The completion boundary is the final mailbox update. The bypass run took 6,079 clocks and the cached run took 1,884. Both reached 736 WB retirements. The loop mixes atomic updates with two addresses separated by 4 KiB that conflict in L1 and reuse L2. The multi-hart cases change total work and synchronization, so they do not measure fixed-work speedup. See [raw counters](../reports/server-benchmark.txt) and [definitions](server.md).
