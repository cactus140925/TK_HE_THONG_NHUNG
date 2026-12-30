# Use at the root of system.bd, after wiring clock/reset and both LMB paths.
proc sw_group_local_memory {} {
    if {[current_bd_design] ne "system"} {error "Open system.bd first."}
    current_bd_instance /
    set name microblaze_0_local_memory
    set members {ilmb dlmb ilmb_ctrl dlmb_ctrl ram}
    if {![llength [get_bd_cells -quiet /$name]]} {
        foreach cell [concat {microblaze_0 stopwatch_ip_0 axi_uartlite_0} $members] {
            if {[llength [get_bd_cells -quiet /$cell]] != 1} {
                error "Expected /$cell in the Stopwatch system. No grouping performed."
            }
        }
        # Vivado creates the interface, clock and reset boundary pins from existing nets.
        group_bd_cells $name [get_bd_cells $members]
    }
    foreach cell $members {
        if {[llength [get_bd_cells -quiet /$name/$cell]] != 1} {
            error "Missing /$name/$cell. Check hierarchy before assigning addresses."
        }
    }
    puts "Memory hierarchy ready: /$name"
}
sw_group_local_memory
