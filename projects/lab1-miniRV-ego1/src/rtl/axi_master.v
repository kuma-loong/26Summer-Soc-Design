`timescale 1ns / 1ps

// Single-outstanding AXI4 master.  A state machine arbitrates data writes,
// data reads and instruction reads in that priority order.
module axi_master(
    input wire clk, input wire rst,
    input wire ic_rreq, input wire [31:0] ic_addr,
    output reg ic_rready,
    output reg ic_rvalid, output reg [31:0] ic_rdata,
    input wire [3:0] dc_ren, input wire [31:0] dc_addr,
    output reg dc_rready,
    output reg dc_rvalid, output reg [31:0] dc_rdata,
    input wire [3:0] dc_wen, input wire [31:0] dc_wdata,
    output reg dc_wready,
    output reg dc_wresp,
    output reg [31:0] m_axi_awaddr, output wire [7:0] m_axi_awlen,
    output wire [2:0] m_axi_awsize, output wire [1:0] m_axi_awburst,
    output reg m_axi_awvalid, input wire m_axi_awready,
    output reg [31:0] m_axi_wdata, output reg [3:0] m_axi_wstrb,
    output wire m_axi_wlast, output reg m_axi_wvalid, input wire m_axi_wready,
    input wire [1:0] m_axi_bresp, input wire m_axi_bvalid, output reg m_axi_bready,
    output reg [31:0] m_axi_araddr, output wire [7:0] m_axi_arlen,
    output wire [2:0] m_axi_arsize, output wire [1:0] m_axi_arburst,
    output reg m_axi_arvalid, input wire m_axi_arready,
    input wire [31:0] m_axi_rdata, input wire [1:0] m_axi_rresp,
    input wire m_axi_rlast, input wire m_axi_rvalid, output reg m_axi_rready
);
    localparam IDLE=3'd0, AW=3'd1, W=3'd2, B=3'd3, AR=3'd4, R=3'd5;
    reg [2:0] state;
    reg read_is_data;
    assign m_axi_awlen=8'd0; assign m_axi_awsize=3'd2; assign m_axi_awburst=2'b01;
    assign m_axi_wlast=1'b1;
    assign m_axi_arlen=8'd0; assign m_axi_arsize=3'd2; assign m_axi_arburst=2'b01;

    always @(posedge clk) begin
        ic_rready<=1'b0; dc_rready<=1'b0; dc_wready<=1'b0;
        ic_rvalid<=1'b0; dc_rvalid<=1'b0; dc_wresp<=1'b0;
        if (rst) begin
            state<=IDLE; m_axi_awvalid<=0; m_axi_wvalid<=0; m_axi_bready<=0;
            m_axi_arvalid<=0; m_axi_rready<=0;
        end else case(state)
            IDLE: begin
                if (|dc_wen) begin
                    dc_wready<=1'b1;
                    m_axi_awaddr<=dc_addr; m_axi_wdata<=dc_wdata; m_axi_wstrb<=dc_wen;
                    m_axi_awvalid<=1; state<=AW;
                end else if (|dc_ren) begin
                    dc_rready<=1'b1;
                    m_axi_araddr<=dc_addr; read_is_data<=1; m_axi_arvalid<=1; state<=AR;
                end else if (ic_rreq) begin
                    ic_rready<=1'b1;
                    m_axi_araddr<=ic_addr; read_is_data<=0; m_axi_arvalid<=1; state<=AR;
                end
            end
            AW: if(m_axi_awready) begin m_axi_awvalid<=0; m_axi_wvalid<=1; state<=W; end
            W:  if(m_axi_wready) begin m_axi_wvalid<=0; m_axi_bready<=1; state<=B; end
            B:  if(m_axi_bvalid) begin m_axi_bready<=0; dc_wresp<=1; state<=IDLE; end
            AR: if(m_axi_arready) begin m_axi_arvalid<=0; m_axi_rready<=1; state<=R; end
            R:  if(m_axi_rvalid) begin
                    m_axi_rready<=0;
                    if(read_is_data) begin dc_rdata<=m_axi_rdata; dc_rvalid<=1; end
                    else begin ic_rdata<=m_axi_rdata; ic_rvalid<=1; end
                    state<=IDLE;
                end
            default: state<=IDLE;
        endcase
    end
endmodule
