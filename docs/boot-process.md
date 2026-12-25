# Boot paths

## Small SoC

Link constants at zero, initialize sp, clear BSS and call freestanding C. Exercise SRAM, compare, timer and GPIO. Emit 8N1 UART bytes and stop at EBREAK. The testbench decodes the serial pin.

## Linux simulation

1. The host loads Debian OpenSBI generic fw_jump, a cross-built kernel Image, DTB and initramfs. The simulator implements zero-filled RAM, combinational instruction and walker reads, single-master data transfers, a CLINT subset and a polling 8250 register model.
2. The reset stub passes hart ID zero and the DTB in a0/a1 and jumps to OpenSBI at 0x80000000. Firmware probes CSRs and configures PMP, interrupts and delegation. Expected traps include probes of absent extensions.
3. OpenSBI jumps directly into Linux at 0x80200000 in S mode. Linux enables Sv39, discovers memory and starts the timer and serial console. U-Boot remains a future integration.
4. Linux extracts the initramfs and starts /init. Buildroot builds the generic skeleton and a custom external RV64IMAC LP64 package. The kernel gen_initramfs tool packages that target tree with a /dev/console node. PID 1 reads /etc/issue, checks its PID, calls uname and reads commands. This is a minimal command loop with uname and help, without BusyBox or a POSIX shell.
5. The boot check sends uname after the first prompt and requires the echoed command, two matching kernel identifications, a second prompt and user ECALLs. Failure to reach them within the cycle bound fails the test.

The boot uses the Verilated core and behavioral devices. Linux warns about a missing UART IRQ and falls back to polling. The separate RTL UART is tested under make sim. A physical platform still needs a memory controller and platform devices.

## SMP and BusyBox

Use the [server runner](server.md) for the separate SMP kernel, per-hart reset entry, serial pin driver and BusyBox shell. Its regression checks the kernel SMP report, then queries sysfs and procfs in userspace. Preserve the original PID 1 test independently.
