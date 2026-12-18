
`timescale 1ns/1ps

module prog_rom (
    input  wire [7:0]  addr,
    output reg  [15:0] instr
);

    always @(*) begin
        case (addr)
            8'h00: instr = 16'h82F1; // LDI R1, 0xF1: UART STATUS
            8'h01: instr = 16'hA640; // LD R3, [R1]
            8'h02: instr = 16'hC601; // BEQZ R3, 0x01: wait for RX
            8'h03: instr = 16'h84F2; // LDI R2, 0xF2: UART RX DATA
            8'h04: instr = 16'hA880; // LD R4, [R2]
            8'h05: instr = 16'hF000; // HALT

            default: instr = 16'h0000;
        endcase
    end

endmodule
