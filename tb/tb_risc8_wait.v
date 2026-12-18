
`timescale 1ns/1ps

module tb_risc8_wait;

    reg clk;
    reg rst_n;

    wire [7:0] pc_out;
    wire dreq, dwe;
    wire [7:0] daddr, dwdata;
    wire [7:0] drdata;
    wire retire, halted;

    reg [15:0] instr_in;

    // Test RAM
    reg [7:0] mem [0:255];
    integer i;
    integer write_count;
    integer wait_cycles;

    // Wait-state controller
    reg wait_active;
    integer wait_count;

    // RAM read is asynchronous
    assign drdata = mem[daddr];

    // Transaction completes only when wait counter reaches zero
    wire ddone = !dreq || (wait_active && (wait_count == 0));

    risc8_pipe uut (
        .clk(clk),
        .rst_n(rst_n),
        .pc_out(pc_out),
        .instr_in(instr_in),
        .dreq(dreq),
        .dwe(dwe),
        .daddr(daddr),
        .dwdata(dwdata),
        .ddone(ddone),
        .drdata(drdata),
        .retire(retire),
        .halted(halted)
    );

    always #5 clk = ~clk;

    // Instruction ROM
    always @(*) begin
        case (pc_out)
            8'h00: instr_in = 16'h8205; // LDI R1, 0x05
            8'h01: instr_in = 16'h84A5; // LDI R2, 0xA5
            8'h02: instr_in = 16'hB440; // ST R2, [R1]
            8'h03: instr_in = 16'hA640; // LD R3, [R1]
            8'h04: instr_in = 16'h18D8; // ADD R4, R3, R3
            8'h05: instr_in = 16'hF000; // HALT
            default: instr_in = 16'h0000;
        endcase
    end

    // Generate three wait cycles for each memory transaction
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wait_active <= 1'b0;
            wait_count  <= 0;
            wait_cycles <= 0;
        end else begin
            if (!dreq) begin
                wait_active <= 1'b0;
                wait_count  <= 0;
            end else if (!wait_active) begin
                wait_active <= 1'b1;
                wait_count  <= 2;
            end else if (wait_count > 0) begin
                wait_count <= wait_count - 1;
                wait_cycles <= wait_cycles + 1;
            end else begin
                // Current transaction completes
                wait_active <= 1'b0;
                wait_count  <= 0;
            end

            if (dreq && !ddone && wait_count == 0)
                wait_cycles <= wait_cycles + 1;
        end
    end

    // RAM write only when transaction completes
    always @(posedge clk) begin
        if (rst_n && dreq && dwe && ddone) begin
            mem[daddr] <= dwdata;
            write_count <= write_count + 1;
        end
    end

    initial begin
        $dumpfile("sim/tb_risc8_wait.vcd");
        $dumpvars(0, tb_risc8_wait);

        clk = 0;
        rst_n = 0;
        write_count = 0;

        for (i = 0; i < 256; i = i + 1)
            mem[i] = 8'h00;

        repeat (5) @(negedge clk);
        rst_n = 1;

        $display("====================================");
        $display("RISC8 MEMORY WAIT STATE TEST");
        $display("====================================");

        wait (halted == 1'b1);
        repeat (3) @(posedge clk);
        #1;

        $display("RAM[05]      = %02h", mem[8'h05]);
        $display("R3           = %02h", uut.u_regfile.registers[3]);
        $display("R4           = %02h", uut.u_regfile.registers[4]);
        $display("WRITE COUNT  = %0d", write_count);
        $display("WAIT CYCLES  = %0d", wait_cycles);
        $display("HALTED       = %b", halted);

        if (mem[8'h05] == 8'hA5 &&
            uut.u_regfile.registers[3] == 8'hA5 &&
            uut.u_regfile.registers[4] == 8'h4A &&
            write_count == 1 &&
            wait_cycles >= 3 &&
            halted == 1'b1) begin

            $display("------------------------------------");
            $display("MEMORY WAIT STATE TEST PASSED");

        end else begin

            $display("------------------------------------");
            $display("MEMORY WAIT STATE TEST FAILED");

        end

        $finish;
    end

    initial begin
        #10000;
        $display("TIMEOUT: CPU did not halt");
        $finish;
    end

endmodule
