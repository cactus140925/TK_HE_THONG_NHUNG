# Run from a clean Vivado Tcl Console or with vivado -mode batch -source.
if {[llength [get_projects -quiet]]} {error "Close the current project first."}
set root [file dirname [file dirname [file normalize [info script]]]]
set out [file join $root build]
set target xc7a35ticsg324-1L
if {![llength [get_parts -quiet $target]]} {error "Install 7 Series support for $target"}
if {[file exists $out]} {error "Rename the existing build directory first, or open build/hw/stopwatch.xpr"}
set repo [file join $out ip_repo]
set rtl [file join $root rtl stopwatch_ip.vhd]
create_project stopwatch_ip [file join $out package] -part $target
set_property target_language VHDL [current_project]
add_files -norecurse $rtl
set_property top stopwatch_ip [current_fileset]
update_compile_order -fileset sources_1
ipx::package_project -root_dir $repo -vendor ttcs.local -library user -taxonomy /UserIP -import_files -set_current true
set core [ipx::current_core]
set_property name stopwatch_ip $core
set_property version 1.0 $core
set_property display_name {Stopwatch IP - Start Stop Lap Reset} $core
set intf {}
foreach iface [ipx::get_bus_interfaces -of_objects $core] {
    if {[string match "xilinx.com:interface:aximm:*" [get_property BUS_TYPE_VLNV $iface]]} {
        lappend intf $iface
    }
}
if {[llength $intf] != 1} {error "Expected one AXI slave. Check X_INTERFACE_INFO in stopwatch_ip.vhd"}
set ifname [get_property NAME $intf]
set_property interface_mode slave $intf
ipx::associate_bus_interfaces -busif $ifname -clock s_axi_aclk $core
set maps [ipx::get_memory_maps -of_objects $core]
if {![llength $maps]} {set maps [ipx::add_memory_map $ifname $core]}
set_property slave_memory_map_ref [get_property NAME $maps] $intf
set block [ipx::get_address_blocks -of_objects $maps]
if {![llength $block]} {set block [ipx::add_address_block Reg $maps]}
set_property range 4096 $block
set_property width 32 $block
set_property base_address 0 $block
set_property usage register $block
ipx::create_xgui_files $core
ipx::update_checksums $core
ipx::check_integrity $core
ipx::save_core $core
close_project

create_project stopwatch [file join $out hw] -part $target
set_property target_language VHDL [current_project]
set_property ip_repo_paths [list $repo] [current_project]
update_ip_catalog
create_bd_design system
proc sw_cell {name ip {cfg {}}} {
    set defs [get_ipdefs -all -quiet xilinx.com:ip:${ip}:*]
    if {![llength $defs]} {error "IP missing: $ip"}
    set vlnv [lindex [lsort -dictionary $defs] end]
    set obj [create_bd_cell -type ip -vlnv $vlnv $name]
    if {[llength $cfg]} {set_property -dict $cfg $obj}
}
proc sw_bus {p q} {connect_bd_intf_net [get_bd_intf_pins $p] [get_bd_intf_pins $q]}
proc sw_net {source args} {
    foreach dest $args {connect_bd_net [get_bd_pins $source] [get_bd_pins $dest]}
}
sw_cell microblaze_0 microblaze {
    CONFIG.C_DEBUG_ENABLED 1 CONFIG.C_D_AXI 1 CONFIG.C_I_LMB 1 CONFIG.C_D_LMB 1
    CONFIG.C_USE_INTERRUPT 0 CONFIG.C_USE_ICACHE 0 CONFIG.C_USE_DCACHE 0
}
sw_cell mdm_0 mdm {CONFIG.C_USE_UART 0 CONFIG.C_MB_DBG_PORTS 1}
sw_bus microblaze_0/DEBUG mdm_0/MBDEBUG_0
sw_cell ram blk_mem_gen {CONFIG.Memory_Type True_Dual_Port_RAM CONFIG.use_bram_block BRAM_Controller}
foreach {side port} {I A D B} {
    set bus [string tolower $side]lmb
    set ctrl ${bus}_ctrl
    sw_cell $bus lmb_v10
    sw_cell $ctrl lmb_bram_if_cntlr {CONFIG.C_ECC 0}
    sw_bus microblaze_0/${side}LMB $bus/LMB_M
    sw_bus $bus/LMB_Sl_0 $ctrl/SLMB
    sw_bus $ctrl/BRAM_PORT ram/BRAM_PORT$port
}
sw_cell fabric axi_interconnect {CONFIG.NUM_SI 1 CONFIG.NUM_MI 2}
sw_cell axi_uartlite_0 axi_uartlite {CONFIG.C_BAUDRATE 115200 CONFIG.C_DATA_BITS 8 CONFIG.C_USE_PARITY 0}
create_bd_cell -type ip -vlnv ttcs.local:user:stopwatch_ip:1.0 stopwatch_ip_0
sw_bus microblaze_0/M_AXI_DP fabric/S00_AXI
sw_bus fabric/M00_AXI stopwatch_ip_0/$ifname
sw_bus fabric/M01_AXI axi_uartlite_0/S_AXI

sw_cell rst proc_sys_reset {CONFIG.C_EXT_RESET_HIGH 0}
sw_cell one xlconstant {CONFIG.CONST_VAL 1}
sw_net one/dout rst/dcm_locked
sw_net mdm_0/Debug_SYS_Rst rst/mb_debug_sys_rst
sw_net rst/mb_reset microblaze_0/Reset
sw_net rst/bus_struct_reset ilmb/SYS_Rst dlmb/SYS_Rst ilmb_ctrl/LMB_Rst dlmb_ctrl/LMB_Rst
sw_net rst/interconnect_aresetn fabric/ARESETN
sw_net rst/peripheral_aresetn fabric/S00_ARESETN fabric/M00_ARESETN fabric/M01_ARESETN \
    stopwatch_ip_0/s_axi_aresetn axi_uartlite_0/s_axi_aresetn
set clock_port [create_bd_port -dir I -type clk -freq_hz 100000000 clk100]
set reset_port [create_bd_port -dir I -type rst reset_n]
set_property CONFIG.POLARITY ACTIVE_LOW $reset_port
set_property CONFIG.ASSOCIATED_RESET reset_n $clock_port
connect_bd_net $reset_port [get_bd_pins rst/ext_reset_in]
foreach pin {microblaze_0/Clk rst/slowest_sync_clk ilmb/LMB_Clk dlmb/LMB_Clk
             ilmb_ctrl/LMB_Clk dlmb_ctrl/LMB_Clk fabric/ACLK fabric/S00_ACLK
             fabric/M00_ACLK fabric/M01_ACLK axi_uartlite_0/s_axi_aclk stopwatch_ip_0/s_axi_aclk} {
    connect_bd_net $clock_port [get_bd_pins $pin]
}
connect_bd_net [create_bd_port -dir I -from 3 -to 0 btn] [get_bd_pins stopwatch_ip_0/btn]
connect_bd_net [create_bd_port -dir O -from 3 -to 0 led] [get_bd_pins stopwatch_ip_0/led]
connect_bd_net [create_bd_port -dir I uart_rx] [get_bd_pins axi_uartlite_0/rx]
connect_bd_net [create_bd_port -dir O uart_tx] [get_bd_pins axi_uartlite_0/tx]
# Group the five connected blocks before resolving the two memory segments.
source [file join $root vivado group_memory.tcl]
set mem microblaze_0_local_memory
foreach {space slave base size} [list Instruction $mem/ilmb_ctrl/SLMB 0x00000000 64K \
        Data $mem/dlmb_ctrl/SLMB 0x00000000 64K Data stopwatch_ip_0/$ifname 0x44A00000 4K \
        Data axi_uartlite_0/S_AXI 0x40600000 64K] {
    set seg [get_bd_addr_segs -of_objects [get_bd_intf_pins $slave]]
    if {[llength $seg] != 1} {error "Check address block on $slave"}
    assign_bd_address -offset $base -range $size -target_address_space [get_bd_addr_spaces microblaze_0/$space] $seg
}
validate_bd_design
if {[llength [info commands regenerate_bd_layout]]} {regenerate_bd_layout}
save_bd_design
set bd [get_files */system.bd]
add_files -norecurse [make_wrapper -files $bd -top]
set_property top system_wrapper [get_filesets sources_1]
add_files -fileset constrs_1 -norecurse [file join $root vivado arty.xdc]
update_compile_order -fileset sources_1
puts "Project ready. Run source [file join $root vivado build.tcl] to export the XSA."
