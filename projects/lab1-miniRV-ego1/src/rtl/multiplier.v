`timescale 1ns / 1ps

module multiplier #(
    parameter WIDTH = 32,
    parameter OUTPUT_WIDTH = WIDTH + WIDTH
)(
    input  wire                    clk,
    input  wire                    rst,
    input  wire [WIDTH-1:0]        x,
    input  wire [WIDTH-1:0]        y,
    input  wire                    start,
    output reg  [OUTPUT_WIDTH-1:0] z,
    output reg                     busy
);

    localparam COUNT_WIDTH = $clog2(WIDTH + 1);

    reg signed [OUTPUT_WIDTH-1:0] accum;
    reg signed [OUTPUT_WIDTH-1:0] shifted_x;
    reg signed [WIDTH-1:0]        shifted_y;
    reg                            previous_bit;
    reg        [COUNT_WIDTH-1:0]  count;
    reg signed [OUTPUT_WIDTH-1:0] accum_next;

    // Radix-2 Booth recoding: inspect the current multiplier bit and the
    // previous bit, then add or subtract the appropriately shifted operand.
    always @(*) begin
        case ({shifted_y[0], previous_bit})
            2'b01: accum_next = accum + shifted_x;
            2'b10: accum_next = accum - shifted_x;
            default: accum_next = accum;
        endcase
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            z             <= {OUTPUT_WIDTH{1'b0}};
            busy          <= 1'b0;
            accum         <= {OUTPUT_WIDTH{1'b0}};
            shifted_x     <= {OUTPUT_WIDTH{1'b0}};
            shifted_y     <= {WIDTH{1'b0}};
            previous_bit  <= 1'b0;
            count         <= {COUNT_WIDTH{1'b0}};
        end else if (start && !busy) begin
            busy          <= 1'b1;
            accum         <= {OUTPUT_WIDTH{1'b0}};
            shifted_x     <= {{WIDTH{x[WIDTH-1]}}, x};
            shifted_y     <= y;
            previous_bit  <= 1'b0;
            count         <= {COUNT_WIDTH{1'b0}};
        end else if (busy) begin
            accum         <= accum_next;
            shifted_x     <= shifted_x <<< 1;
            shifted_y     <= shifted_y >>> 1;
            previous_bit  <= shifted_y[0];
            if (count == WIDTH - 1) begin
                z    <= accum_next;
                busy <= 1'b0;
            end else begin
                count <= count + 1'b1;
            end
        end
    end

endmodule
