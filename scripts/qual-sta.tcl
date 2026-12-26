read_liberty $::env(LIB)
read_verilog $::env(OUT).v
link_design $::env(TOP)
create_clock -name cpu -period $::env(PERIOD) [get_ports clk]
foreach input [all_inputs] {
    if {[get_name $input] ne "clk"} { set_input_delay 0 -clock cpu $input }
}
set_output_delay 0 -clock cpu [all_outputs]
report_checks -path_delay max -digits 4
set_power_activity -global -activity 0.1 -duty 0.5
report_power
