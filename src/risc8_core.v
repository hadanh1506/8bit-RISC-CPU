
`timescale 1ns/1ps

module risc8_core (
    input wire         clk,
    input wire         rst_n,

    // Instruction ROM interface
    output wire [7:0]  pc_out,
    input wire [15:0] instr_in,

    // Data bus
    output wire [7:0]  mem_addr,
    output wire [7:0]  mem_wdata,
    output wire        mem_we,
    output wire        mem_re,
    input wire [7:0]  mem_rdata,
    input wire        mem_ready,

    // Status
    output wire        halted
);

// Opcodes
localparam OP_NOP  = 4'h0;
localparam OP_ADD  = 4'h1;
localparam OP_SUB  = 4'h2;
localparam OP_AND  = 4'h3;
localparam OP_OR   = 4'h4;
localparam OP_XOR  = 4'h5;
localparam OP_SHL  = 4'h6;
localparam OP_SHR  = 4'h7;
localparam OP_LDI  = 4'h8;
localparam OP_ADDI = 4'h9;
localparam OP_LD   = 4'hA;
localparam OP_ST   = 4'hB;
localparam OP_BEQZ = 4'hC;
localparam OP_BNEZ = 4'hD;
localparam OP_JMP  = 4'hE;
localparam OP_HALT = 4'hF;

// FSM states
localparam S_FETCH  = 2'd0;
localparam S_DECODE = 2'd1;
localparam S_EXEC   = 2'd2;
localparam S_HALT   = 2'd3;

reg [1:0] state;
reg [7:0] pc;
reg [15:0] ir;
reg [7:0] opa;
reg [7:0] opb;

// Instruction fields
wire [3:0] op  = ir[15:12];
wire [2:0] rd  = ir[11:9];
wire [2:0] rs1 = ir[8:6];
wire [2:0] rs2 = ir[5:3];
wire [7:0] imm = ir[7:0];

wire exec = (state == S_EXEC);

wire is_rtype = (op >= OP_ADD) && (op <= OP_SHR);
wire [2:0] raddr_b = is_rtype ? rs2 : rd;

wire [7:0] rdata_a;
wire [7:0] rdata_b;
wire [7:0] alu_y;

wire is_load  = (op == OP_LD);
wire is_store = (op == OP_ST);
wire is_memory_op = is_load || is_store;

// Register write control
wire reg_we =
    exec &&
    (op >= OP_ADD) &&
    (op <= OP_LD) &&
    (!is_load || mem_ready);

wire [7:0] reg_wdata =
    is_load ? mem_rdata : alu_y;

// Register file
regfile u_regfile (
    .clk     (clk),
    .rst_n   (rst_n),
    .we      (reg_we),
    .waddr   (rd),
    .wdata   (reg_wdata),
    .raddr_a (rs1),
    .rdata_a (rdata_a),
    .raddr_b (raddr_b),
    .rdata_b (rdata_b)
);

// Operand selection
wire [7:0] opa_next =
    (op == OP_ADDI) ? rdata_b : rdata_a;

wire [7:0] opb_next =
    ((op == OP_LDI) || (op == OP_ADDI)) ? imm : rdata_b;

// ALU
alu u_alu (
    .op (op),
    .a  (opa),
    .b  (opb),
    .y  (alu_y)
);

// Memory interface
assign mem_addr  = opa;
assign mem_wdata = opb;
assign mem_we    = exec && is_store;
assign mem_re    = exec && is_load;

// Branch control
wire rd_is_zero = (opb == 8'h00);

wire take_branch =
    (op == OP_JMP) ||
    ((op == OP_BEQZ) && rd_is_zero) ||
    ((op == OP_BNEZ) && !rd_is_zero);

// CPU FSM
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        state <= S_FETCH;
        pc    <= 8'h00;
        ir    <= 16'h0000;
        opa   <= 8'h00;
        opb   <= 8'h00;
    end else begin
        case (state)

            S_FETCH: begin
                ir    <= instr_in;
                pc    <= pc + 8'd1;
                state <= S_DECODE;
            end

            S_DECODE: begin
                opa   <= opa_next;
                opb   <= opb_next;
                state <= S_EXEC;
            end

            S_EXEC: begin
                if (is_memory_op && !mem_ready) begin
                    state <= S_EXEC;
                end else begin
                    if (take_branch)
                        pc <= imm;

                    if (op == OP_HALT)
                        state <= S_HALT;
                    else
                        state <= S_FETCH;
                end
            end

            S_HALT: begin
                state <= S_HALT;
            end

            default: begin
                state <= S_HALT;
            end

        endcase
    end
end

assign pc_out = pc;
assign halted = (state == S_HALT);

endmodule
