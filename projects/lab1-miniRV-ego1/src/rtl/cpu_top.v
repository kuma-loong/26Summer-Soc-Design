`timescale 1ns / 1ps

`include "defines.vh"

module cpu_top(
    input  wire         cpu_clk,
    input  wire         cpu_rst,       // high active
    output wire [31:0]  debug_pc,

    output wire [31:0]  m_axi_awaddr,
    output wire [ 7:0]  m_axi_awlen,
    output wire [ 2:0]  m_axi_awsize,
    output wire [ 1:0]  m_axi_awburst,
    output wire         m_axi_awvalid,
    input  wire         m_axi_awready,
    output wire [31:0]  m_axi_wdata,
    output wire [ 3:0]  m_axi_wstrb,
    output wire         m_axi_wlast,
    output wire         m_axi_wvalid,
    input  wire         m_axi_wready,
    input  wire [ 1:0]  m_axi_bresp,
    input  wire         m_axi_bvalid,
    output wire         m_axi_bready,
    output wire [31:0]  m_axi_araddr,
    output wire [ 7:0]  m_axi_arlen,
    output wire [ 2:0]  m_axi_arsize,
    output wire [ 1:0]  m_axi_arburst,
    output wire         m_axi_arvalid,
    input  wire         m_axi_arready,
    input  wire [31:0]  m_axi_rdata,
    input  wire [ 1:0]  m_axi_rresp,
    input  wire         m_axi_rlast,
    input  wire         m_axi_rvalid,
    output wire         m_axi_rready
);

    wire        cpu2ic_rreq;
    wire [31:0] cpu2ic_addr;
    wire        ic2cpu_valid;
    wire [31:0] ic2cpu_inst;

    wire [ 3:0] cpu2dc_ren;
    wire [31:0] cpu2dc_addr;
    wire        dc2cpu_valid;
    wire [31:0] dc2cpu_rdata;
    wire [ 3:0] cpu2dc_wen;
    wire [31:0] cpu2dc_wdata;
    wire        dc2cpu_wresp;
    wire        ic2cpu_ready;
    wire        dc2cpu_ready;

    wire        ic2axi_rreq;
    wire [31:0] ic2axi_addr;
    wire        axi2ic_rready;
    wire        axi2ic_rvalid;
    wire [31:0] axi2ic_rdata;
    wire [ 3:0] dc2axi_ren;
    wire [31:0] dc2axi_addr;
    wire        axi2dc_rready;
    wire        axi2dc_rvalid;
    wire [31:0] axi2dc_rdata;
    wire [ 3:0] dc2axi_wen;
    wire [31:0] dc2axi_wdata;
    wire        axi2dc_wready;
    wire        axi2dc_wresp;

    // Lab-A board observability.  Lab B replaces this simple PC display with
    // memory-mapped peripherals, but keeping the PC visible here also ensures
    // implementation timing is measured on the actual CPU rather than an
    // optimized-away shell.
    assign debug_pc = cpu2ic_addr;

    cpu_core U_core (
        .cpu_clk        (cpu_clk),
        .cpu_rst        (cpu_rst),
        // Instruction Fetch Interface
        .ifetch_req     (cpu2ic_rreq),
        .ifetch_addr    (cpu2ic_addr),
        .ifetch_ready   (ic2cpu_ready),
        .ifetch_valid   (ic2cpu_valid),
        .ifetch_inst    (ic2cpu_inst),
        // Data Access Interface
        .daccess_ren    (cpu2dc_ren),
        .daccess_addr   (cpu2dc_addr),
        .daccess_ready  (dc2cpu_ready),
        .daccess_rvalid (dc2cpu_valid),
        .daccess_rdata  (dc2cpu_rdata),
        .daccess_wen    (cpu2dc_wen),
        .daccess_wdata  (cpu2dc_wdata),
        .daccess_wresp  (dc2cpu_wresp)
    );

    cache #(.READ_ONLY(1), .LINES(64)) U_icache (
        .clk            (cpu_clk),
        .rst            (cpu_rst),
        .cpu_req        (cpu2ic_rreq),
        .cpu_ren        (4'hf),
        .cpu_addr       (cpu2ic_addr),
        .cpu_wen        (4'h0),
        .cpu_wdata      (32'h0),
        .cpu_ready      (ic2cpu_ready),
        .cpu_rvalid     (ic2cpu_valid),
        .cpu_rdata      (ic2cpu_inst),
        .cpu_wresp      (),
        .bus_rreq       (ic2axi_rreq),
        .bus_ren        (),
        .bus_addr       (ic2axi_addr),
        .bus_rready     (axi2ic_rready),
        .bus_rvalid     (axi2ic_rvalid),
        .bus_rdata      (axi2ic_rdata),
        .bus_wen        (),
        .bus_wdata      (),
        .bus_wready     (1'b0),
        .bus_wresp      (1'b0)
    );

    cache #(.READ_ONLY(0), .LINES(64)) U_dcache (
        .clk            (cpu_clk),
        .rst            (cpu_rst),
        .cpu_req        (|(cpu2dc_ren | cpu2dc_wen)),
        .cpu_ren        (cpu2dc_ren),
        .cpu_addr       (cpu2dc_addr),
        .cpu_wen        (cpu2dc_wen),
        .cpu_wdata      (cpu2dc_wdata),
        .cpu_ready      (dc2cpu_ready),
        .cpu_rvalid     (dc2cpu_valid),
        .cpu_rdata      (dc2cpu_rdata),
        .cpu_wresp      (dc2cpu_wresp),
        .bus_rreq       (),
        .bus_ren        (dc2axi_ren),
        .bus_addr       (dc2axi_addr),
        .bus_rready     (axi2dc_rready),
        .bus_rvalid     (axi2dc_rvalid),
        .bus_rdata      (axi2dc_rdata),
        .bus_wen        (dc2axi_wen),
        .bus_wdata      (dc2axi_wdata),
        .bus_wready     (axi2dc_wready),
        .bus_wresp      (axi2dc_wresp)
    );

    axi_master U_aximaster (
        .clk            (cpu_clk), .rst(cpu_rst),
        .ic_rreq        (ic2axi_rreq), .ic_addr(ic2axi_addr),
        .ic_rready      (axi2ic_rready),
        .ic_rvalid      (axi2ic_rvalid), .ic_rdata(axi2ic_rdata),
        .dc_ren         (dc2axi_ren), .dc_addr(dc2axi_addr),
        .dc_rready      (axi2dc_rready),
        .dc_rvalid      (axi2dc_rvalid), .dc_rdata(axi2dc_rdata),
        .dc_wen         (dc2axi_wen), .dc_wdata(dc2axi_wdata),
        .dc_wready      (axi2dc_wready),
        .dc_wresp       (axi2dc_wresp),
        .m_axi_awaddr   (m_axi_awaddr), .m_axi_awlen(m_axi_awlen),
        .m_axi_awsize   (m_axi_awsize), .m_axi_awburst(m_axi_awburst),
        .m_axi_awvalid  (m_axi_awvalid), .m_axi_awready(m_axi_awready),
        .m_axi_wdata    (m_axi_wdata), .m_axi_wstrb(m_axi_wstrb),
        .m_axi_wlast    (m_axi_wlast), .m_axi_wvalid(m_axi_wvalid),
        .m_axi_wready   (m_axi_wready), .m_axi_bresp(m_axi_bresp),
        .m_axi_bvalid   (m_axi_bvalid), .m_axi_bready(m_axi_bready),
        .m_axi_araddr   (m_axi_araddr), .m_axi_arlen(m_axi_arlen),
        .m_axi_arsize   (m_axi_arsize), .m_axi_arburst(m_axi_arburst),
        .m_axi_arvalid  (m_axi_arvalid), .m_axi_arready(m_axi_arready),
        .m_axi_rdata    (m_axi_rdata), .m_axi_rresp(m_axi_rresp),
        .m_axi_rlast    (m_axi_rlast), .m_axi_rvalid(m_axi_rvalid),
        .m_axi_rready   (m_axi_rready)
    );

endmodule
