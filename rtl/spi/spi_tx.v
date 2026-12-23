module spi_tx #(
    parameter WIDTH = 32
)
(
    input wire clk,
    input wire rst,
    input wire stb,
    input wire [WIDTH-1:0] data_i,
    output reg CSn,
    output wire do_o
);

wire load;
wire en;
wire clear;
wire done;

assign en = (CSn == 1'b0);
assign clear = (CSn == 1'b1);
assign load = (CSn == 1'b1) && (stb == 1'b1);

always @(negedge clk) begin
    if (rst) begin
        CSn <= 1'b1;
    end else if (stb) begin
        CSn <= 1'b0;
    end
        else if (done) begin
            CSn <= 1'b1;
    end
end

shift_reg #(
        .WIDTH(WIDTH)
    ) u_sr(
        .clk(~clk),
        .rst(rst),
        .load(load),
        .data_in(data_i),
        .di(1'b0),
        .en(en),
        .do_o(do_o),
        .q()
    );

    counter #(
        .WIDTH(WIDTH)
    ) u_cnt(
        .clk(~clk),
        .rst(rst),
        .en(en),
        .clear(clear),
        .done(done),
        .cnt()
    );


endmodule