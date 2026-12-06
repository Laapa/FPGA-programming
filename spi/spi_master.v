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


endmodule
