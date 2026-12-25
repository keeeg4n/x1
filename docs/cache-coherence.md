# Memory hierarchy

The server uses physically indexed, physically tagged 64-byte lines. I_LINES and D_LINES default to 64 each (4 KiB), L2_LINES to 256 (16 KiB per hart) and L3_LINES to 1024 (64 KiB shared). Each count must be a power of two at least two. Every line is invalid or clean. Reset clears validity. Index conflicts replace the old line. There is no inclusion requirement between levels.

A data request takes precedence over an instruction miss. Successful reads fill upward. Writes use write-through with no allocation and invalidate matching lines at all levels, including the writer's private caches. Simultaneous invalidation of the incoming line suppresses refill. A simultaneous hit can observe the old value before the write becomes visible. PTW reads see backing memory directly. MMIO cannot allocate a cache line. FENCE.I flushes younger instructions. Fetches crossing a line join two halfwords.

The shared bus serializes writes. A successful AMO read holds arbitration through the write. LR reserves a physical address and width. SC checks both. Any committed write to the reserved line broadcasts a conflict, including a competing write at LR completion. SC, local stores and trap entry clear reservations. Backpressure alone preserves a pending SC.

The regression includes false sharing, fenced producer/consumer transfers, LR/SC retry loops, AMO contention, conflicting tags, canceled speculative fetches and stalled transfers. This is a snooping protocol with directed and randomized-latency tests. Formal coherence and full RVWMO validation remain pending. Study directory MESI with tracked sharers and exclusive dirty ownership before moving to write-back and the 64 KiB / 1 MiB / 16 MiB targets.
