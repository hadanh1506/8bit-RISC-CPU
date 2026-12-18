
`timescale 1ns/1ps

module prog_rom (
    input  wire [7:0]  addr,
    output reg  [15:0] instr
);

    always @(*) begin
        case (addr)

            8'h00: instr = 16'h8203; // LDI R1, 0x03
            8'h01: instr = 16'h845A; // LDI R2, 0x5A
            8'h02: instr = 16'hB440; // ST R2, [R1]
            8'h03: instr = 16'hA640; // LD R3, [R1]

            8'h04: instr = 16'h82F0; // LDI R1, 0xF0
            8'h05: instr = 16'h8441; // LDI R2, 0x41
            8'h06: instr = 16'hB440; // ST R2, [R1]
            8'h07: instr = 16'hF000; // HALT

            default: instr = 16'h0000;

        endcase
    end

endmodule
