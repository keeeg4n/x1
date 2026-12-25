# x1 | Eight-core Verilog research prototype

The Apple M1 reference is its four-plus-four CPU organization only
(https://www.apple.com/sg/business/mac/pdf/Apple-at-Work-M1-Overview.pdf).
No Apple IP or binary compatibility. Width is the only distinction between
these two core classes. Lower energy on narrow cores is an untested hypothesis.

## Reproduce from this directory
Node 20+ regenerates demo.hex and checks the small software model.
Icarus runs the independent RTL testbench. Yosys checks elaborated logic and
exports generic JSON with abstract memories. Optional GitHub Actions workflow
rtl.yml can be placed in .github/workflows with project files at repo root.

    node model.js
    iverilog -g2012 -Wall -s tb -o sim x1.v tb.sv
    vvp sim
    yosys -s check.ys

Only Node was run during creation. Expect PASS from simulation if correct.
No HDL compilation, synthesis, timing closure, power analysis or layout verified.

## Programming
Use synchronous active-high reset. Load each instruction word by driving
rst=we=1 and word addr and data before a rising clock edge. Load all reachable
words. Deassert both signals to start all cores at byte PC 0. No external
clock/reset conditioning. Per-core bit n gives done and fault. Read slice
[32*n +: 32] of results (x10), cycles and retired after done. Reset clears
registers except x10 (core ID), leaves memories unchanged. No data sharing.
Each core has private 1 KiB little-endian data RAM starting at 0. Initialize
before reading. Code is a separate shared 1 KiB multi-read store.

RV32I-style base integer arithmetic, shifts, comparisons, loads, stores,
branches, LUI/AUIPC, JAL/JALR. FENCE is inert. EBREAK halts without retiring.
ECALL, unsupported opcodes, bad fetches and misaligned accesses halt with
fault. Out-of-range aligned jump destinations fault on the next fetch.
No privileged traps, interrupts, CSRs, virtual memory, FP, atomics or OS.
No formal ISA compliance claim. No shared cache, GPU, external DRAM or I/O
beyond the host loader and status interface.

## Experiment
Each core increments four independent accumulators by 1,2,3,4 for 100
iterations, sums them, stores and reloads the sum, then adds its ID.
Cores 0-3 allow two consecutive ADD/ADDI operations with no RAW or WAW
conflict. Both read pre-cycle register state. Cores 4-7 issue one at a time.
The model implements only demo operations and assumes ideal memory.
Expected x10=1000..1007. Each retires 607 instructions. Including halt,
wide takes 406 cycles and narrow takes 608. The initial counter setup pairs
with the first increment. 202 pairs save 202 cycles. All eight finish by
cycle 608. This is a best-case arithmetic demonstration, not an M1 score.
The testbench also checks dependency serialization, misalignment and illegal
opcode handling.

## Physical feasibility
The combinational instruction fetch, decode, register reads, ALU and RAM
path is long. This design has no credible GHz target. Multiport memory can
map to replicated memories or large muxes. For FPGA implementation replace
these with synchronous banked or replicated memory, pipeline reads, add
stalls and flushes, then retest. A board needs a host bridge and pin/clock
constraints. ASIC work requires a cell library, SRAM macros, timing
constraints, floorplan, routing, extraction, STA, DRC and LVS.

To compare with M1, port the same integer kernel to both targets, use a
fixed input and checksum, then measure completed jobs/s and joules/job
at the same system boundary. Include idle baseline, thermal state and
repeated trials. Compare narrow and wide after place and route at achievable
clocks. A 608/406 cycle ratio alone says nothing about energy or M1 speed.
