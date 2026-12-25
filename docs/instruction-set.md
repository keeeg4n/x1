# ISA contract

Use the [ratified module table](https://docs.riscv.org/reference/isa/v20250508/unpriv/colophon.html), [RV64I](https://docs.riscv.org/reference/isa/unpriv/rv64.html) and [privileged manual](https://docs.riscv.org/reference/isa/priv/priv-index.html).

Bring-up targets RV64I 2.1 with LP64. Arithmetic wraps, W operations sign extend bit 31, shifts mask to 6 or 5 bits, JALR clears bit zero and only taken transfers check alignment. FENCE serializes by ordered completion. ECALL and EBREAK raise synchronous events. Reject unsupported encodings.

The extended configuration targets M 2.0, A 2.1, C 2.0, Zicsr 2.0, Zifencei 2.0 and Zicntr 2.0. C changes IALIGN to 16. Linux uses the integer LP64 ABI. The privileged implementation targets Machine and Supervisor 1.13 with the limitations in interrupts.md. The optional F/D target uses version 2.2 of both extensions. Zihpm 2.0 event counting is pending. Later B 1.0, V 1.0 (VLEN 256), H 1.0 for KVM.
RV64GC alone leaves RVA22 gaps including bit manipulation and cache management. [RVA23](https://docs.riscv.org/reference/profiles/rva23/_attachments/rva23-profile.pdf) also mandates user vector support. Audit all mandatory user and supervisor features separately before claiming a profile.

## Optional floating point

The X1_FP build targets F 2.2 and D 2.2 with FLEN 64. It implements NaN boxing, arithmetic, fused operations, square root, conversions, comparisons, classification, sign manipulation, moves, memory operations and the four compressed double load/store forms. The register file has 32 independently writable 64-bit registers. Software enables FS before use. fflags, frm and fcsr occupy CSR addresses 1 through 3. Writes and retired FP operations conservatively set FS Dirty, and SD reflects that state. Illegal modes and disabled FP accesses trap. The integer Linux configuration leaves F/D disabled. LP64D context switching and complete extension conformance remain unverified.
