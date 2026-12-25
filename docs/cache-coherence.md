# Memory hierarchy

Start uncached. Next evaluate 4 KiB two-way split L1s with 64-byte lines, invalid reset, per-set round robin and blocking fill. Write allocate and write back dirty victims before reuse. Never allocate MMIO. Drain stores and invalidate instruction lines on FENCE.I.
Scale to 64 KiB each L1, private 1 MiB L2 and shared 16 MiB L3. Use directory MESI to avoid broadcast traffic. Serialize per line, track sharers and sole dirty owner, collect invalidation acknowledgments before granting write permission and forward modified data before downgrade. Clear line reservations on conflicting writes and SC. Test eviction races, DMA visibility and forward progress before SMP.
