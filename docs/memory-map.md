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

## Cached server

The server uses the Linux map above. CLINT MSIP is a 32-bit register at 0x02000000 + 4 × hart, with bit zero writable. MTIMECMP is a 64-bit register at 0x02004000 + 8 × hart, reset to all ones. Shared MTIME at 0x0200bff8 resets to zero and advances once per clock. The UART accepts byte accesses at 0x10000000 through 0x10000007. Offsets 0 and 1 select RBR/THR and IER or the divisor latches with LCR bit 7 set. Offsets 2 through 7 expose interrupt identification, line control, modem control, line status, modem status and scratch. The UART uses fixed framing and divisor. Unknown addresses fault. SERVER_MIB sets both DTB size and backing storage.

### Qualification payloads

These simulation-only bare-metal runs reuse cached server RAM. Reset enters code at 0x80000000. C images must end by the completion mailbox at 0x80010000 and use a descending stack from 0x80100000. Assembly tests reuse this mailbox, reserving offsets 64 through 192 for synchronization. The streaming sum reads 64 KiB at 0x80020000. Fenced pairs use separate 64 KiB windows starting there. The edge test compares the final line of the selected RAM with 0x8003ffc0. These reservations apply independently per image. Linux retains its original layout.
