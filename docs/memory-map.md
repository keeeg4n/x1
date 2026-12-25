# Bring-up physical map

| Byte range (hex inclusive) | Access |
|---|---|
| 0000–0fff | Boot ROM, fetch and data reads |
| 10000–13fff | SRAM, data only, 16 KiB |
| 10000000 | UART TX byte write stalls on full, RX byte read faults on empty |
| 10000001 | Byte status bits 0 idle, 1 TX space, 2 RX available, 3 overrun, 4 framing error |
| 10000008 | 64-bit timer read, cycles since reset |
| 10000010 | 64-bit GPIO output latch read/write |
| 10000018 | 64-bit timer compare read/write, reset all ones |

All other accesses fault. No aliases. Stack descends from 14000 hex. Reserve 0x80000000 onward for future DRAM.

## Linux simulation map

| Base (hex) | Device |
|---|---|
| 00001000 | 4 KiB reset window |
| 02000000 | Hart 0 MSIP |
| 02004000 | MTIMECMP |
| 0200bff8 | MTIME, one tick per simulated cycle |
| 10000000 | Polling 8250 register model, byte stride |
| 80000000 | RAM and OpenSBI load address |
| 80200000 | Linux Image |
| 82200000 | Device tree |
| 83000000 | External initramfs |

RAM_MIB defaults to 512. The runner patches the memory size and exact archive end in the DTB. It accepts 64–2048 MiB subject to host resources. Only recorded configurations have boot evidence. The device timebase is a simulation convention.
