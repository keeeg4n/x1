# x1 architecture contract

One little-endian RV64 hart has 32 integer registers, hardwired x0 and byte addresses. Synchronous active-high reset clears pipeline validity, general registers and pending work, selects M mode and disables translation. SRAM contents are unspecified across reset. Data must be naturally aligned. See [ISA](instruction-set.md) and [traps](interrupts.md).

| Configuration | Entry | Behavior |
|---|---|---|
| Root x1.v | 0 | Historical independent RV32 experiment |
| x1_soc | 0 | RV64I boot ROM, 4-byte instructions, timer interrupt subset and synchronous fault stops |
| Verilated core with PRIV, EXT and C | 0x1000 | RV64IMAC, 2-byte instruction alignment, M/S/U, PMP and Sv39 |

The Linux simulation uses the same in-order datapath as the small SoC. A separate host memory model supplies instructions, page-table reads, data and device responses. The CPU executes every reset, firmware, kernel and userspace instruction. ROM addresses and device maps differ by configuration. See [boot](boot-process.md).

## Address translation

Sv39 uses three levels of 512 little-endian 64-bit PTEs. Check sign extension of bit 38, reject invalid and reserved encodings and enforce 1 GiB and 2 MiB leaf alignment. Check R/W/X, U, SUM, MXR and MPRV. Missing A or required D raises a page fault for software management. No hardware A/D writes. The physical address limit is 48 bits. Unsupported satp modes retain the old setting. The current ASID field has 16 bits. SFENCE.VMA and satp accesses conservatively invalidate all translations. No inter-hart shootdowns.

## Server target

Scale from one to two, four and eight identical harts with contiguous IDs under RVWMO. Add coherent caches, LP64D, Sv48 and virtualization only after their respective tests. No profile, frequency or energy claim follows from the boot result.
