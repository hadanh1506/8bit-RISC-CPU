`timescale 1ns/1ps

module tb_uart;

    reg clk;
    reg rst_n;
    reg tx_start;
    reg [7:0] tx_data;
    reg rx_line;

    wire tx_line;
    wire tx_busy;
    wire [7:0] rx_data;
    wire rx_valid;

    localparam CLKS_PER_BIT = 16;

    uart_tx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) uut_tx (
        .clk(clk),
        .rst_n(rst_n),
        .start(tx_start),
        .data(tx_data),
        .tx(tx_line),
        .busy(tx_busy)
    );

    uart_rx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) uut_rx (
        .clk(clk),
        .rst_n(rst_n),
        .rx(rx_line),
        .data(rx_data),
        .valid(rx_valid)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("sim/tb_uart.vcd");
    $dumpvars(0, tb_uart);
        clk = 0;
        rst_n = 0;
        tx_start = 0;
        tx_data = 8'h00;
        rx_line = 1'b1;

        repeat (5) @(posedge clk);
        rst_n = 1;

        // Test UART TX
        @(negedge clk);
        tx_data = 8'h41;
        tx_start = 1;

        @(negedge clk);
        tx_start = 0;

        wait (tx_busy == 0);
        $display("TX TEST PASSED");

        // Test UART RX: send byte 0x5A
        @(negedge clk);
        rx_line = 1'b0;
        repeat (CLKS_PER_BIT) @(negedge clk);

        for (integer i = 0; i < 8; i = i + 1) begin
            rx_line = 8'h5A >> i;
            repeat (CLKS_PER_BIT) @(negedge clk);
        end

        rx_line = 1'b1;

wait (rx_valid == 1'b1);

if (rx_data == 8'h5A)
    $display("RX TEST PASSED: %h", rx_data);
else
    $display("RX TEST FAILED: data=%h valid=%b", rx_data, rx_valid);

        $finish;
    end

endmodule
