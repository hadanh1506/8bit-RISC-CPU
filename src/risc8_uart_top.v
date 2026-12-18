
`timescale 1ns/1ps

module risc8_uart_top #(
    parameter CLKS_PER_BIT = 1736
)(
    input  wire clk,
    input  wire rst_n,
    input  wire uart_rx,
    output wire uart_tx,
    output wire halted
);

    // =====================================================
    // Pipeline CPU interface
    // =====================================================
    wire [7:0]  pc;
    wire [15:0] instr;

    wire        dreq;
    wire        dwe;
    wire [7:0]  daddr;
    wire [7:0]  dwdata;
    wire        ddone;
    wire [7:0]  drdata;

    wire        retire;

    // =====================================================
    // AHB-Lite bus
    // =====================================================
    wire [7:0] HADDR;
    wire [1:0] HTRANS;
    wire       HWRITE;
    wire       HSEL;
    wire [7:0] HWDATA;

    wire [7:0] HRDATA;
    wire       HREADY;
    wire       HRESP;

    // =====================================================
    // AHB RAM interface
    // =====================================================
    wire       ram_we;
    wire [3:0] ram_addr;
    wire [7:0] ram_wdata;
    wire [7:0] ram_rdata;

    // =====================================================
    // AHB Master control
    // RAM address range: 0x00 - 0x0F
    // =====================================================
    wire ram_access = dreq && (daddr <= 8'h0F);

    wire master_busy;
    wire master_done;
    wire [7:0] master_read_data;

    wire master_start =
        ram_access && !master_busy && !master_done;

    // Pipeline waits for AHB RAM transaction.
    // UART and unmapped accesses complete immediately.
    assign ddone = ram_access ? master_done : 1'b1;

    // =====================================================
    // AHB-Lite Master
    // =====================================================
    ahb_lite_master u_ahb_master (
        .HCLK       (clk),
        .HRESETn    (rst_n),

        .start      (master_start),
        .write_req  (dwe),
        .addr_req   (daddr),
        .write_data (dwdata),
        .read_data  (master_read_data),
        .busy       (master_busy),
        .done       (master_done),

        .HADDR      (HADDR),
        .HTRANS     (HTRANS),
        .HWRITE     (HWRITE),
        .HSEL       (HSEL),
        .HWDATA     (HWDATA),
        .HRDATA     (HRDATA),
        .HREADY     (HREADY)
    );

    // =====================================================
    // AHB-Lite RAM Slave
    // =====================================================
    ahb_lite_ram_slave u_ahb_ram_slave (
        .HCLK       (clk),
        .HRESETn    (rst_n),

        .HADDR      (HADDR),
        .HTRANS     (HTRANS),
        .HWRITE     (HWRITE),
        .HSEL       (HSEL),
        .HREADY     (HREADY),
        .HWDATA     (HWDATA),

        .HRDATA     (HRDATA),
        .HREADYOUT  (HREADY),
        .HRESP      (HRESP),

        .ram_we     (ram_we),
        .ram_addr   (ram_addr),
        .ram_wdata  (ram_wdata),
        .ram_rdata  (ram_rdata)
    );

    // =====================================================
    // Data RAM
    // =====================================================
    data_ram u_ram (
        .clk   (clk),
        .we    (ram_we),
        .addr  (ram_addr),
        .wdata (ram_wdata),
        .rdata (ram_rdata)
    );

    // =====================================================
    // Program ROM
    // =====================================================
    prog_rom u_rom (
        .addr  (pc),
        .instr (instr)
    );

    // =====================================================
    // UART TX - address 0xF0
    // =====================================================
    wire tx_busy;
    wire tx_start;

    assign tx_start =
        dreq && dwe && (daddr == 8'hF0);

    uart_tx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) u_uart_tx (
        .clk   (clk),
        .rst_n (rst_n),
        .start (tx_start),
        .data  (dwdata),
        .tx    (uart_tx),
        .busy  (tx_busy)
    );

    // =====================================================
    // UART RX
    // =====================================================
    wire [7:0] rx_data;
    wire       rx_valid;

    reg [7:0] rx_buf;
    reg       rx_pending;

    uart_rx #(
        .CLKS_PER_BIT(CLKS_PER_BIT)
    ) u_uart_rx (
        .clk   (clk),
        .rst_n (rst_n),
        .rx    (uart_rx),
        .data  (rx_data),
        .valid (rx_valid)
    );

    // RX mailbox
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_buf     <= 8'h00;
            rx_pending <= 1'b0;
        end else begin
            if (rx_valid) begin
                rx_buf     <= rx_data;
                rx_pending <= 1'b1;
            end else if (dreq && !dwe && (daddr == 8'hF2)) begin
                rx_pending <= 1'b0;
            end
        end
    end

    // =====================================================
    // Read data mux
    // 0x00 - 0x0F : AHB RAM
    // 0xF1        : UART status
    // 0xF2        : UART RX data
    // =====================================================
    reg [7:0] read_data;

    always @(*) begin
        case (daddr)
            8'hF1:
                read_data = {6'b000000, rx_pending, tx_busy};

            8'hF2:
                read_data = rx_buf;

            default: begin
                if (daddr <= 8'h0F)
                    read_data = master_read_data;
                else
                    read_data = 8'h00;
            end
        endcase
    end

    assign drdata = read_data;

    // =====================================================
    // Pipelined RISC 8-bit CPU
    // =====================================================
    risc8_pipe u_cpu (
        .clk       (clk),
        .rst_n     (rst_n),

        .pc_out    (pc),
        .instr_in  (instr),

        .dreq      (dreq),
        .dwe       (dwe),
        .daddr     (daddr),
        .dwdata    (dwdata),
        .ddone     (ddone),
        .drdata    (drdata),

        .retire    (retire),
        .halted    (halted)
    );

endmodule
