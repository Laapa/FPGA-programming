`timescale 1ns/1ps
module tb_spi_master;
    reg clk;
    reg rst;
    reg stb;
    reg [7:0] data_i;
    wire [31:0] data_o;
    wire data_o_dv;
    wire cs;
    wire sclk;
    wire do_o;
    wire s_do;
    wire [31:0] s_q;

    spi_master u_master (
        .clk(clk),
        .rst(rst),
        .stb(stb),
        .data_i(data_i),
        .data_o(data_o),
        .data_o_dv(data_o_dv),
        .sclk(sclk),
        .do_o(do_o),
        .di(s_do),
        .cs(cs)
    );

    shift_reg u_slave (
        .clk(clk),
        .rst(rst),
        .load(cs),
        .en(1'b1),
        .data_in(32'hCAFE1234),
        .di(do_o),
        .do_o(s_do),
        .q(s_q)
    );  

    initial clk = 0;
    always begin
        #10 clk = ~clk; // 50 MHz clock
    end

    initial begin
        rst = 1;
        stb = 0;
        data_i = 8'h00;
        #40;
        rst = 0;
        #40;
        stb = 1;
        data_i = 8'hA5;
        #20;
        stb = 0;
        #800;
        stb = 1;
        data_i = 8'h5A;
        #20;
        stb = 0;
        #800;
        $stop;
    end
    endmodule
