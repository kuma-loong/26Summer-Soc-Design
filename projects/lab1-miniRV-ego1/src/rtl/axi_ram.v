`timescale 1ns / 1ps

// Unified AXI main memory used for synthesis and board execution.
module axi_ram #(parameter WORDS=32768)(
    input wire clk, input wire rst,
    input wire [15:0] switch_i,
    output reg [15:0] led_o,
    output reg [31:0] dig_value,
    input wire uart_rx,
    output wire uart_tx,
    input wire [31:0] s_axi_awaddr, input wire s_axi_awvalid, output reg s_axi_awready,
    input wire [31:0] s_axi_wdata, input wire [3:0] s_axi_wstrb,
    input wire s_axi_wvalid, output reg s_axi_wready,
    output wire [1:0] s_axi_bresp, output reg s_axi_bvalid, input wire s_axi_bready,
    input wire [31:0] s_axi_araddr, input wire s_axi_arvalid, output reg s_axi_arready,
    output reg [31:0] s_axi_rdata, output wire [1:0] s_axi_rresp,
    output wire s_axi_rlast, output reg s_axi_rvalid, input wire s_axi_rready
);
    localparam ADDR_BITS = $clog2(WORDS);
`ifdef SYNTHESIS
    localparam MEMORY_FILE = "../../src/coe/program.mem";
`else
    localparam MEMORY_FILE = "program.mem";
`endif
    reg [31:0] write_addr;
    reg write_pending;
    reg mem_read_pending;
    reg [63:0] timer;
    reg uart_tx_write, uart_ctrl_write, uart_rx_read;
    wire [7:0] uart_rx_data;
    wire [3:0] uart_status;
    wire memory_write = s_axi_wready && s_axi_wvalid && write_pending &&
                        (write_addr[31:2] < WORDS);
    wire memory_read = s_axi_arready && s_axi_arvalid &&
                       (s_axi_araddr[31:2] < WORDS);
    wire [ADDR_BITS-1:0] memory_addr = memory_write ? write_addr[ADDR_BITS+1:2] :
                                                    s_axi_araddr[ADDR_BITS+1:2];
    wire [31:0] memory_rdata;
    assign s_axi_bresp=2'b00; assign s_axi_rresp=2'b00; assign s_axi_rlast=1'b1;

    xpm_memory_spram #(
        .ADDR_WIDTH_A(ADDR_BITS), .AUTO_SLEEP_TIME(0), .BYTE_WRITE_WIDTH_A(8),
        .ECC_MODE("no_ecc"), .MEMORY_INIT_FILE(MEMORY_FILE),
        .MEMORY_INIT_PARAM("0"), .MEMORY_OPTIMIZATION("true"),
        .MEMORY_PRIMITIVE("block"), .MEMORY_SIZE(WORDS*32),
        .MESSAGE_CONTROL(0), .READ_DATA_WIDTH_A(32), .READ_LATENCY_A(1),
        .READ_RESET_VALUE_A("0"), .RST_MODE_A("SYNC"),
        .SIM_ASSERT_CHK(0), .USE_MEM_INIT(1), .WAKEUP_TIME("disable_sleep"),
        .WRITE_DATA_WIDTH_A(32), .WRITE_MODE_A("read_first")
    ) U_memory (
        .clka(clk), .rsta(rst), .ena(memory_write | memory_read),
        .addra(memory_addr), .dina(s_axi_wdata),
        .wea(memory_write ? s_axi_wstrb : 4'h0), .douta(memory_rdata),
        .regcea(1'b1), .sleep(1'b0), .injectdbiterra(1'b0),
        .injectsbiterra(1'b0), .dbiterra(), .sbiterra()
    );

    uart_mmio U_uart (
        .clk(clk), .rst(rst), .rx(uart_rx), .tx(uart_tx),
        .tx_write(uart_tx_write), .tx_data(s_axi_wdata[7:0]),
        .ctrl_write(uart_ctrl_write), .ctrl_data(s_axi_wdata[1:0]),
        .rx_read(uart_rx_read), .rx_data(uart_rx_data), .status(uart_status)
    );

    always @(posedge clk) begin
        uart_tx_write <= 1'b0;
        uart_ctrl_write <= 1'b0;
        uart_rx_read <= 1'b0;
        if (rst) begin
            s_axi_awready<=1; s_axi_wready<=0; s_axi_bvalid<=0;
            s_axi_arready<=1; s_axi_rvalid<=0; write_pending<=0; mem_read_pending<=0;
            led_o<=16'h0; dig_value<=32'h0; timer<=64'h0;
        end else begin
            timer <= timer + 64'd1;
            if (s_axi_awready && s_axi_awvalid) begin
                write_addr<=s_axi_awaddr; s_axi_awready<=0; s_axi_wready<=1; write_pending<=1;
            end
            if (s_axi_wready && s_axi_wvalid && write_pending) begin
                if (write_addr == 32'hffff1000) begin
                    if (s_axi_wstrb[0]) led_o[7:0] <= s_axi_wdata[7:0];
                    if (s_axi_wstrb[1]) led_o[15:8] <= s_axi_wdata[15:8];
                end else if (write_addr == 32'hffff2000) begin
                    if (s_axi_wstrb[0]) dig_value[7:0] <= s_axi_wdata[7:0];
                    if (s_axi_wstrb[1]) dig_value[15:8] <= s_axi_wdata[15:8];
                    if (s_axi_wstrb[2]) dig_value[23:16] <= s_axi_wdata[23:16];
                    if (s_axi_wstrb[3]) dig_value[31:24] <= s_axi_wdata[31:24];
                end else if (write_addr == 32'hffff3004) begin
                    uart_tx_write <= 1'b1;
                end else if (write_addr == 32'hffff300c) begin
                    uart_ctrl_write <= 1'b1;
                end
                s_axi_wready<=0; s_axi_bvalid<=1; write_pending<=0;
            end
            if(s_axi_bvalid && s_axi_bready) begin s_axi_bvalid<=0; s_axi_awready<=1; end
            if(s_axi_arready && s_axi_arvalid) begin
                s_axi_arready<=0;
                mem_read_pending <= memory_read;
                case (s_axi_araddr)
                    32'hffff0000: s_axi_rdata <= {16'h0, switch_i};
                    32'hffff1000: s_axi_rdata <= {16'h0, led_o};
                    32'hffff2000: s_axi_rdata <= dig_value;
                    32'hffff3000: begin
                        s_axi_rdata <= {24'h0, uart_rx_data};
                        uart_rx_read <= 1'b1;
                    end
                    32'hffff3008: s_axi_rdata <= {28'h0, uart_status};
                    32'hffff4000: s_axi_rdata <= timer[31:0];
                    32'hffff4008: s_axi_rdata <= timer[63:32];
                    default: if (!memory_read) begin s_axi_rdata <= 32'h0; s_axi_rvalid<=1; end
                endcase
                if (s_axi_araddr[31:16] == 16'hffff)
                    s_axi_rvalid<=1;
            end
            if (mem_read_pending) begin
                mem_read_pending <= 1'b0;
                s_axi_rdata <= memory_rdata;
                s_axi_rvalid <= 1'b1;
            end
            if(s_axi_rvalid && s_axi_rready) begin s_axi_rvalid<=0; s_axi_arready<=1; end
        end
    end
endmodule
