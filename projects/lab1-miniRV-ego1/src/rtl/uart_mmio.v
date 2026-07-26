`timescale 1ns / 1ps

// Buffered 8-N-1 UART compatible with the AXI UartLite register meanings
// used by the course software.
module uart_mmio #(
    parameter CLOCK_HZ = 50_000_000,
    parameter BAUD = 115_200,
    parameter DIVISOR = CLOCK_HZ / BAUD,
    parameter RX_FIFO_DEPTH = 16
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
    reg rx_busy;
    reg rx_sync1, rx_sync2;

    localparam RX_PTR_WIDTH = (RX_FIFO_DEPTH <= 2) ? 1 : $clog2(RX_FIFO_DEPTH);
    localparam RX_COUNT_WIDTH = $clog2(RX_FIFO_DEPTH + 1);
    reg [7:0] rx_fifo [0:RX_FIFO_DEPTH-1];
    reg [RX_PTR_WIDTH-1:0] rx_read_ptr;
    reg [RX_PTR_WIDTH-1:0] rx_write_ptr;
    reg [RX_COUNT_WIDTH-1:0] rx_fifo_count;

    wire rx_fifo_empty = rx_fifo_count == 0;
    wire rx_fifo_full = rx_fifo_count == RX_FIFO_DEPTH;
    wire rx_pop = rx_read && !rx_fifo_empty;
    wire rx_byte_done = rx_busy && (rx_count == 0) &&
                        (rx_bits == 8) && rx_sync2;
    // If a read and a receive complete together while full, the read frees
    // one slot in time for the new byte.
    wire rx_push = rx_byte_done && (!rx_fifo_full || rx_pop);

    assign rx_data = rx_fifo_empty ? 8'h00 : rx_fifo[rx_read_ptr];
    assign status = {tx_busy, !tx_busy, rx_fifo_full, !rx_fifo_empty};

    always @(posedge clk) begin
        if (rst) begin
            tx<=1'b1; tx_count<=0; tx_bits<=0; tx_shift<=10'h3ff; tx_busy<=0;
            rx_count<=0; rx_bits<=0; rx_shift<=0;
            rx_busy<=0; rx_sync1<=1; rx_sync2<=1;
            rx_read_ptr<=0; rx_write_ptr<=0; rx_fifo_count<=0;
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

            if (ctrl_write && ctrl_data[1]) begin
                rx_read_ptr <= 0;
                rx_write_ptr <= 0;
                rx_fifo_count <= 0;
            end else begin
                if (rx_push) begin
                    rx_fifo[rx_write_ptr] <= rx_shift;
                    if (rx_write_ptr == RX_FIFO_DEPTH - 1)
                        rx_write_ptr <= 0;
                    else
                        rx_write_ptr <= rx_write_ptr + 1'b1;
                end
                if (rx_pop) begin
                    if (rx_read_ptr == RX_FIFO_DEPTH - 1)
                        rx_read_ptr <= 0;
                    else
                        rx_read_ptr <= rx_read_ptr + 1'b1;
                end
                case ({rx_push, rx_pop})
                    2'b10: rx_fifo_count <= rx_fifo_count + 1'b1;
                    2'b01: rx_fifo_count <= rx_fifo_count - 1'b1;
                    default: rx_fifo_count <= rx_fifo_count;
                endcase
            end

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
                    end
                end else rx_count <= rx_count - 1'b1;
            end
        end
    end
endmodule
