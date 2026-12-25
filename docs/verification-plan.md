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

Add randomized privileged retirement comparisons, exhaustive compressed decoder legality, walker backpressure and page-table race tests, hardware/software interrupt combinations during AMO stalls, broader architectural suites and complete RVFI formal properties. Test coherence and RVWMO litmus programs before SMP.
