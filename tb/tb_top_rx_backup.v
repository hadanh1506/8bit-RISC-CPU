`timescale 1ns/1ps

module tb_top;

    reg clk;
    reg rst_n;
    reg uart_rx;

    wire uart_tx;
    wire halted;

    localparam CLKS_PER_BIT = 16;
    localparam BIT_TIME = CLKS_PER_BIT * 10;

    reg [7:0] test_data;
    integer i;

    risc8_uart_top #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) uut (
        .clk(clk),
        .rst_n(rst_n),
        .uart_rx(uart_rx),
        .uart_tx(uart_tx),
        .halted(halted)
    );

    always #5 clk = ~clk;
always @(posedge clk) begin
    if (rst_n) begin
        $display("TIME=%0t PC=%h STATE=%d INSTR=%h ADDR=%h RDATA=%h R3=%h R4=%h",
            $time,
            uut.pc,
            uut.u_cpu.state,
            uut.instr,
            uut.mem_addr,
            uut.mem_rdata,
            uut.u_cpu.u_regfile.registers[3],
            uut.u_cpu.u_regfile.registers[4]
        );
    end
end
    // Send one UART byte, LSB first
    task send_uart_byte;
        input [7:0] data;
        integer j;
        begin
            uart_rx = 1'b0;
            #(BIT_TIME);

            for (j = 0; j < 8; j = j + 1) begin
                uart_rx = data[j];
                #(BIT_TIME);
            end

            uart_rx = 1'b1;
            #(BIT_TIME);
        end
    endtask

    // Main test
    initial begin
        clk = 0;
        rst_n = 0;
        uart_rx = 1;
        test_data = 8'h5A;

        repeat (5) @(negedge clk);
        rst_n = 1;

        repeat (10) @(negedge clk);

        $display("UART RX TEST: Sending 0x%02h", test_data);

        send_uart_byte(test_data);

        wait (halted == 1'b1);
        #20;

        if (uut.u_cpu.u_regfile.registers[4] === test_data)
            $display("UART RX PASSED: R4 = 0x%02h",
                     uut.u_cpu.u_regfile.registers[4]);
        else
            $display("UART RX FAILED: R4 = 0x%02h, Expected = 0x%02h",
                     uut.u_cpu.u_regfile.registers[4], test_data);

        $display("CPU TEST COMPLETED");
        $finish;
    end

    // Timeout and debug information
    initial begin
        #100000;

        $display("========== DEBUG INFO ==========");
        $display("UART RX data     = %h", uut.rx_data);
        $display("UART RX valid    = %b", uut.rx_valid);
        $display("RX buffer        = %h", uut.rx_buf);
        $display("RX pending       = %b", uut.rx_pending);
        $display("CPU PC           = %h", uut.pc);
        $display("CPU instruction  = %h", uut.instr);
        $display("CPU state        = %d", uut.u_cpu.state);
        $display("R1 = %h", uut.u_cpu.u_regfile.registers[1]);
        $display("R2 = %h", uut.u_cpu.u_regfile.registers[2]);
        $display("R3 = %h", uut.u_cpu.u_regfile.registers[3]);
        $display("R4 = %h", uut.u_cpu.u_regfile.registers[4]);
        $display("CPU halted       = %b", halted);
        $display("================================");

        $display("TEST FAILED: TIMEOUT");
        $finish;
    end

endmodule
