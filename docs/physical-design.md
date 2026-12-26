# Implementation configurations

Simulation uses inferred arrays. FPGA path requires synchronous block RAM, synchronized reset release, board clock constraints and UART divisor selection. No board selected.
For open PDK trials start with UART on SKY130 via LibreLane and OpenROAD. Map cells, check equivalence, constrain clocks and IO, floorplan macros and power grid, place, build CTS, route and extract. Check setup/hold across corners with OpenSTA, activity power, KLayout/Magic DRC and Netgen LVS before reviewing GDS.
Commercial targets separately require SRAM compilers, PLL, DDR and PCIe PHYs, pads, ESD, scan, MBIST, package and foundry signoff. No advanced frequency inference from SKY130.

Use make synth-server HARTS=8 and make synth-fp for separate structural checks. These stop before Yosys fine mapping. The counters, multiplier partial products, iterative divider, wide caches and memory ports remain structural logic or arrays. No frequency, area or power characterization follows from these counts.
