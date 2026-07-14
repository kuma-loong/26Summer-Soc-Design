`timescale 1ns / 1ps

`include "defines.vh"

module ALU (
    input  wire         rst,
    input  wire         clk,
    input  wire [ 4:0]  op,
    input  wire [31:0]  a,
    input  wire [31:0]  b,

    output reg  [31:0]  c,
    output reg          br,
    output wire         busy
);

    wire        mul_flag;
    wire        mulu_flag;
    wire [63:0] mul_res;
    wire [65:0] mulu_res;
    wire        mul_busy;
    wire        mulu_busy;

    wire        div_flag;
    wire        divu_flag;
    wire [31:0] div_quo;
    wire [31:0] divu_quo;
    wire [31:0] div_rem;
    wire [31:0] divu_rem;
    wire        div_busy;
    wire        divu_busy;

    reg  [ 4:0] op_r;
    reg  [31:0] a_r;
    reg  [31:0] b_r;

    wire [31:0] div_a_abs = a[31] ? (~a + 1'b1) : a;
    wire [31:0] div_b_abs = b[31] ? (~b + 1'b1) : b;
    wire [ 4:0] active_op = (op_r != `ALU_ADD) ? op_r : op;

    wire [31:0] div_signed_quo = (b_r == 32'h0) ? 32'hFFFF_FFFF :
                                   (a_r[31] ^ b_r[31]) ? (~div_quo + 1'b1) : div_quo;
    wire [31:0] div_signed_rem = (b_r == 32'h0) ? a_r :
                                   a_r[31] ? (~div_rem + 1'b1) : div_rem;

    always @(*) begin
        case (active_op)
            `ALU_ADD  : c = a + b;
            `ALU_SUB  : c = a - b;
            `ALU_AND  : c = a & b;
            `ALU_OR   : c = a | b;
            `ALU_XOR  : c = a ^ b;
            `ALU_SLL  : c = a << b[4:0];
            `ALU_SRL  : c = a >> b[4:0];
            `ALU_SRA  : c = $signed(a) >>> b[4:0];
            `ALU_SLT  : c = {31'h0, $signed(a) < $signed(b)};
            `ALU_SLTU : c = {31'h0, a < b};
            `ALU_MUL  : c = mul_res[31:0];
            `ALU_MULH : c = mul_res[63:32];
            `ALU_MULHU: c = mulu_res[63:32];
            `ALU_DIV  : c = div_signed_quo;
            `ALU_DIVU : c = divu_quo;
            `ALU_REM  : c = div_signed_rem;
            `ALU_REMU : c = divu_rem;
            default   : c = 32'h0;
        endcase
    end

    always @(*) begin
        case (op)
            `ALU_EQ  : br = (a == b);
            `ALU_NE  : br = (a != b);
            `ALU_SLT : br = ($signed(a) < $signed(b));
            `ALU_SLTU: br = (a < b);
            `ALU_GE  : br = ($signed(a) >= $signed(b));
            `ALU_GEU : br = (a >= b);
            default  : br = 1'b0;
        endcase
    end

    assign mul_flag  = (op == `ALU_MUL)  | (op == `ALU_MULH);
    assign mulu_flag = (op == `ALU_MULHU);
    assign div_flag  = (op == `ALU_DIV)  | (op == `ALU_REM);
    assign divu_flag = (op == `ALU_DIVU) | (op == `ALU_REMU);
    assign busy      = mul_busy | mulu_busy | div_busy | divu_busy;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            op_r <= `ALU_ADD;
            a_r  <= 32'h0;
            b_r  <= 32'h0;
        end else if (mul_flag | mulu_flag | div_flag | divu_flag) begin
            op_r <= op;
            a_r  <= a;
            b_r  <= b;
        end else if (!busy) begin
            op_r <= `ALU_ADD;
        end
    end

    multiplier #(32) U_mul (
        .clk    (clk),
        .rst    (rst),
        .x      (a),
        .y      (b),
        .start  (mul_flag),
        .z      (mul_res),
        .busy   (mul_busy)
    );

    multiplier #(33) U_mulu (
        .clk    (clk),
        .rst    (rst),
        .x      ({1'b0, a}),
        .y      ({1'b0, b}),
        .start  (mulu_flag),
        .z      (mulu_res),
        .busy   (mulu_busy)
    );

    divider #(32) U_div (
        .clk    (clk),
        .rst    (rst),
        .x      (div_a_abs),
        .y      (div_b_abs),
        .start  (div_flag),
        .z      (div_quo),
        .r      (div_rem),
        .busy   (div_busy)
    );

    divider #(32) U_divu (
        .clk    (clk),
        .rst    (rst),
        .x      (a),
        .y      (b),
        .start  (divu_flag),
        .z      (divu_quo),
        .r      (divu_rem),
        .busy   (divu_busy)
    );

endmodule
