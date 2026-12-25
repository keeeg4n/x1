# Privileged execution

The Linux configuration applies exceptions at MEM. Older WB drains exactly once and younger instructions are discarded. A request already waiting for acknowledgment completes before interrupt recognition. Synchronous trap entry saves the faulting instruction address, cause and trap value. Interrupt entry saves the next instruction to execute. For a fault on the second half of a page-straddling instruction the saved PC identifies the instruction and the trap value identifies the second half.

Machine interrupt sources are software, timer and external inputs. MEI precedes MSI then MTI, followed by the eligible supervisor sources SEI, SSI and STI. Direct vectors use the aligned base. Vectored interrupts add four times the cause number. Synchronous exceptions always use the base. medeleg and mideleg only delegate traps originating below M. Entry saves previous privilege and interrupt enable and clears the destination enable. MRET and SRET restore these fields. The baseline treats WFI as a no-op. In server builds WFI serializes the pipeline and pauses fetch until a locally enabled interrupt is pending. CLINT provides per-hart software and timer sources. MSIP can wake a parked hart while global interrupts are masked.

## Implemented CSR groups

- Machine identification, misa, mstatus, mie, mip, mtvec, medeleg, mideleg, mscratch, mepc, mcause, mtval, mcounteren, mcountinhibit, mcycle, minstret, menvcfg, pmpcfg0/2 and pmpaddr0–15.
- Supervisor sstatus, sie, sip, stvec, sscratch, sepc, scause, stval, scounteren, senvcfg and satp.
- User cycle, time and instret under counter enable controls. Writes to read-only CSRs trap. CSRR[S/C] and immediate variants suppress writes when the source field is zero.
- Unsupported environmental options and machine performance event slots read zero. No programmable performance events, floating-point status, debug module or hypervisor state.

The base SoC retains its diagnostic halt interface for synchronous faults and EBREAK. See [machine specification](https://docs.riscv.org/reference/isa/priv/machine.html) and [supervisor specification](https://docs.riscv.org/reference/isa/priv/supervisor.html). Directed tests cover the supported paths. Exhaustive WARL and interrupt interleaving validation remains open.
