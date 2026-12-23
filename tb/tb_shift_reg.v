`timescale 1ns/1ps
module tb_shift_reg;
    reg clk;
    reg load;
    reg [31:0] data_in;
    reg di;
    wire do_o;
    wire [31:0] q;
    reg rst;
        shift_reg dut
        (
            .clk(clk),
            .load(load),
            .data_in(data_in),
            .di(di),
            .en(1'b1),
            .do_o(do_o),
            .q(q),
            .rst(rst)
        );
    initial clk = 0;
    always begin
        #10 clk = ~clk;
    end
    initial begin
        rst = 1;
        #40;
        rst = 0;
        load = 0;
        di = 0;
        data_in = 0;
        #40;
        data_in = 32'h12789B3F;
        load = 1;
        #20;
        load = 0;
        di = 1;
        #640;
        $stop;
    end
endmodule
