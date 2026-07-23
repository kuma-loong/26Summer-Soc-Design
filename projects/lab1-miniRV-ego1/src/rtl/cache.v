`timescale 1ns / 1ps

// Small direct-mapped, one-word-line cache.  Reads allocate; data writes are
// write-through and invalidate the addressed line.  Peripheral addresses are
// deliberately uncached so MMIO reads always reach the device.
module cache #(
    parameter READ_ONLY = 0,
    parameter LINES = 64,
    parameter INDEX_BITS = $clog2(LINES)
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        cpu_req,
    input  wire [ 3:0] cpu_ren,
    input  wire [31:0] cpu_addr,
    input  wire [ 3:0] cpu_wen,
    input  wire [31:0] cpu_wdata,
    output wire        cpu_ready,
    output reg         cpu_rvalid,
    output reg  [31:0] cpu_rdata,
    output reg         cpu_wresp,
    output reg         bus_rreq,
    output reg  [ 3:0] bus_ren,
    output reg  [31:0] bus_addr,
    input  wire        bus_rready,
    input  wire        bus_rvalid,
    input  wire [31:0] bus_rdata,
    output reg  [ 3:0] bus_wen,
    output reg  [31:0] bus_wdata,
    input  wire        bus_wready,
    input  wire        bus_wresp
);
    localparam IDLE = 2'd0, WAIT_READ = 2'd1, WAIT_WRITE = 2'd2;
    reg [1:0] state;
    reg [31:0] pending_addr;
    reg [INDEX_BITS-1:0] pending_index;
    reg [31-INDEX_BITS-2:0] pending_tag;
    reg valid [0:LINES-1];
    reg [31-INDEX_BITS-2:0] tags [0:LINES-1];
    reg [31:0] data [0:LINES-1];
    integer i;

    wire [INDEX_BITS-1:0] index = cpu_addr[INDEX_BITS+1:2];
    wire [31-INDEX_BITS-2:0] tag = cpu_addr[31:INDEX_BITS+2];
    wire cacheable = cpu_addr[31:16] != 16'hffff;
    wire hit = cacheable && valid[index] && tags[index] == tag;
    assign cpu_ready = state == IDLE;

    always @(posedge clk) begin
        cpu_rvalid <= 1'b0;
        cpu_wresp  <= 1'b0;
        if (rst) begin
            state <= IDLE;
            bus_rreq <= 1'b0;
            bus_ren  <= 4'h0;
            bus_wen  <= 4'h0;
            for (i = 0; i < LINES; i = i + 1) valid[i] <= 1'b0;
        end else begin
            case (state)
                IDLE: if (cpu_req) begin
                    if ((|cpu_ren) && hit) begin
                        cpu_rvalid <= 1'b1;
                        cpu_rdata  <= data[index];
                    end else if (|cpu_ren) begin
                        pending_addr  <= cpu_addr;
                        pending_index <= index;
                        pending_tag   <= tag;
                        bus_rreq <= 1'b1;
                        bus_ren  <= cpu_ren;
                        bus_addr <= cpu_addr;
                        state <= WAIT_READ;
                    end else if (!READ_ONLY && (|cpu_wen)) begin
                        valid[index] <= 1'b0;
                        pending_addr <= cpu_addr;
                        bus_wen   <= cpu_wen;
                        bus_addr  <= cpu_addr;
                        bus_wdata <= cpu_wdata;
                        state <= WAIT_WRITE;
                    end
                end
                WAIT_READ: begin
                    if (bus_rready) begin
                        bus_rreq <= 1'b0;
                        bus_ren  <= 4'h0;
                    end
                    if (bus_rvalid) begin
                        cpu_rvalid <= 1'b1;
                        cpu_rdata  <= bus_rdata;
                        if (pending_addr[31:16] != 16'hffff) begin
                            valid[pending_index] <= 1'b1;
                            tags[pending_index]  <= pending_tag;
                            data[pending_index]  <= bus_rdata;
                        end
                        state <= IDLE;
                    end
                end
                WAIT_WRITE: begin
                    if (bus_wready)
                        bus_wen <= 4'h0;
                    if (bus_wresp) begin
                        cpu_wresp <= 1'b1;
                        state <= IDLE;
                    end
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
