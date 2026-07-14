`timescale 1ns / 1ps

module divider #(
    parameter WIDTH = 32
)(
    input  wire                 clk,
    input  wire                 rst,
    input  wire [WIDTH-1:0]     x,
    input  wire [WIDTH-1:0]     y,
    input  wire                 start,
    output reg  [WIDTH-1:0]     z,
    output reg  [WIDTH-1:0]     r,
    output reg                  busy
);

    localparam COUNT_WIDTH = $clog2(WIDTH + 1);

    reg [WIDTH-1:0]       dividend;
    reg [WIDTH-1:0]       divisor;
    reg [WIDTH-1:0]       quotient;
    reg [WIDTH:0]         remainder;
    reg [COUNT_WIDTH-1:0] count;
    reg                   divide_by_zero;

    reg [WIDTH:0]         remainder_shifted;
    reg [WIDTH:0]         remainder_next;
    reg [WIDTH-1:0]       quotient_next;

    // Unsigned restoring division. Signed quotient/remainder correction is
    // performed by the ALU after this module finishes.
    always @(*) begin
        remainder_shifted = {remainder[WIDTH-1:0], dividend[WIDTH-1]};
        if (remainder_shifted >= {1'b0, divisor}) begin
            remainder_next = remainder_shifted - {1'b0, divisor};
            quotient_next  = {quotient[WIDTH-2:0], 1'b1};
        end else begin
            remainder_next = remainder_shifted;
            quotient_next  = {quotient[WIDTH-2:0], 1'b0};
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            z              <= {WIDTH{1'b0}};
            r              <= {WIDTH{1'b0}};
            busy           <= 1'b0;
            dividend       <= {WIDTH{1'b0}};
            divisor        <= {WIDTH{1'b0}};
            quotient       <= {WIDTH{1'b0}};
            remainder      <= {(WIDTH + 1){1'b0}};
            count          <= {COUNT_WIDTH{1'b0}};
            divide_by_zero <= 1'b0;
        end else if (start && !busy) begin
            busy           <= 1'b1;
            dividend       <= x;
            divisor        <= y;
            quotient       <= {WIDTH{1'b0}};
            remainder      <= {(WIDTH + 1){1'b0}};
            count          <= {COUNT_WIDTH{1'b0}};
            divide_by_zero <= (y == {WIDTH{1'b0}});
        end else if (busy) begin
            if (divide_by_zero) begin
                z    <= {WIDTH{1'b1}};
                r    <= dividend;
                busy <= 1'b0;
            end else begin
                dividend  <= {dividend[WIDTH-2:0], 1'b0};
                quotient  <= quotient_next;
                remainder <= remainder_next;
                if (count == WIDTH - 1) begin
                    z    <= quotient_next;
                    r    <= remainder_next[WIDTH-1:0];
                    busy <= 1'b0;
                end else begin
                    count <= count + 1'b1;
                end
            end
        end
    end

endmodule
