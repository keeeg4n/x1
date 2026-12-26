set tech $::env(TECH)
set block $::env(BLOCK)
set q build/physical
set out $q/$block-$tech
if {[info exists ::env(TRACK_TRIAL)]} {append out -tracks}
set p build/qual/orfs/flow/platforms/$tech
set period 1000
switch $tech {
    sky130hd {
        set lib $p/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
        set lefs {sky130_fd_sc_hd.tlef sky130_fd_sc_hd_merged.lef}
        set site unithd
        set ties {sky130_fd_sc_hd__conb_1/HI sky130_fd_sc_hd__conb_1/LO}
        set layers met1-met5
        set pins {met3 met2}
    }
    nangate45 {
        set lib $p/lib/NangateOpenCellLibrary_typical.lib
        set lefs {NangateOpenCellLibrary.tech.lef NangateOpenCellLibrary.macro.mod.lef}
        set site FreePDK45_38x28_10R_NP_162NW_34O
        set ties {LOGIC1_X1/Z LOGIC0_X1/Z}
        set layers metal2-metal10
        set pins {metal3 metal4}
    }
    asap7 {
        set lib build/qual/asap7.lib
        set lefs {asap7_tech_1x_201209.lef asap7sc7p5t_28_R_1x_220121a.lef}
        set site asap7sc7p5t
        set ties {TIEHIx1_ASAP7_75t_R/H TIELOx1_ASAP7_75t_R/L}
        set layers M2-M7
        set pins {M4 M5}
        set period 1000000
    }
}
if {[info exists ::env(TARGET100)]} {
    read_db $out.gr.odb
    read_liberty $lib
    create_clock -period [expr {$period / 100.0}] -name cpu [get_ports clk]
    set_input_delay 0 -clock cpu [all_inputs -no_clock]
    set_output_delay 0 -clock cpu [all_outputs]
    set_propagated_clock [all_clocks]
    source $p/setRC.tcl
    estimate_parasitics -global_routing
    report_checks -path_delay max -digits 5
    report_checks -path_delay min -digits 5
    exit
}
if {[info exists ::env(PLACED)]} {
    read_db $out.gr.odb
    read_liberty $lib
    create_clock -period $period -name cpu [get_ports clk]
    set_propagated_clock [all_clocks]
    source $p/setRC.tcl
    puts "Footprint [ord::get_die_area]"
    estimate_parasitics -placement
    read_saif -scope core $q/$tech.$::env(SAIF).saif
    report_activity_annotation
    report_power -digits 6
    exit
}
foreach lef $lefs {read_lef $p/lef/$lef}
read_liberty $lib
set netlist build/qual/$block-$tech
if {$block eq "core"} {append netlist -fast}
read_verilog $netlist.v
link_design $block
create_clock -period $period -name cpu [get_ports clk]
set_input_delay 0 -clock cpu [all_inputs -no_clock]
set_output_delay 0 -clock cpu [all_outputs]
if {[info exists ::env(SAIF)]} {
    read_saif -scope core $q/$tech.$::env(SAIF).saif
    report_activity_annotation
    report_power -digits 6
    exit
}
if {[info exists ::env(VCD)]} {
    read_vcd -scope {TOP/server/harts[0]/hart/cpu} $q/$::env(VCD).vcd
    report_activity_annotation
    report_power -digits 6
    exit
}
foreach tie $ties {insert_tiecells $tie}
initialize_floorplan -utilization 35 -aspect_ratio 1 -core_space 2 -site $site
if {$tech eq "asap7"} {
    source $p/openRoad/make_tracks.tcl
} elseif {[info exists ::env(TRACK_TRIAL)]} {
    source $p/make_tracks.tcl
    set_global_routing_layer_adjustment met1-met5 0.2
} else {make_tracks}
source $p/setRC.tcl
set_routing_layers -signal $layers
place_pins -hor_layers [lindex $pins 0] -ver_layers [lindex $pins 1]
global_placement -density 0.52
estimate_parasitics -placement
repair_design
detailed_placement
clock_tree_synthesis
set_propagated_clock [all_clocks]
detailed_placement
check_placement
write_db $out.placed.odb
estimate_parasitics -placement
report_design_area
report_checks -digits 5
report_power -digits 6
global_route -congestion_iterations 20
estimate_parasitics -global_routing
write_db $out.gr.odb
report_checks -digits 5
report_power -digits 6
if {$block eq "core"} {exit}
detailed_route -output_drc $out.drc -droute_end_iter 8 -or_seed 17
write_def $out.def
if {[file size $out.drc] > 0} {
    puts "Unresolved routing violations in $out.drc. Excluding extraction."
    exit
}
set rules $p/rcx_patterns.rules
if {$tech eq "sky130hd" && ![file exists $rules]} {
    set rules $q/sky.rules
    exec git -C build/qual/orfs show HEAD:flow/platforms/sky130hs/rcx_patterns.rules > $rules
}
define_process_corner -ext_model_index 0 X
extract_parasitics -ext_model_file $rules
write_spef $out.spef
read_spef $out.spef
report_checks -digits 5
report_power -digits 6
