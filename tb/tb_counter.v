`timescale 1ns/1ps
module tb_counter;
wire [4:0] cnt;
wire done;
reg clk;
reg rst;
reg en;
reg clear;
counter dut (
    .cnt(cnt),
    .done(done),
    .clk(clk),
    .rst(rst),
    .en(en),
    .clear(clear)
);
initial clk = 0;
    always begin
        #10 clk = ~clk;
    end
initial begin
    clear = 0;
    en = 0;
    rst = 1;
    #40;
    rst = 0;
    #40;
    en = 1;
    #700;
    clear = 1;
    #20;
    clear = 0;
    #100;
    $stop;
end
endmodule
