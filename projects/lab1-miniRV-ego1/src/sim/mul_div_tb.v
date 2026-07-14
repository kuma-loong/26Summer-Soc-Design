`timescale 1ns / 1ps

`include "defines.vh"

module mul_div_tb;

    reg         clk;
    reg         rst;
    reg  [ 4:0] op;
    reg  [31:0] a;
    reg  [31:0] b;
    wire [31:0] c;
    wire        br;
    wire        busy;

    integer failures;

    ALU U_ALU (
        .rst  (rst),
        .clk  (clk),
        .op   (op),
        .a    (a),
        .b    (b),
        .c    (c),
        .br   (br),
        .busy (busy)
    );

    always #5 clk = !clk;

    task check_operation;
        input [ 7:0] test_id;
        input [ 4:0] test_op;
        input [31:0] lhs;
        input [31:0] rhs;
        input [31:0] expected;
        begin
            @(negedge clk);
            a  = lhs;
            b  = rhs;
            op = test_op;
            @(posedge clk);
            #1 op = `ALU_ADD;
            wait (busy == 1'b1);
            wait (busy == 1'b0);
            #1;
            if (c !== expected) begin
                $display("FAIL test=%0d op=%h lhs=%h rhs=%h expected=%h actual=%h",
                         test_id, test_op, lhs, rhs, expected, c);
                failures = failures + 1;
            end else begin
                $display("PASS test=%0d result=%h", test_id, c);
            end
            @(posedge clk);
            #1;
        end
    endtask

    initial begin
        clk      = 1'b0;
        rst      = 1'b1;
        op       = `ALU_ADD;
        a        = 32'h0;
        b        = 32'h0;
        failures = 0;

        repeat (2) @(posedge clk);
        #1 rst = 1'b0;

        check_operation(1,  `ALU_MUL,   32'hFFFF_FFF9, 32'h0000_0003, 32'hFFFF_FFEB);
        check_operation(2,  `ALU_MULH,  32'h8000_0000, 32'h0000_0002, 32'hFFFF_FFFF);
        check_operation(3,  `ALU_MULHU, 32'hFFFF_FFFF, 32'hFFFF_FFFF, 32'hFFFF_FFFE);
        check_operation(4,  `ALU_DIV,   32'hFFFF_FFF9, 32'h0000_0003, 32'hFFFF_FFFE);
        check_operation(5,  `ALU_REM,   32'hFFFF_FFF9, 32'h0000_0003, 32'hFFFF_FFFF);
        check_operation(6,  `ALU_DIVU,  32'hFFFF_FFFF, 32'h0000_0002, 32'h7FFF_FFFF);
        check_operation(7,  `ALU_REMU,  32'hFFFF_FFFF, 32'h0000_0002, 32'h0000_0001);
        check_operation(8,  `ALU_DIV,   32'h1234_5678, 32'h0000_0000, 32'hFFFF_FFFF);
        check_operation(9,  `ALU_REM,   32'h9234_5678, 32'h0000_0000, 32'h9234_5678);
        check_operation(10, `ALU_DIV,   32'h8000_0000, 32'hFFFF_FFFF, 32'h8000_0000);
        check_operation(11, `ALU_REM,   32'h8000_0000, 32'hFFFF_FFFF, 32'h0000_0000);

        if (failures == 0)
            $display("MUL_DIV_RESULT=PASS");
        else
            $display("MUL_DIV_RESULT=FAIL failures=%0d", failures);
        $finish;
    end

endmodule
