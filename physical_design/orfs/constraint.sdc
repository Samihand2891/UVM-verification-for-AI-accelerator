# Initial block-level constraints for the integrated top.
# The 10 ns clock (100 MHz) and 20% IO budgets are starting assumptions;
# replace them with interface-level requirements when those are defined.

current_design top

set clk_name core_clock
set clk_port_name clk
set clk_period 10.0
set clk_io_pct 0.20

set clk_port [get_ports $clk_port_name]
create_clock -name $clk_name -period $clk_period $clk_port
set_clock_uncertainty 0.20 [get_clocks $clk_name]

set non_clock_inputs [all_inputs -no_clocks]
set_input_delay [expr $clk_period * $clk_io_pct] -clock $clk_name $non_clock_inputs
set_output_delay [expr $clk_period * $clk_io_pct] -clock $clk_name [all_outputs]

# 5 fF output load, consistent with the existing ABC estimate constraint.
set_load 0.005 [all_outputs]
