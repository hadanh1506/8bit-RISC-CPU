`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/23/2026 07:49:10 AM
// Design Name: 
// Module Name: regfile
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

module regfile (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       we,
    input  wire [2:0] waddr,
    input  wire [7:0] wdata,
    input  wire [2:0] raddr_a,
    output wire [7:0] rdata_a,
    input  wire [2:0] raddr_b,
    output wire [7:0] rdata_b
);

    reg [7:0] registers [0:7];
    integer i;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < 8; i = i + 1)
                registers[i] <= 8'h00;
        end
        else if (we && (waddr != 3'd0)) begin
            registers[waddr] <= wdata;
        end
    end

    assign rdata_a = (raddr_a == 3'd0) ? 8'h00 : registers[raddr_a];
    assign rdata_b = (raddr_b == 3'd0) ? 8'h00 : registers[raddr_b];

endmodule
