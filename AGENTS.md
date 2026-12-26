# Continuing x1

Read STATUS.md, ROADMAP.md and the relevant docs before editing. Keep the root RV32 experiment reproducible. Use rtl/*/*.sv for synthesizable modules, synchronous active-high reset and explicit widths. Separate test-only models under verification. Update the memory map alongside firmware and RTL changes.

Reproduce a hardware failure in a retained test before fixing it. Run make doctor and make regression, then update STATUS.md and ROADMAP.md. Preserve the independent banner fixture and serial pin decoder. Record tool versions, seeds and the boundary of each measurement. Never infer timing, power, profile compliance or Linux support from a smoke test. Review IP licensing before import. Do not push, publish or submit for fabrication.

The Linux configuration uses core with PRIV=1, EXT=1, C=1 and RESET_PC=0x1000. Keep the default RV64I path and its halt-on-fault tests. The Linux model and boot checks live in simulation/ and scripts/. After architectural changes run make verify-all with the tools prepared as in README. The short make regression leaves Spike and Linux out. Do not run two make arch instances in parallel because they share build/arch/image.hex. Keep the upstream sources pinned and preserve failing inputs. Save fresh console and synthesis evidence after changing hardware or boot artifacts.

Keep v0.2.0 reproducible through make verify-all. For server changes run make test-server formal-cache and make synth-server HARTS=8. Run make check-server HARTS=1 and HARTS=8 separately after server boot changes. Preserve pin-decoded logs, input hashes and the independent CPU-count checks. Scripts share build/server, so avoid simultaneous image builds. For F/D changes use make test-fp server-fp synth-fp after make setup-server spike-fp. Keep the dedicated FP Spike checkout separate. Record the exact cache sizes, memory delay, seed and hart count alongside benchmark data. Do not attribute single-hart FP results to the integer SMP boot.

## GitHub issue workflow

Use the [tracking guide](docs/issue-tracking.md) and the existing keeeg4n/x1 tracker. These instructions authorize routine issue creation, linking and status maintenance for this repository. They do not grant general permission to push code, publish releases or submit hardware for fabrication.

- Before implementation, inspect the relevant parent, search open and closed GitHub issues by subsystem, symptom and aliases, and read recent discussion. Reuse matching tickets. If access fails, report the gap and retain a local draft instead of creating duplicates.
- Reference the relevant issue number in commits and pull requests. Keep research, implementation and verification outcomes distinct. Link each new hardware feature to a separate verification ticket, creating one if needed. Cross-link dependencies and update the parent checklist.
- Record newly discovered defects as issues with sanitized reproducers. Retain a failing test before fixing RTL. File actionable paper findings as research issues after verifying title, authors, year and primary source. Link the proposed experiment to implementation and testing tickets.
- Update issue status when work starts, blocks, enters testing or review, and ends. If a project is available keep it in sync. Explain blockers and leave unfinished work open.
- Preserve existing regressions. Before closing, attach reproducible evidence, commands, revision, configurations, tool versions, seeds, expected and actual results, limitations and linked verification outcomes. Never close a ticket merely because RTL was written.
- Never publish credentials, private correspondence, confidential data, restricted technology files or unauthorized IP. Review logs and attachments for sensitive content. Keep large traces and local automation state outside Git.
