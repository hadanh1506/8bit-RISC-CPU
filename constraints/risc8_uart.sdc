create_clock -name clk -period 5.000 [get_ports clk]

set_clock_uncertainty 0.250 [get_clocks clk]

set_input_delay 1.000 -clock clk [get_ports uart_rx]

set_output_delay 1.000 -clock clk [get_ports uart_tx]
