# Trust boundary

Bring-up runs trusted ROM only. No isolation or secure boot claim. Before untrusted execution require locked firmware PMP ranges, supervisor page protection, default-deny IOMMU mappings and disabled production debug. Test denied accesses for absence of side effects including speculative device reads. Define key provisioning and rollback policy before field updates.

The privileged core implements 16 PMP entries, 4-byte granularity, OFF/TOR/NA4/NAPOT, lower-index priority, full-access coverage and lock protection including the preceding TOR bound. M bypasses unlocked permissions. S/U unmatched requests fail. Walkers use supervisor read permissions. Untrusted deployment remains out of scope. The simulation exposes physical memory to the host and has no authenticated boot.
