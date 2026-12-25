# Continuing x1

Read STATUS.md, ROADMAP.md and the relevant docs before editing. Keep the root RV32 experiment reproducible. Use rtl/*/*.sv for synthesizable modules, synchronous active-high reset and explicit widths. Separate test-only models under verification. Update the memory map alongside firmware and RTL changes.

Reproduce a hardware failure in a retained test before fixing it. Run make doctor and make regression, then update STATUS.md and ROADMAP.md. Preserve the independent banner fixture and serial pin decoder. Record tool versions, seeds and the boundary of each measurement. Never infer timing, power, profile compliance or Linux support from a smoke test. Review IP licensing before import. Do not push, publish or submit for fabrication.

The Linux configuration uses core with PRIV=1, EXT=1, C=1 and RESET_PC=0x1000. Keep the default RV64I path and its halt-on-fault tests. The Linux model and boot checks live in simulation/ and scripts/. After architectural changes run make verify-all with the tools prepared as in README. The short make regression leaves Spike and Linux out. Do not run two make arch instances in parallel because they share build/arch/image.hex. Keep the upstream sources pinned and preserve failing inputs. Save fresh console and synthesis evidence after changing hardware or boot artifacts.
