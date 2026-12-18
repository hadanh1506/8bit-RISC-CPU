
`timescale 1ns/1ps

module tb_top;

    reg clk;
    reg rst_n;
    reg uart_rx;

    wire uart_tx;
    wire halted;

    localparam CLKS_PER_BIT = 16;
    localparam BIT_TIME = CLKS_PER_BIT * 10;

    reg [7:0] received_data;
    reg stop_bit;

    integer ahb_write_count;
    integer ahb_read_count;

    reg ram_pass;
    reg reg_pass;
    reg uart_pass;
    reg ahb_pass;

    // =================================================
    // DUT
    // =================================================
    risc8_uart_top #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) uut (
        .clk     (clk),
        .rst_n   (rst_n),
        .uart_rx (uart_rx),
        .uart_tx (uart_tx),
        .halted  (halted)
    );

    // =================================================
    // Clock
    // =================================================
    always #5 clk = ~clk;

    // =================================================
    // Waveform
    // =================================================
    initial begin
        $dumpfile("sim/tb_top.vcd");
        $dumpvars(0, tb_top);
    end

    // =================================================
    // Count AHB transfers
    // =================================================
    always @(posedge clk) begin
        if (rst_n && uut.HSEL && uut.HTRANS[1]) begin
            if (uut.HWRITE)
                ahb_write_count <= ahb_write_count + 1;
            else
                ahb_read_count <= ahb_read_count + 1;
        end
    end

    // =================================================
    // Capture UART byte, LSB first
    // =================================================
    task receive_uart_byte;
        output [7:0] data;
        integer j;
        begin
            data = 8'h00;

            @(negedge uart_tx);
            #(BIT_TIME + BIT_TIME/2);

            for (j = 0; j < 8; j = j + 1) begin
                data[j] = uart_tx;
                #(BIT_TIME);
            end

            stop_bit = uart_tx;
            #(BIT_TIME);
        end
    endtask

    // =================================================
    // Main test
    // =================================================
    initial begin
        clk = 0;
        rst_n = 0;
        uart_rx = 1;

        received_data = 0;
        stop_bit = 0;

        ahb_write_count = 0;
        ahb_read_count = 0;

        ram_pass = 0;
        reg_pass = 0;
        uart_pass = 0;
        ahb_pass = 0;

        repeat (5) @(negedge clk);
        rst_n = 1;

        $display("");
        $display("====================================");
        $display(" P5 CPU + AHB-Lite + UART TEST");
        $display("====================================");

        // Receive UART transmission
        receive_uart_byte(received_data);

        wait (halted == 1'b1);
        #20;

        // ---------------------------------------------
        // Check RAM write
        // ---------------------------------------------
        $display("");
        $display("[1] AHB RAM WRITE TEST");

        $display("RAM[3] = 0x%02h", uut.u_ram.mem[3]);

        if (uut.u_ram.mem[3] === 8'h5A) begin
            $display("RAM WRITE PASSED");
            ram_pass = 1;
        end else begin
            $display("RAM WRITE FAILED");
        end

        // ---------------------------------------------
        // Check CPU load result
        // ---------------------------------------------
        $display("");
        $display("[2] CPU RAM READ TEST");

        $display("R3 = 0x%02h",
                 uut.u_cpu.u_regfile.registers[3]);

        if (uut.u_cpu.u_regfile.registers[3] === 8'h5A) begin
            $display("CPU RAM READ PASSED");
            reg_pass = 1;
        end else begin
            $display("CPU RAM READ FAILED");
        end

        // ---------------------------------------------
        // Check AHB transfers
        // ---------------------------------------------
        $display("");
        $display("[3] AHB-LITE BUS TEST");

        $display("AHB writes = %0d", ahb_write_count);
        $display("AHB reads  = %0d", ahb_read_count);

        if ((ahb_write_count == 1) &&
            (ahb_read_count == 1)) begin
            $display("AHB BUS PASSED");
            ahb_pass = 1;
        end else begin
            $display("AHB BUS FAILED");
        end

        // ---------------------------------------------
        // Check UART TX
        // ---------------------------------------------
        $display("");
        $display("[4] UART TX TEST");

        $display("UART received = 0x%02h", received_data);
        $display("UART stop bit = %b", stop_bit);

        if ((received_data == 8'h41) &&
            (stop_bit == 1'b1)) begin
            $display("UART TX PASSED");
            uart_pass = 1;
        end else begin
            $display("UART TX FAILED");
        end

        // ---------------------------------------------
        // Final result
        // ---------------------------------------------
        $display("");
        $display("CPU halted = %b", halted);

        $display("");
        $display("====================================");

        if (ram_pass && reg_pass && ahb_pass &&
            uart_pass && halted) begin
            $display("P5 BASIC INTEGRATION TEST PASSED");
        end else begin
            $display("P5 BASIC INTEGRATION TEST FAILED");
        end

        $display("====================================");

        $finish;
    end

    // =================================================
    // Timeout
    // =================================================
    initial begin
        #100000;
        $display("TEST FAILED: TIMEOUT");
        $finish;
    end

endmodule
