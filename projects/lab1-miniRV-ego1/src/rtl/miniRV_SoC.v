`timescale 1ns / 1ps

`include "defines.vh"

module miniRV_SoC(
    input  wire         fpga_clk,
    input  wire         fpga_rst,   // Low Active
    input  wire [15:0]  sw,
    output wire [15:0]  led,
    output wire [ 7:0]  dig_en,
    output wire [ 7:0]  dig_seg,    // {CA, CB, ..., CG, DP}
    output wire [ 7:0]  dig_seg1,
    input  wire         rx,
    output wire         tx
);

`ifdef RUN_TRACE
    wire sys_clk = fpga_clk;
    wire sys_rst = fpga_rst;
`else
    wire pll_clk1;
    wire pll_lock;
    wire sys_clk = pll_clk1;
    (* ASYNC_REG = "TRUE" *) reg sys_rst_meta;
    (* ASYNC_REG = "TRUE" *) reg sys_rst;
    always @(posedge pll_clk1) begin
        sys_rst_meta <= !fpga_rst | !pll_lock;
        sys_rst <= sys_rst_meta;
    end

    clk_wiz_0 U_clkgen (
        .clk_in1    (fpga_clk),
        .locked     (pll_lock),
        .clk_out1   (pll_clk1)
    );
`endif

    wire [31:0] cpu_debug_pc;
    wire [31:0] cpu_awaddr, cpu_wdata, cpu_araddr, cpu_rdata;
    wire [ 7:0] cpu_awlen, cpu_arlen;
    wire [ 2:0] cpu_awsize, cpu_arsize;
    wire [ 1:0] cpu_awburst, cpu_arburst, cpu_bresp, cpu_rresp;
    wire [ 3:0] cpu_wstrb;
    wire cpu_awvalid, cpu_awready, cpu_wlast, cpu_wvalid, cpu_wready;
    wire cpu_bvalid, cpu_bready, cpu_arvalid, cpu_arready;
    wire cpu_rlast, cpu_rvalid, cpu_rready;

    cpu_top U_cpu (
        .cpu_clk        (sys_clk),
        .cpu_rst        (sys_rst),
        .debug_pc       (cpu_debug_pc),
        .m_axi_awaddr(cpu_awaddr), .m_axi_awlen(cpu_awlen),
        .m_axi_awsize(cpu_awsize), .m_axi_awburst(cpu_awburst),
        .m_axi_awvalid(cpu_awvalid), .m_axi_awready(cpu_awready),
        .m_axi_wdata(cpu_wdata), .m_axi_wstrb(cpu_wstrb),
        .m_axi_wlast(cpu_wlast), .m_axi_wvalid(cpu_wvalid), .m_axi_wready(cpu_wready),
        .m_axi_bresp(cpu_bresp), .m_axi_bvalid(cpu_bvalid), .m_axi_bready(cpu_bready),
        .m_axi_araddr(cpu_araddr), .m_axi_arlen(cpu_arlen),
        .m_axi_arsize(cpu_arsize), .m_axi_arburst(cpu_arburst),
        .m_axi_arvalid(cpu_arvalid), .m_axi_arready(cpu_arready),
        .m_axi_rdata(cpu_rdata), .m_axi_rresp(cpu_rresp), .m_axi_rlast(cpu_rlast),
        .m_axi_rvalid(cpu_rvalid), .m_axi_rready(cpu_rready)
    );

`ifdef RUN_TRACE
    bram_axi U_bram (
        .s_aclk(sys_clk), .s_aresetn(!sys_rst),
        .s_axi_awid(4'h0), .s_axi_awaddr(cpu_awaddr), .s_axi_awlen(cpu_awlen),
        .s_axi_awsize(cpu_awsize), .s_axi_awburst(cpu_awburst), .s_axi_awlock(1'b0),
        .s_axi_awcache(4'h0), .s_axi_awprot(3'h0), .s_axi_awvalid(cpu_awvalid),
        .s_axi_awready(cpu_awready), .s_axi_wdata(cpu_wdata), .s_axi_wstrb(cpu_wstrb),
        .s_axi_wlast(cpu_wlast), .s_axi_wvalid(cpu_wvalid), .s_axi_wready(cpu_wready),
        .s_axi_bid(), .s_axi_bresp(cpu_bresp), .s_axi_bvalid(cpu_bvalid), .s_axi_bready(cpu_bready),
        .s_axi_arid(4'h0), .s_axi_araddr(cpu_araddr), .s_axi_arlen(cpu_arlen),
        .s_axi_arsize(cpu_arsize), .s_axi_arburst(cpu_arburst), .s_axi_arlock(1'b0),
        .s_axi_arcache(4'h0), .s_axi_arprot(3'h0), .s_axi_arvalid(cpu_arvalid),
        .s_axi_arready(cpu_arready), .s_axi_rid(), .s_axi_rdata(cpu_rdata),
        .s_axi_rresp(cpu_rresp), .s_axi_rlast(cpu_rlast), .s_axi_rvalid(cpu_rvalid),
        .s_axi_rready(cpu_rready)
    );
    assign led=cpu_debug_pc[17:2]; assign dig_en=0; assign dig_seg=0; assign dig_seg1=0; assign tx=1;
`else
    wire [15:0] peripheral_led;
    wire [31:0] peripheral_dig_value;
    axi_ram #(.WORDS(32768)) U_bram (
        .clk(sys_clk), .rst(sys_rst),
        .switch_i(sw), .led_o(peripheral_led), .dig_value(peripheral_dig_value),
        .uart_rx(rx), .uart_tx(tx),
        .s_axi_awaddr(cpu_awaddr), .s_axi_awvalid(cpu_awvalid), .s_axi_awready(cpu_awready),
        .s_axi_wdata(cpu_wdata), .s_axi_wstrb(cpu_wstrb), .s_axi_wvalid(cpu_wvalid),
        .s_axi_wready(cpu_wready), .s_axi_bresp(cpu_bresp), .s_axi_bvalid(cpu_bvalid),
        .s_axi_bready(cpu_bready), .s_axi_araddr(cpu_araddr), .s_axi_arvalid(cpu_arvalid),
        .s_axi_arready(cpu_arready), .s_axi_rdata(cpu_rdata), .s_axi_rresp(cpu_rresp),
        .s_axi_rlast(cpu_rlast), .s_axi_rvalid(cpu_rvalid), .s_axi_rready(cpu_rready)
    );
    sevenseg U_display (
        .clk(sys_clk), .rst(sys_rst), .value(peripheral_dig_value),
        .dig_en(dig_en), .dig_seg(dig_seg), .dig_seg1(dig_seg1)
    );
    assign led=peripheral_led;
`endif

endmodule
