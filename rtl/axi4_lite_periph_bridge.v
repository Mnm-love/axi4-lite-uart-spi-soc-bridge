`timescale 1ns / 1ps

module axi4_lite_periph_bridge #(
    parameter CLK_DIV = 4
)(
    input  wire        aclk,
    input  wire        aresetn,
    input  wire [31:0] s_axi_awaddr,
    input  wire        s_axi_awvalid,
    output reg         s_axi_awready,
    input  wire [31:0] s_axi_wdata,
    input  wire [3:0]  s_axi_wstrb,
    input  wire        s_axi_wvalid,
    output reg         s_axi_wready,
    output reg  [1:0]  s_axi_bresp,
    output reg         s_axi_bvalid,
    input  wire        s_axi_bready,
    input  wire [31:0] s_axi_araddr,
    input  wire        s_axi_arvalid,
    output reg         s_axi_arready,
    output reg  [31:0] s_axi_rdata,
    output reg  [1:0]  s_axi_rresp,
    output reg         s_axi_rvalid,
    input  wire        s_axi_rready,
    output reg         uart_tx,
    output reg         spi_sclk,
    output reg         spi_mosi,
    output reg         spi_cs_n
);

    reg [7:0] uart_tx_reg, spi_tx_reg;
    reg       uart_start, spi_start;
    reg       uart_busy, spi_busy;

    reg aw_en;
    always @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            s_axi_awready <= 1'b0; s_axi_wready <= 1'b0; s_axi_bvalid <= 1'b0;
            s_axi_bresp <= 2'b00; aw_en <= 1'b1;
            uart_tx_reg <= 8'h00; spi_tx_reg <= 8'h00;
            uart_start <= 1'b0; spi_start <= 1'b0;
        end else begin
            uart_start <= 1'b0; spi_start <= 1'b0;
            if (~s_axi_awready && s_axi_awvalid && s_axi_wvalid && aw_en) begin
                s_axi_awready <= 1'b1; s_axi_wready <= 1'b1; aw_en <= 1'b0;
                case (s_axi_awaddr[3:0])
                    4'h0: begin uart_start <= s_axi_wdata[0]; spi_start <= s_axi_wdata[1]; end
                    4'h8: uart_tx_reg <= s_axi_wdata[7:0];
                    4'hC: spi_tx_reg  <= s_axi_wdata[7:0];
                    default: ;
                endcase
            end else begin
                s_axi_awready <= 1'b0; s_axi_wready <= 1'b0;
            end

            if (s_axi_awready && s_axi_awvalid && ~s_axi_bvalid && s_axi_wready && s_axi_wvalid) begin
                s_axi_bvalid <= 1'b1; s_axi_bresp <= 2'b00;
            end else if (s_axi_bvalid && s_axi_bready) begin
                s_axi_bvalid <= 1'b0; aw_en <= 1'b1;
            end
        end
    end

    always @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            s_axi_arready <= 1'b0; s_axi_rvalid <= 1'b0; s_axi_rresp <= 2'b00; s_axi_rdata <= 32'd0;
        end else begin
            if (~s_axi_arready && s_axi_arvalid) begin
                s_axi_arready <= 1'b1; s_axi_rvalid <= 1'b1; s_axi_rresp <= 2'b00;
                case (s_axi_araddr[3:0])
                    4'h4: s_axi_rdata <= {30'd0, spi_busy, uart_busy};
                    4'h8: s_axi_rdata <= {24'd0, uart_tx_reg};
                    4'hC: s_axi_rdata <= {24'd0, spi_tx_reg};
                    default: s_axi_rdata <= 32'd0;
                endcase
            end else begin
                s_axi_arready <= 1'b0;
                if (s_axi_rvalid && s_axi_rready) s_axi_rvalid <= 1'b0;
            end
        end
    end

    reg [9:0] uart_shift;
    reg [3:0] uart_bit_cnt;
    reg [7:0] uart_clk_cnt;
    always @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            uart_tx <= 1'b1; uart_busy <= 1'b0; uart_bit_cnt <= 4'd0; uart_clk_cnt <= 8'd0; uart_shift <= 10'h3FF;
        end else if (uart_start && !uart_busy) begin
            uart_busy <= 1'b1; uart_shift <= {1'b1, uart_tx_reg, 1'b0}; uart_bit_cnt <= 4'd0; uart_clk_cnt <= 8'd0;
        end else if (uart_busy) begin
            if (uart_clk_cnt == CLK_DIV - 1) begin
                uart_clk_cnt <= 8'd0; uart_tx <= uart_shift[0]; uart_shift <= {1'b1, uart_shift[9:1]};
                if (uart_bit_cnt == 4'd9) uart_busy <= 1'b0;
                else uart_bit_cnt <= uart_bit_cnt + 1'b1;
            end else uart_clk_cnt <= uart_clk_cnt + 1'b1;
        end
    end

    reg [7:0] spi_shift;
    reg [3:0] spi_edge_cnt;
    reg [7:0] spi_clk_cnt;
    always @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            spi_sclk <= 1'b0; spi_mosi <= 1'b0; spi_cs_n <= 1'b1; spi_busy <= 1'b0; spi_edge_cnt <= 4'd0; spi_clk_cnt <= 8'd0;
        end else if (spi_start && !spi_busy) begin
            spi_busy <= 1'b1; spi_cs_n <= 1'b0; spi_shift <= spi_tx_reg; spi_mosi <= spi_tx_reg[7]; spi_sclk <= 1'b0; spi_edge_cnt <= 4'd0; spi_clk_cnt <= 8'd0;
        end else if (spi_busy) begin
            if (spi_clk_cnt == (CLK_DIV/2) - 1) begin
                spi_clk_cnt <= 8'd0; spi_sclk <= ~spi_sclk;
                if (spi_sclk == 1'b1) begin
                    if (spi_edge_cnt == 4'd7) begin
                        spi_busy <= 1'b0; spi_cs_n <= 1'b1; spi_sclk <= 1'b0;
                    end else begin
                        spi_edge_cnt <= spi_edge_cnt + 1'b1; spi_shift <= {spi_shift[6:0], 1'b0}; spi_mosi <= spi_shift[6];
                    end
                end
            end else spi_clk_cnt <= spi_clk_cnt + 1'b1;
        end
    end
endmodule
