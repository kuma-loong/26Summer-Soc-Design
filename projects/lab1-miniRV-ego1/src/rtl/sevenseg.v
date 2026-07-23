`timescale 1ns / 1ps

// Eight-digit hexadecimal display.  EGO1 segment and digit outputs are
// driven with active-high polarity as required by the board configuration.
module sevenseg(
    input wire clk, input wire rst, input wire [31:0] value,
    output reg [7:0] dig_en, output reg [7:0] dig_seg,
    output wire [7:0] dig_seg1
);
    reg [15:0] scan_count;
    wire [2:0] digit = scan_count[15:13];
    reg [3:0] nibble;
    assign dig_seg1 = dig_seg;

    always @(*) begin
        dig_en = 8'b00000001 << digit;
        case (digit)
            3'd0: nibble=value[3:0];   3'd1: nibble=value[7:4];
            3'd2: nibble=value[11:8];  3'd3: nibble=value[15:12];
            3'd4: nibble=value[19:16]; 3'd5: nibble=value[23:20];
            3'd6: nibble=value[27:24]; default: nibble=value[31:28];
        endcase
        case (nibble)
            4'h0: dig_seg=8'b11111100; 4'h1: dig_seg=8'b01100000;
            4'h2: dig_seg=8'b11011010; 4'h3: dig_seg=8'b11110010;
            4'h4: dig_seg=8'b01100110; 4'h5: dig_seg=8'b10110110;
            4'h6: dig_seg=8'b10111110; 4'h7: dig_seg=8'b11100000;
            4'h8: dig_seg=8'b11111110; 4'h9: dig_seg=8'b11110110;
            4'ha: dig_seg=8'b11101110; 4'hb: dig_seg=8'b00111110;
            4'hc: dig_seg=8'b10011100; 4'hd: dig_seg=8'b01111010;
            4'he: dig_seg=8'b10011110; default: dig_seg=8'b10001110;
        endcase
    end

    always @(posedge clk)
        if (rst) scan_count <= 0; else scan_count <= scan_count + 1'b1;
endmodule
