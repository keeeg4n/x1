# Verification gates

Run make verify-all after installing the pinned tools. Every failed build, test, signature comparison or simulation deadline must return nonzero. Save the failing program and seed before changing RTL.

| Target | Observations |
|---|---|
| make regression | Original RV32, lint, RV64I, C boot UART pins, faults, randomized arithmetic and memory waits, privileged programs, PMP, Sv39, selected Yosys SAT properties and generic synthesis |
| make arch | Spike and Icarus execution of identical ELF payloads, exact retirement order, PC, encoded instruction, destination register and write data |
| make machine-tests | Additional upstream RV64MI mcsr, zicntr, pmpaddr and instret_overflow programs |
| make synth-extended | Coarse synthesis and structural checks of the PRIV/EXT/C core |
| make run-linux | Verilator boot log, userspace ECALLs, PID and filesystem checks, serial command and response |

## Architectural testing

Use make spike to fetch and build the pinned reference and sources. No upstream instruction body is patched. verification/arch supplies the linker, entry and completion convention. The reference starts in its own reset code. Comparison begins at the common ELF entry at 0x80000000 and runs through the tohost store. The tests check every writeback destination, including x0 suppression. Memory operations are further checked through self-checking code and signature data. The interface is a subset of RVFI, with no full memory trace.

- The 50 RV64I sources in the pinned riscv-arch-test I directory each enable TEST_CASE_1. Both engines must produce the same final signature between the ELF symbols begin_signature and end_signature. C is disabled for this suite. These are differential results with an x1 harness, outside a certification run.
- The riscv-tests group covers 54 RV64UI programs including fence_i, 13 RV64UM, 19 RV64UA and one RV64UC. The transparent misalignment test ma_data is incompatible with the trapping execution environment. Directed trap tests verify misaligned data behavior separately.
- Select subsets with make arch SUITES="i m a c act". Use the same source pins across comparisons. Keep privileged and Linux tests independent of the bare-metal Spike harness.

## Remaining coverage

Add randomized privileged retirement comparisons, exhaustive compressed decoder legality, walker backpressure and page-table race tests, hardware/software interrupt combinations during AMO stalls, broader architectural suites and complete RVFI formal properties. Expand SMP coherence and RVWMO litmus testing.

## Cached server checks

Run make test-server for the private and shared cache paths. Test both settings of CACHE and compare the one-hart retired count. Check grant stability during delayed transfers, error and success termination, invalidation, AMO exclusion and a redirected read. Eight harts increment independent shared words using AMO and LR/SC, then check totals at a barrier. Another program circulates a token with fences and checks every contributor's byte. Repeat with memory delay seeds 17, 983 and 2026. Check real serial output through make check-server.

Run make test-fp for the 11 RV64UF and 12 RV64UD upstream programs and a generator seeded with 0x5846. Compare PC, instruction, integer destination and value, plus the ordered FP register writes with their PC and bit pattern. Sequences read flags back through CSRs. This includes the regression for negative single-precision square root as the divider's first operation. Run make server-fp for cached FP execution with delayed loads and stores. These tests leave formal floating-point equivalence and OS context switching open.

Make formal-cache uses Yosys SAT with two independent two-set caches, four aliasing line addresses, one replicated symbolic data bit, arbitrary concurrent fills and a broadcast writer. It first witnesses a shared hit. For eight steps including initial reset it proves each hit equals the last committed backing value. This bounded property excludes the core, arbitration and liveness.
