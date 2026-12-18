
`timescale 1ns/1ps

module tb_pipeline_top;

    localparam CLKS_PER_BIT = 16;
    localparam CLK_PERIOD = 10;

    reg clk;
    reg rst_n;
    reg uart_rx;

    wire uart_tx;
    wire halted;

    reg [7:0] received_byte;
    reg tx_seen;
    integer i;

    risc8_uart_top #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) uut (
        .clk     (clk),
        .rst_n   (rst_n),
        .uart_rx (uart_rx),
        .uart_tx (uart_tx),
        .halted  (halted)
    );

    always #(CLK_PERIOD/2) clk = ~clk;

    // Capture UART TX frame
    initial begin
        tx_seen = 1'b0;
        received_byte = 8'h00;

        @(negedge uart_tx);

        // Wait until the center of the first data bit
        #(CLKS_PER_BIT * CLK_PERIOD * 3 / 2);

        for (i = 0; i < 8; i = i + 1) begin
            received_byte[i] = uart_tx;
            #(CLKS_PER_BIT * CLK_PERIOD);
        end

        if (uart_tx !== 1'b1) begin
            $display("UART STOP BIT FAILED");
        end else begin
            tx_seen = 1'b1;
            $display("UART TX RECEIVED: %02h", received_byte);
        end
    end

    initial begin
        $dumpfile("sim/tb_pipeline_top.vcd");
        $dumpvars(0, tb_pipeline_top);

        clk = 1'b0;
        rst_n = 1'b0;
        uart_rx = 1'b1;

        repeat (5) @(negedge clk);
        rst_n = 1'b1;

        $display("====================================");
        $display("PIPELINE + AHB + UART INTEGRATION");
        $display("====================================");

        wait (halted == 1'b1);
        $display("CPU HALTED");

        wait (tx_seen == 1'b1);
        #1;

        $display("------------------------------------");
        $display("RAM[03] = %02h", uut.u_ram.mem[3]);
        $display("R3       = %02h",
                 uut.u_cpu.u_regfile.registers[3]);
        $display("UART TX  = %02h", received_byte);

        if (uut.u_ram.mem[3] == 8'h5A &&
            uut.u_cpu.u_regfile.registers[3] == 8'h5A &&
            received_byte == 8'h41) begin

            $display("------------------------------------");
            $display("PIPELINE + AHB + UART TEST PASSED");

        end else begin

            $display("------------------------------------");
            $display("PIPELINE + AHB + UART TEST FAILED");

        end

        $finish;
    end

    initial begin
        #100000;
        $display("TIMEOUT: INTEGRATION TEST");
        $finish;
    end

endmodule
