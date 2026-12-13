module spi_tx #(
    parameter WIDTH = 32
)
(
    input wire clk,
    input wire rst,
    input wire stb,
    input wire [WIDTH-1:0] data_i,
    output wire cs,
    output reg sclk,
    output wire do_o
);

localparam IDLE = 2'b00;
localparam SHIFT = 2'b01;
localparam DONE = 2'b11;

reg [1:0] state;

wire load;
wire en;
wire clear;
wire done;

always @(posedge clk) begin
    if (rst) begin
    state <= IDLE;
    end else case(state)

        IDLE: if (stb == 1) begin
            state <= SHIFT;
            end

        SHIFT: if ((done == 1) && (sclk == 1'b1)) begin
            state <= DONE;
            end

        DONE: state <= IDLE;

        default: state <= IDLE;

    endcase
end

always @(posedge clk) begin
    if (rst) begin
        sclk <= 1'b0;
    end else if (state == IDLE) begin
        sclk <= 1'b0;
    end else if (state == SHIFT) begin
        sclk <= ~sclk;
    end else begin
        sclk <= 1'b0;
    end
end

    shift_reg #(
        .WIDTH(WIDTH)
    ) u_sr(
        .clk(clk),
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
        .clk(clk),
        .rst(rst),
        .en(en),
        .clear(clear),
        .done(done),
        .cnt()
    );

assign en = (state == SHIFT) && (sclk == 1'b1);
assign clear = (state != SHIFT);
assign load = (state == IDLE) && (stb);
assign cs = (state != SHIFT);


endmodule


