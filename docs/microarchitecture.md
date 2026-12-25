# In-order implementation

IF reads ROM asynchronously. ID decodes two sources and bypasses simultaneous WB. EX resolves control flow and forwards the youngest matching nonzero destination from MEM then WB. Hold IF/ID and insert an EX bubble on load use. Redirect kills both younger slots. MEM uses one blocking transfer. Hold earlier stages during waits and drain WB once. MEM fault takes priority over EX redirect. WB commits register state and counts instructions. Stores become visible on successful MEM completion, so interrupts must respect that boundary. Carry valid bits through every stage.
Future synchronous RAM needs a response stage. Keep this implementation as the reference before experimenting with two-wide rename, scheduling and in-order ROB commit.

## Extended core

Expand integer C instructions before ID, retain the encoded instruction for retirement and advance links by two or four bytes. For a 32-bit fetch at page offset 4094, buffer the first half and independently translate and protect the next. Discard partial fetch state on redirects. The combinational multiplier and divider favor clear reference behavior and have no timing closure claim.

AMOs hold MEM through a read followed by a write and return the original sign-extended word or doubleword. LR records physical address and width. SC returns failure without a write on a mismatch. Stores, trap entry and SC clear the reservation. In-order completion serializes aq/rl in this single-master configuration. A shared bus would require exclusion and external invalidations.

Each translation port has an eight-entry direct-mapped TLB and a blocking walker with one combinational PTE read per level. A superpage is cached as the selected 4 KiB subpage. Recheck permission on each hit. Instruction misses inject bubbles while older operations drain. Data walks block MEM. Apply PMP to page-table reads and translated addresses. Serializing changes squash speculative fetch state.

## Server and F/D paths

The server core stalls fetch independently of a blocking MEM access and combines halfwords across a line or page boundary. SC retains the reservation through wait cycles. Committed snoops kill reservations to the affected line. See [cache protocol](cache-coherence.md).

With X1_FP the execute stage computes FP addresses using the integer LSU and captures integer operands for conversions. MEM reads the FP register file and selects the single or double HardFloat lane. The iterative divider/square root holds the pipeline until output valid. Normal results, integer conversions and loads commit only at the exception-free boundary. Integer destinations forward through WB with a use interlock. Special-case divide and square-root results are selected explicitly so a first exceptional operation cannot propagate an uninitialized iterative remainder into the NaN encoding.
