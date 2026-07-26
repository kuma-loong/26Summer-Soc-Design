`timescale 1ns / 1ps

module soc_mmio_tb;
    reg clk=0, rst=1;
    always #5 clk=!clk;
    reg [31:0] awaddr, wdata, araddr;
    reg [3:0] wstrb;
    reg awvalid, wvalid, bready, arvalid, rready;
    wire awready, wready, bvalid, arready, rvalid, rlast;
    wire [1:0] bresp, rresp;
    wire [31:0] rdata;
    reg [15:0] switches=16'h3456;
    wire [15:0] leds;
    wire [31:0] digits;
    wire uart;
    integer errors=0;
    integer i;

    axi_ram #(.WORDS(32768)) DUT (
        .clk(clk), .rst(rst), .switch_i(switches), .led_o(leds),
        .dig_value(digits), .uart_rx(uart), .uart_tx(uart),
        .s_axi_awaddr(awaddr), .s_axi_awvalid(awvalid), .s_axi_awready(awready),
        .s_axi_wdata(wdata), .s_axi_wstrb(wstrb), .s_axi_wvalid(wvalid),
        .s_axi_wready(wready), .s_axi_bresp(bresp), .s_axi_bvalid(bvalid),
        .s_axi_bready(bready), .s_axi_araddr(araddr), .s_axi_arvalid(arvalid),
        .s_axi_arready(arready), .s_axi_rdata(rdata), .s_axi_rresp(rresp),
        .s_axi_rlast(rlast), .s_axi_rvalid(rvalid), .s_axi_rready(rready)
    );

    task axi_write(input [31:0] addr, input [31:0] data);
        begin
            @(posedge clk); awaddr<=addr; awvalid<=1;
            while (!awready) @(posedge clk);
            @(posedge clk); awvalid<=0; wdata<=data; wstrb<=4'hf; wvalid<=1;
            while (!wready) @(posedge clk);
            @(posedge clk); wvalid<=0; bready<=1;
            while (!bvalid) @(posedge clk);
            @(posedge clk); bready<=0;
        end
    endtask

    task axi_write_strobe(input [31:0] addr, input [31:0] data, input [3:0] strobe);
        begin
            @(posedge clk); awaddr<=addr; awvalid<=1;
            while (!awready) @(posedge clk);
            @(posedge clk); awvalid<=0; wdata<=data; wstrb<=strobe; wvalid<=1;
            while (!wready) @(posedge clk);
            @(posedge clk); wvalid<=0; bready<=1;
            while (!bvalid) @(posedge clk);
            @(posedge clk); bready<=0;
        end
    endtask

    task axi_read(input [31:0] addr, input [31:0] expected, input [31:0] mask);
        begin
            @(posedge clk); araddr<=addr; arvalid<=1;
            while (!arready) @(posedge clk);
            @(posedge clk); arvalid<=0; rready<=1;
            while (!rvalid) @(posedge clk);
            if ((rdata & mask) !== (expected & mask)) begin
                $display("MMIO mismatch addr=%h got=%h expected=%h", addr, rdata, expected);
                errors=errors+1;
            end
            @(posedge clk); rready<=0;
        end
    endtask

    initial begin
        awaddr=0; wdata=0; araddr=0; wstrb=0;
        awvalid=0; wvalid=0; bready=0; arvalid=0; rready=0;
        repeat(4) @(posedge clk); rst<=0;
        axi_read(32'hffff0000, 32'h3456, 32'hffff);
        axi_write(32'hffff1000, 32'ha55a); axi_read(32'hffff1000, 32'ha55a, 32'hffff);
        axi_write(32'hffff2000, 32'h1234abcd); axi_read(32'hffff2000, 32'h1234abcd, 32'hffffffff);
        axi_read(32'hffff3008, 32'h4, 32'hc);
        // Loop back a burst into the RX FIFO without reading it immediately.
        // Each byte waits for the transmitter to finish, while the receiver
        // must preserve all bytes in order.
        for (i=0; i<12; i=i+1) begin
            axi_write(32'hffff3004, 32'h00000040+i);
            repeat(5000) @(posedge clk);
        end
        axi_read(32'hffff3008, 32'h5, 32'h7);
        for (i=0; i<12; i=i+1)
            axi_read(32'hffff3000, 32'h00000040+i, 32'hff);
        axi_read(32'hffff3008, 32'h4, 32'h7);

        // Control bit 1 must discard every queued receive byte.
        for (i=0; i<3; i=i+1) begin
            axi_write(32'hffff3004, 32'h00000070+i);
            repeat(5000) @(posedge clk);
        end
        axi_read(32'hffff3008, 32'h5, 32'h5);
        axi_write(32'hffff300c, 32'h00000002);
        axi_read(32'hffff3008, 32'h4, 32'h7);

        // Main-memory byte lanes must preserve the untouched bytes.
        axi_write(32'h00001000, 32'h11223344);
        axi_read(32'h00001000, 32'h11223344, 32'hffffffff);
        axi_write_strobe(32'h00001001, 32'h0000aa00, 4'b0010);
        axi_read(32'h00001000, 32'h1122aa44, 32'hffffffff);
        axi_write_strobe(32'h00001002, 32'hbbbb0000, 4'b1100);
        axi_read(32'h00001000, 32'hbbbbaa44, 32'hffffffff);
        axi_write_strobe(32'h00001000, 32'h000000cc, 4'b0001);
        axi_write_strobe(32'h00001003, 32'hdd000000, 4'b1000);
        axi_read(32'h00001000, 32'hddbbaacc, 32'hffffffff);

        axi_read(32'hffff4000, 32'h0, 32'h0);
        if (DUT.timer == 0) begin
            $display("Timer did not advance");
            errors=errors+1;
        end
        if (errors==0) $display("MMIO_TEST_RESULT=PASS");
        else $display("MMIO_TEST_RESULT=FAIL errors=%0d", errors);
        $finish;
    end
endmodule
