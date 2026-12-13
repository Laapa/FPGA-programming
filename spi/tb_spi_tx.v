`timescale 1ns/1ps
module tb_spi_tx;
    reg clk;
    reg rst;
    reg stb;
    reg [31:0] data_i;
    wire cs;
    wire sclk;
    wire do_o;

    spi_tx u_tx (
        .clk(clk),
        .rst(rst),
        .stb(stb),
        .data_i(data_i),
        .sclk(sclk),
        .cs(cs),
        .do_o(do_o)
    );

    initial clk = 0;
    always begin
        #5 clk = ~clk; // 100 MHz clock
    end

    initial begin
        rst = 1;
        stb = 0;
        data_i = 32'h0;
        #40;
        rst = 0;
        #40;
        stb = 1;
        data_i = 32'hA5000001;
        #20;
        stb = 0;
        #800;
        stb = 1;
        data_i = 32'h5A000002;
        #20;
        stb = 0;
        #800;
        $stop;
    end

endmodule
