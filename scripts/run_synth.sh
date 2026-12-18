#!/bin/bash
set -e

mkdir -p reports build

echo "================================"
echo "P4 CPU + UART SYNTHESIS"
echo "================================"

yosys -p "
read_verilog src/alu.v src/regfile.v src/data_ram.v src/prog_rom.v src/risc8_core.v src/uart_tx.v src/uart_rx.v src/risc8_uart_top.v
hierarchy -check -top risc8_uart_top
synth -top risc8_uart_top
check
stat
write_verilog -noattr build/risc8_uart_top_netlist.v
" | tee reports/synth_report.txt

echo "================================"
echo "SYNTHESIS COMPLETED"
echo "================================"
