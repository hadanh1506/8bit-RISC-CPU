`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/19/2026 04:09:08 PM
// Design Name: 
// Module Name: data_ram
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////



`timescale 1ns/1ps
// ============================================================================
// data_ram.v - 16 x 8-bit data RAM built from flip-flops
// * synchronous write, asynchronous (combinational) read
// ============================================================================

module data_ram (
    input wire clk,
    input wire we,
    input wire [3:0] addr,
    input wire [7:0] wdata,
    output wire [7:0] rdata
);

    reg [7:0] mem [0:15];

    always @(posedge clk) begin
        if (we)
            mem[addr] <= wdata;
    end

    assign rdata = mem[addr];

endmodule

