
`timescale 1ns/1ps

module tb_ahb_lite_ram_slave;

    reg HCLK, HRESETn;
    reg [7:0] HADDR, HWDATA;
    reg [1:0] HTRANS;
    reg HWRITE, HSEL, HREADY;

    wire [7:0] HRDATA;
    wire HREADYOUT, HRESP;

    wire ram_we;
    wire [3:0] ram_addr;
    wire [7:0] ram_wdata;
    wire [7:0] ram_rdata;

    reg [7:0] mem [0:15];
    integer errors;
    integer write_count;

    ahb_lite_ram_slave dut (
        .HCLK(HCLK),
        .HRESETn(HRESETn),
        .HADDR(HADDR),
        .HTRANS(HTRANS),
        .HWRITE(HWRITE),
        .HSEL(HSEL),
        .HREADY(HREADY),
        .HWDATA(HWDATA),
        .HRDATA(HRDATA),
        .HREADYOUT(HREADYOUT),
        .HRESP(HRESP),
        .ram_we(ram_we),
        .ram_addr(ram_addr),
        .ram_wdata(ram_wdata),
        .ram_rdata(ram_rdata)
    );

    assign ram_rdata = mem[ram_addr];

    always #5 HCLK = ~HCLK;

    // RAM synchronous write
    always @(posedge HCLK) begin
        if (ram_we) begin
            mem[ram_addr] <= ram_wdata;
            write_count <= write_count + 1;
        end
    end

    // Normal write transaction
    task ahb_write;
        input [7:0] addr;
        input [7:0] data;
        begin
            @(negedge HCLK);
            HSEL   = 1;
            HTRANS = 2'b10;
            HWRITE = 1;
            HADDR  = addr;

            @(negedge HCLK);
            HSEL   = 0;
            HTRANS = 2'b00;
            HWDATA = data;

            @(negedge HCLK);
        end
    endtask

    // Read transaction
    task ahb_read;
        input [7:0] addr;
        input [7:0] expected;
        begin
            @(negedge HCLK);
            HSEL   = 1;
            HTRANS = 2'b10;
            HWRITE = 0;
            HADDR  = addr;

            @(negedge HCLK);
            HSEL   = 0;
            HTRANS = 2'b00;

            #1;
            if (HRDATA !== expected) begin
                $display("READ FAIL: addr=%h data=%h expected=%h",
                         addr, HRDATA, expected);
                errors = errors + 1;
            end else begin
                $display("READ PASS: addr=%h data=%h",
                         addr, HRDATA);
            end

            @(negedge HCLK);
        end
    endtask

    // Write transaction with two wait cycles
    task ahb_write_wait;
        input [7:0] addr;
        input [7:0] data;
        integer count_before;
        begin
            count_before = write_count;

            // Address phase
            @(negedge HCLK);
            HSEL   = 1;
            HTRANS = 2'b10;
            HWRITE = 1;
            HADDR  = addr;

            // Data phase begins
            @(negedge HCLK);
            HSEL   = 0;
            HTRANS = 2'b00;
            HWDATA = data;
            HREADY = 0;

            // Hold wait state for two cycles
            repeat (2) begin
                @(negedge HCLK);
                #1;
                if (ram_we !== 1'b0) begin
                    $display("FAIL: RAM write during wait");
                    errors = errors + 1;
                end
            end

            // Release wait state
            HREADY = 1;
            #1;

            if (ram_we !== 1'b1) begin
                $display("FAIL: RAM write not enabled");
                errors = errors + 1;
            end

            @(posedge HCLK);
            #1;

            if (mem[addr[3:0]] !== data) begin
                $display("WAIT WRITE FAIL: addr=%h data=%h",
                         addr, mem[addr[3:0]]);
                errors = errors + 1;
            end else begin
                $display("WAIT WRITE PASS: addr=%h data=%h",
                         addr, mem[addr[3:0]]);
            end

            if (write_count != count_before + 1) begin
                $display("FAIL: Expected exactly one RAM write");
                errors = errors + 1;
            end

            @(negedge HCLK);
        end
    endtask

    initial begin
        $dumpfile("sim/tb_ahb_ram.vcd");
        $dumpvars(0, tb_ahb_lite_ram_slave);

        HCLK = 0;
        HRESETn = 0;
        HADDR = 0;
        HWDATA = 0;
        HTRANS = 0;
        HWRITE = 0;
        HSEL = 0;
        HREADY = 1;
        errors = 0;
        write_count = 0;

        for (integer i = 0; i < 16; i = i + 1)
            mem[i] = 0;

        repeat (2) @(negedge HCLK);
        HRESETn = 1;

        $display("AHB-Lite RAM SLAVE TEST");

        // Test 1: normal write/read
        ahb_write(8'h00, 8'h41);
        ahb_read(8'h00, 8'h41);

        // Test 2: second normal write/read
        ahb_write(8'h05, 8'hA5);
        ahb_read(8'h05, 8'hA5);

        // Test 3: write with two wait cycles
        ahb_write_wait(8'h03, 8'h3C);
        ahb_read(8'h03, 8'h3C);

        if (errors == 0)
            $display("AHB RAM TEST PASSED");
        else
            $display("AHB RAM TEST FAILED: %0d errors", errors);

        #20;
        $finish;
    end

    initial begin
        #5000;
        $display("TEST TIMEOUT");
        $finish;
    end

endmodule
