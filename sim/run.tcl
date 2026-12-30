if {[llength [get_projects -quiet]]} {error "Close the current project first."}
set root [file dirname [file dirname [file normalize [info script]]]]
set simdir [file join $root simulation]
if {[file exists [file join $simdir tb.xpr]]} {
    open_project [file join $simdir tb.xpr]
} else {
    create_project tb $simdir -part xc7a35ticsg324-1L
    add_files -norecurse [file join $root rtl stopwatch_ip.vhd]
    add_files -fileset sim_1 -norecurse [file join $root sim tb_stopwatch.vhd]
    set_property file_type {VHDL 2008} [get_files *.vhd]
    set_property top tb_stopwatch [get_filesets sim_1]
    set_property xsim.simulate.runtime {0 ns} [get_filesets sim_1]
}
launch_simulation -simset sim_1 -mode behavioral
add_wave /tb_stopwatch/dut/elapsed /tb_stopwatch/dut/lap /tb_stopwatch/dut/running
add_wave /tb_stopwatch/dut/presses /tb_stopwatch/dut/lap_sequence /tb_stopwatch/dut/wrapped
run all
