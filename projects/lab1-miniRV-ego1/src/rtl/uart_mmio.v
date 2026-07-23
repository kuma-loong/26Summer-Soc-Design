`timescale 1ns / 1ps

// One-byte RX buffer and an 8-N-1 transmitter compatible with the AXI
// UartLite register meanings used by the course software.
module uart_mmio #(
    parameter CLOCK_HZ = 50_000_000,
    parameter BAUD = 115_200,
    parameter DIVISOR = CLOCK_HZ / BAUD
)(
    input wire clk, input wire rst,
    input wire rx, output reg tx,
    input wire tx_write, input wire [7:0] tx_data,
    input wire ctrl_write, input wire [1:0] ctrl_data,
    input wire rx_read, output wire [7:0] rx_data,
    output wire [3:0] status
);
    reg [15:0] tx_count;
    reg [3:0] tx_bits;
    reg [9:0] tx_shift;
    reg tx_busy;
    reg [15:0] rx_count;
    reg [3:0] rx_bits;
    reg [7:0] rx_shift;
    reg [7:0] rx_byte;
    reg rx_busy, rx_valid;
    reg rx_sync1, rx_sync2;

    assign rx_data = rx_byte;
    assign status = {tx_busy, !tx_busy, rx_valid, rx_valid};

    always @(posedge clk) begin
        if (rst) begin
            tx<=1'b1; tx_count<=0; tx_bits<=0; tx_shift<=10'h3ff; tx_busy<=0;
            rx_count<=0; rx_bits<=0; rx_shift<=0; rx_byte<=0;
            rx_busy<=0; rx_valid<=0; rx_sync1<=1; rx_sync2<=1;
        end else begin
            rx_sync1 <= rx;
            rx_sync2 <= rx_sync1;

            if (ctrl_write && ctrl_data[0]) begin
                tx_busy <= 1'b0;
                tx <= 1'b1;
            end else if (tx_write && !tx_busy) begin
                tx_shift <= {1'b1, tx_data, 1'b0};
                tx_bits <= 4'd10;
                tx_count <= DIVISOR - 1;
                tx <= 1'b0;
                tx_busy <= 1'b1;
            end else if (tx_busy) begin
                if (tx_count == 0) begin
                    tx_shift <= {1'b1, tx_shift[9:1]};
                    tx_bits <= tx_bits - 1'b1;
                    tx <= tx_shift[1];
                    tx_count <= DIVISOR - 1;
                    if (tx_bits == 1) begin
                        tx_busy <= 1'b0;
                        tx <= 1'b1;
                    end
                end else tx_count <= tx_count - 1'b1;
            end

            if ((ctrl_write && ctrl_data[1]) || rx_read)
                rx_valid <= 1'b0;
            if (!rx_busy && !rx_sync2) begin
                rx_busy <= 1'b1;
                rx_count <= (DIVISOR + (DIVISOR / 2)) - 1;
                rx_bits <= 0;
            end else if (rx_busy) begin
                if (rx_count == 0) begin
                    if (rx_bits < 8) begin
                        rx_shift[rx_bits] <= rx_sync2;
                        rx_bits <= rx_bits + 1'b1;
                        rx_count <= DIVISOR - 1;
                    end else begin
                        rx_busy <= 1'b0;
                        if (rx_sync2) begin
                            rx_byte <= rx_shift;
                            rx_valid <= 1'b1;
                        end
                    end
                end else rx_count <= rx_count - 1'b1;
            end
        end
    end
endmodule
