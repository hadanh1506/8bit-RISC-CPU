
`timescale 1ns/1ps

module ahb_lite_master (
    input  wire       HCLK,
    input  wire       HRESETn,

    // Simple request interface
    input  wire       start,
    input  wire       write_req,
    input  wire [7:0] addr_req,
    input  wire [7:0] write_data,
    output reg  [7:0] read_data,
    output reg        busy,
    output reg        done,

    // AHB-Lite master interface
    output reg  [7:0] HADDR,
    output reg  [1:0] HTRANS,
    output reg        HWRITE,
    output reg        HSEL,
    output reg  [7:0] HWDATA,
    input  wire [7:0] HRDATA,
    input  wire       HREADY
);

    localparam IDLE = 2'd0;
    localparam ADDR = 2'd1;
    localparam DATA = 2'd2;

    reg [1:0] state;

    reg [7:0] addr_reg;
    reg [7:0] wdata_reg;
    reg       write_reg;

    // State register
    always @(posedge HCLK or negedge HRESETn) begin
        if (!HRESETn) begin
            state     <= IDLE;
            addr_reg  <= 8'h00;
            wdata_reg <= 8'h00;
            write_reg <= 1'b0;
            read_data <= 8'h00;
            done      <= 1'b0;
        end else begin
            done <= 1'b0;

            case (state)

                IDLE: begin
                    if (start) begin
                        addr_reg  <= addr_req;
                        wdata_reg <= write_data;
                        write_reg <= write_req;
                        state     <= ADDR;
                    end
                end

                ADDR: begin
                    if (HREADY)
                        state <= DATA;
                end

                DATA: begin
                    if (HREADY) begin
                        if (!write_reg)
                            read_data <= HRDATA;

                        done  <= 1'b1;
                        state <= IDLE;
                    end
                end

                default: state <= IDLE;

            endcase
        end
    end

    // AHB-Lite bus outputs
    always @(*) begin
        HADDR  = addr_reg;
        HTRANS = 2'b00;
        HWRITE = write_reg;
        HSEL   = 1'b0;
        HWDATA = wdata_reg;

        busy = (state != IDLE);

        case (state)

            ADDR: begin
                HTRANS = 2'b10; // NONSEQ
                HSEL   = 1'b1;
            end

            DATA: begin
                HTRANS = 2'b00; // IDLE address phase
                HSEL   = 1'b0;
            end

            default: begin
                HSEL   = 1'b0;
            end

        endcase
    end

endmodule
