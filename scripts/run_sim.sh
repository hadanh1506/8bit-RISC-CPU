#!/bin/bash
set -e

mkdir -p sim

echo "================================"
echo "P4 RTL SIMULATION"
echo "================================"

iverilog -g2005 -Wall \
    -o sim/tb_uart.out \
    tb/tb_uart.v src/alu.v src/data_ram.v \
    src/regfile.v src/risc8_core.v \
    src/prog_rom.v src/uart_tx.v \
    src/uart_rx.v src/risc8_uart_top.v

vvp sim/tb_uart.out

echo "================================"
echo "SIMULATION COMPLETED"
echo "================================"
