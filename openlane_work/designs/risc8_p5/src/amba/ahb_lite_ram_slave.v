
`timescale 1ns/1ps

module ahb_lite_ram_slave (
    input  wire       HCLK,
    input  wire       HRESETn,

    // AHB-Lite interface
    input  wire [7:0] HADDR,
    input  wire [1:0] HTRANS,
    input  wire       HWRITE,
    input  wire       HSEL,
    input  wire       HREADY,
    input  wire [7:0] HWDATA,

    output wire [7:0] HRDATA,
    output wire       HREADYOUT,
    output wire       HRESP,

    // RAM interface
    output wire       ram_we,
    output wire [3:0] ram_addr,
    output wire [7:0] ram_wdata,
    input  wire [7:0] ram_rdata
);

    reg        pending;
    reg        transfer_write;
    reg  [3:0] transfer_addr;

    wire transfer_valid =
        HSEL && HREADY && HTRANS[1];

    // Capture address/control phase
    always @(posedge HCLK or negedge HRESETn) begin
        if (!HRESETn) begin
            pending       <= 1'b0;
            transfer_write <= 1'b0;
            transfer_addr  <= 4'h0;
        end else if (HREADY) begin
            pending <= transfer_valid;

            if (transfer_valid) begin
                transfer_write <= HWRITE;
                transfer_addr  <= HADDR[3:0];
            end
        end
    end

    // RAM data phase
    assign ram_we = pending && transfer_write && HREADY;
    assign ram_addr  = transfer_addr;
    assign ram_wdata = HWDATA;

    // Read response
    assign HRDATA    = ram_rdata;

    // Zero-wait-state response
    assign HREADYOUT = 1'b1;
    assign HRESP     = 1'b0;

endmodule
