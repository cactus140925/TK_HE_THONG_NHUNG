# Definitional proc to organize widgets for parameters.
proc init_gui { IPINST } {
  ipgui::add_param $IPINST -name "Component_Name"
  #Adding Page
  set Page_0 [ipgui::add_page $IPINST -name "Page 0"]
  ipgui::add_param $IPINST -name "FILTER_CYCLES" -parent ${Page_0}
  ipgui::add_param $IPINST -name "TICK_CYCLES" -parent ${Page_0}


}

proc update_PARAM_VALUE.FILTER_CYCLES { PARAM_VALUE.FILTER_CYCLES } {
	# Procedure called to update FILTER_CYCLES when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.FILTER_CYCLES { PARAM_VALUE.FILTER_CYCLES } {
	# Procedure called to validate FILTER_CYCLES
	return true
}

proc update_PARAM_VALUE.TICK_CYCLES { PARAM_VALUE.TICK_CYCLES } {
	# Procedure called to update TICK_CYCLES when any of the dependent parameters in the arguments change
}

proc validate_PARAM_VALUE.TICK_CYCLES { PARAM_VALUE.TICK_CYCLES } {
	# Procedure called to validate TICK_CYCLES
	return true
}


proc update_MODELPARAM_VALUE.TICK_CYCLES { MODELPARAM_VALUE.TICK_CYCLES PARAM_VALUE.TICK_CYCLES } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.TICK_CYCLES}] ${MODELPARAM_VALUE.TICK_CYCLES}
}

proc update_MODELPARAM_VALUE.FILTER_CYCLES { MODELPARAM_VALUE.FILTER_CYCLES PARAM_VALUE.FILTER_CYCLES } {
	# Procedure called to set VHDL generic/Verilog parameter value(s) based on TCL parameter value
	set_property value [get_property value ${PARAM_VALUE.FILTER_CYCLES}] ${MODELPARAM_VALUE.FILTER_CYCLES}
}

