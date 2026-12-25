# Interconnect

Choose Wishbone B4 Classic semantics for initial data transfers. Single master, implicit CYC=STB=request, byte address, 64-bit lanes with SEL, WE and stable payload until ACK or ERR. No retry or bursts. Local devices terminate immediately except bounded UART serialization. Reset aborts transactions. Add a timeout bridge for external devices and round-robin grant held to termination for DMA.
AXI4 split channels require separate ordering and backpressure verification but suit future burst DRAM IP. TileLink-C supports probes and grants for coherent clients at greater verification cost. Keep coherence off the peripheral path.

The Linux model uses separate combinational PTE ports and fetch plus the existing blocking data port. A page-table read can complete in one simulated cycle. All simulated devices are host models. There is no DMA or competing master. The two beats of an AMO must stay exclusive in any future shared interconnect.

## Server memory port

The server fabric is a custom single-outstanding ready/valid port. Round-robin arbitration holds a transfer until completion. A pending read retains its original address when a branch redirects. Only a matching live request receives the response. An AMO holds exclusive access from its read through the following write. Reset cancels outstanding traffic. The adapter must supply eventual termination.

| Signal | Contract |
|---|---|
| mem_valid, mem_write, mem_addr | Live transfer, direction and 64-bit byte address |
| mem_wdata, mem_sel | 64-bit store data and eight byte strobes relative to address rounded down to eight bytes |
| mem_line | 512-bit read response for address rounded down to 64 bytes, lowest address in bits 7 through 0 |
| mem_ready, mem_error | Complete on the rising edge. An error terminates with fault and suppresses writes and refills. Keep error low while waiting. |
| ipte_addr, dpte_addr | One physical address per hart and walker, hart zero in the least significant 64 bits |
| ipte, dpte, ipte_err, dpte_err | Same-cycle aligned 64-bit read data and address errors. No latency negotiation. |

The fabric routes CLINT and UART internally. Page-table ports require a coherent multiport memory implementation or a future serialized walker adapter before connecting conventional DRAM. There is no DMA master, timeout or AXI protocol claim.
