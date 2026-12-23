`timescale 1ns / 1ps

module tb_axi4_bridge;
    reg aclk, aresetn;
    reg [31:0] awaddr, wdata, araddr;
    reg [3:0]  wstrb;
    reg awvalid, wvalid, bready, arvalid, rready;
    wire awready, wready, bvalid, arready, rvalid;
    wire [1:0] bresp, rresp;
    wire [31:0] rdata;
    wire uart_tx, spi_sclk, spi_mosi, spi_cs_n;

    axi4_lite_periph_bridge #(.CLK_DIV(4)) uut (
        .aclk(aclk), .aresetn(aresetn),
        .s_axi_awaddr(awaddr), .s_axi_awvalid(awvalid), .s_axi_awready(awready),
        .s_axi_wdata(wdata), .s_axi_wstrb(wstrb), .s_axi_wvalid(wvalid), .s_axi_wready(wready),
        .s_axi_bresp(bresp), .s_axi_bvalid(bvalid), .s_axi_bready(bready),
        .s_axi_araddr(araddr), .s_axi_arvalid(arvalid), .s_axi_arready(arready),
        .s_axi_rdata(rdata), .s_axi_rresp(rresp), .s_axi_rvalid(rvalid), .s_axi_rready(rready),
        .uart_tx(uart_tx), .spi_sclk(spi_sclk), .spi_mosi(spi_mosi), .spi_cs_n(spi_cs_n)
    );

    always #5 aclk = ~aclk;

    task axi_write(input [31:0] addr, input [31:0] data);
        begin
            @(posedge aclk);
            awaddr <= addr; awvalid <= 1'b1;
            wdata  <= data; wvalid  <= 1'b1; wstrb <= 4'hF; bready <= 1'b1;
            wait (awready && wready);
            @(posedge aclk);
            awvalid <= 1'b0; wvalid <= 1'b0;
            wait (bvalid);
            @(posedge aclk);
            bready <= 1'b0;
        end
    endtask

    initial begin
        $dumpfile("axi4_bridge.vcd");
        $dumpvars(0, tb_axi4_bridge);
        aclk = 0; aresetn = 0; awvalid = 0; wvalid = 0; bready = 0; arvalid = 0; rready = 0;
        #20 aresetn = 1;

        axi_write(32'h08, 32'h00000055);
        axi_write(32'h0C, 32'h000000A5);
        axi_write(32'h00, 32'h00000003);

        #500;
        $display("AXI4-LITE BRIDGE VERIFICATION COMPLETE: UART TX=%b | SPI CS_N=%b", uart_tx, spi_cs_n);
        $finish;
    end
endmodule
