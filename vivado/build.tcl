set root [file dirname [file dirname [file normalize [info script]]]]
set out [file join $root build]
if {![llength [get_projects -quiet]]} {
    open_project [file join $out hw stopwatch.xpr]
}
if {[file normalize [get_property DIRECTORY [current_project]]] ne [file join $out hw]} {
    error "Open build/hw/stopwatch.xpr first."
}
set impl [get_runs impl_1]
if {[get_property NEEDS_REFRESH $impl]} {
    error "Sources changed. Reset synthesis and implementation in Vivado, then run build.tcl again."
}
if {[get_property PROGRESS $impl] ne "100%" || ![string match "write_bitstream Complete*" [get_property STATUS $impl]]} {
    launch_runs impl_1 -to_step write_bitstream -jobs 4
    wait_on_run impl_1
}
if {![string match "write_bitstream Complete*" [get_property STATUS $impl]]} {
    error "Implementation failed. See the Vivado run log."
}
open_run impl_1
report_utilization -file [file join $out utilization.rpt]
report_timing_summary -file [file join $out timing.rpt]
report_power -file [file join $out power.rpt]
write_hw_platform -fixed -include_bit -force -file [file join $out stopwatch.xsa]
puts "XSA: [file join $out stopwatch.xsa]"
