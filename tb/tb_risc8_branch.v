
`timescale 1ns/1ps

module tb_risc8_branch;

    reg clk;
    reg rst_n;

    wire [7:0] pc_out;
    wire dreq, dwe;
    wire [7:0] daddr, dwdata;
    wire retire, halted;

    wire [7:0] drdata = 8'h00;
    wire ddone = 1'b1;

    reg [15:0] instr_in;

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

    // Program ROM
    always @(*) begin
        case (pc_out)
            8'h00: instr_in = 16'h8200; // LDI R1, 0x00
            8'h01: instr_in = 16'hC204; // BEQZ R1, 0x04
            8'h02: instr_in = 16'h84EE; // Should be skipped
            8'h03: instr_in = 16'hF000; // Should be skipped

            8'h04: instr_in = 16'h8411; // LDI R2, 0x11
            8'h05: instr_in = 16'hD408; // BNEZ R2, 0x08
            8'h06: instr_in = 16'h86EE; // Should be skipped
            8'h07: instr_in = 16'hF000; // Should be skipped

            8'h08: instr_in = 16'h8622; // LDI R3, 0x22
            8'h09: instr_in = 16'hE00B; // JMP 0x0B
            8'h0A: instr_in = 16'hF000; // Should be skipped

            8'h0B: instr_in = 16'h8833; // LDI R4, 0x33
            8'h0C: instr_in = 16'hF000; // HALT

            default: instr_in = 16'h0000;
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // Reset handled by CPU
        end
    end

    initial begin
        $dumpfile("sim/tb_risc8_branch.vcd");
        $dumpvars(0, tb_risc8_branch);

        clk = 0;
        rst_n = 0;

        repeat (5) @(negedge clk);
        rst_n = 1;

        $display("================================");
        $display("RISC8 BRANCH + JUMP TEST");
        $display("================================");

        wait (halted == 1'b1);
        repeat (3) @(posedge clk);
        #1;

        $display("R1 = %02h", uut.u_regfile.registers[1]);
        $display("R2 = %02h", uut.u_regfile.registers[2]);
        $display("R3 = %02h", uut.u_regfile.registers[3]);
        $display("R4 = %02h", uut.u_regfile.registers[4]);
        $display("PC = %02h", pc_out);
        $display("HALTED = %b", halted);

        if (uut.u_regfile.registers[1] == 8'h00 &&
            uut.u_regfile.registers[2] == 8'h11 &&
            uut.u_regfile.registers[3] == 8'h22 &&
            uut.u_regfile.registers[4] == 8'h33 &&
            halted == 1'b1) begin
            $display("--------------------------------");
            $display("BRANCH + JUMP TEST PASSED");
        end else begin
            $display("--------------------------------");
            $display("BRANCH + JUMP TEST FAILED");
        end

        $finish;
    end

    initial begin
        #5000;
        $display("TIMEOUT: CPU did not halt");
        $finish;
    end

endmodule
