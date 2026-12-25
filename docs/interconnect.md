# Interconnect

Choose Wishbone B4 Classic semantics for initial data transfers. Single master, implicit CYC=STB=request, byte address, 64-bit lanes with SEL, WE and stable payload until ACK or ERR. No retry or bursts. Local devices terminate immediately except bounded UART serialization. Reset aborts transactions. Add a timeout bridge for external devices and round-robin grant held to termination for DMA.
AXI4 split channels require separate ordering and backpressure verification but suit future burst DRAM IP. TileLink-C supports probes and grants for coherent clients at greater verification cost. Keep coherence off the peripheral path.

The Linux model uses separate combinational PTE ports and fetch plus the existing blocking data port. A page-table read can complete in one simulated cycle. All simulated devices are host models. There is no DMA or competing master. The two beats of an AMO must stay exclusive in any future shared interconnect.
