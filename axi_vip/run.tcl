# Source in Vivado 2025.1 with no project open. No existing project is overwritten.
namespace eval ::swvip {
    variable root [file dirname [file normalize [info script]]]
    proc build {} {
        variable root
        if {[llength [get_projects -quiet]]} {
            error "Save your work and use File > Project > Close, then source run.tcl again."
        }
        foreach f {../build/ip_repo/component.xml ../build/ip_repo/src/stopwatch_ip.vhd stopwatch_ip_tb.sv} {
            if {![file isfile [file join $root $f]]} {error "Missing $f. Extract the entire ZIP."}
        }
        set dir [file join $root work]
        for {set i 2} {[file exists $dir]} {incr i} {set dir [file join $root work_$i]}
        create_project stopwatch_vip $dir -part xc7a35ticsg324-1L
        puts "Project: $dir/stopwatch_vip.xpr"
        set_property target_language Verilog [current_project]
        set_property simulator_language Mixed [current_project]
        set_property target_simulator XSim [current_project]
        set_property ip_repo_paths [list [file join $root ../build/ip_repo]] [current_project]
        update_ip_catalog
        set versions [lsort -dictionary [get_ipdefs -all -quiet xilinx.com:ip:axi_vip:*]]
        if {![llength $versions]} {error "AXI Verification IP missing from the Vivado catalog."}
        create_bd_design design_1
        set vip [create_bd_cell -type ip -vlnv [lindex $versions end] axi_vip_0]
        set_property -dict [list CONFIG.INTERFACE_MODE MASTER CONFIG.PROTOCOL AXI4LITE CONFIG.ADDR_WIDTH 32 CONFIG.DATA_WIDTH 32] $vip
        if {[lsearch -exact [list_property $vip] CONFIG.HAS_ARESETN] >= 0} {
            set_property CONFIG.HAS_ARESETN 1 $vip
        }
        set ip [create_bd_cell -type ip -vlnv ttcs.local:user:stopwatch_ip:1.0 stopwatch_ip_0]
        set_property -dict [list CONFIG.TICK_CYCLES 10 CONFIG.FILTER_CYCLES 4] $ip
        set clk [create_bd_port -dir I -type clk -freq_hz 100000000 aclk_0]
        set rst [create_bd_port -dir I -type rst aresetn_0]
        set_property CONFIG.POLARITY ACTIVE_LOW $rst
        set_property CONFIG.ASSOCIATED_RESET aresetn_0 $clk
        connect_bd_net $clk [get_bd_pins axi_vip_0/aclk] [get_bd_pins stopwatch_ip_0/s_axi_aclk]
        connect_bd_net $rst [get_bd_pins axi_vip_0/aresetn] [get_bd_pins stopwatch_ip_0/s_axi_aresetn]
        connect_bd_net [create_bd_port -dir I -from 3 -to 0 btn] [get_bd_pins stopwatch_ip_0/btn]
        connect_bd_net [create_bd_port -dir O -from 3 -to 0 led] [get_bd_pins stopwatch_ip_0/led]
        set m [get_bd_intf_pins axi_vip_0/M_AXI]
        set s [get_bd_intf_pins stopwatch_ip_0/s_axi]
        connect_bd_intf_net $m $s
        set space [get_bd_addr_spaces]
        set seg [get_bd_addr_segs stopwatch_ip_0/s_axi/reg0]
        if {[llength $space]!=1 || [llength $seg]!=1} {error "Check AXI Address Editor: $space -> $seg"}
        assign_bd_address -offset 0x44A00000 -range 0x1000 -target_address_space $space $seg
        validate_bd_design
        if {[llength [info commands regenerate_bd_layout]]} {catch {regenerate_bd_layout}}
        save_bd_design
        set bd [get_files */design_1.bd]
        set_property synth_checkpoint_mode None $bd
        generate_target all $bd
        set sim [get_filesets sim_1]
        add_files -fileset sim_1 -norecurse [file join $root stopwatch_ip_tb.sv]
        set_property top stopwatch_ip_tb $sim
        set_property xsim.simulate.runtime 1ns $sim
        update_compile_order -fileset sources_1
        update_compile_order -fileset sim_1
        puts "Launching XSim. Look for the testbench summary in Tcl Console."
        launch_simulation -simset sim_1 -mode behavioral
        foreach path {/stopwatch_ip_tb/clk /stopwatch_ip_tb/rstn /stopwatch_ip_tb/led /stopwatch_ip_tb/test_no /stopwatch_ip_tb/now_cs /stopwatch_ip_tb/saved /stopwatch_ip_tb/value /stopwatch_ip_tb/dut/stopwatch_ip_0/s_axi_*} {
            catch {add_wave $path}
        }
        run all
    }
}
::swvip::build
