#!/bin/bash
set -e

mkdir -p sim

echo "================================"
echo "P4 CPU + UART SYSTEM TEST"
echo "================================"

iverilog -g2005 -Wall \
    -o sim/tb_top.out \
    tb/tb_top.v src/*.v

vvp sim/tb_top.out

echo "================================"
echo "CPU + UART TEST COMPLETED"
echo "================================"
