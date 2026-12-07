module spi_master (
    input wire clk,
    input wire rst,
    input wire stb,
    input wire [7:0] data_i,
    output reg [31:0] data_o,
    output reg data_o_dv,
    output reg cs,
    output wire sclk,
    output wire do_o,
    input wire di
);
localparam IDLE = 2'b00;
localparam SHIFT = 2'b01;
localparam DONE = 2'b11;

reg [1:0] state;
wire load;
wire en;
wire clear;
wire done;
wire [31:0] sr_q;
wire [31:0] load_data;

    shift_reg u_sr(
        .clk(clk),
        .rst(rst),
        .load(load),
        .data_in(load_data),
        .di(di),
        .do_o(do_o),
        .q(sr_q)
    );

    counter u_cnt(
        .clk(clk),
        .rst(rst),
        .en(en),
        .clear(clear),
        .done(done),
        .cnt()
    );


endmodule
