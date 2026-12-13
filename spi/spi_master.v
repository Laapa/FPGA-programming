module spi_master #(
    parameter WIDTH = 32,
    localparam DEPTH = $clog2(WIDTH)
)
(
    input wire clk,
    input wire rst,
    input wire stb,
    input wire [7:0] data_i,
    output reg [WIDTH-1:0] data_o,
    output reg data_o_dv,
    output wire cs,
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
wire [WIDTH-1:0] sr_q;
wire [WIDTH-1:0] load_data;

    shift_reg #(
        .WIDTH(WIDTH)
    ) u_sr(
        .clk(clk),
        .rst(rst),
        .load(load),
        .en(en),
        .data_in(load_data),
        .di(di),
        .do_o(do_o),
        .q(sr_q)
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

assign en = (state == SHIFT);
assign clear = (state != SHIFT);
assign load = (state == IDLE) && (stb);
assign cs = (state != SHIFT);
assign load_data = {data_i [7:0], {WIDTH-8{1'b0}}};

always @(posedge clk) begin
    if (rst) begin
    state <= IDLE;
    end else case(state)

        IDLE: if (stb == 1) begin
            state <= SHIFT;
            end

        SHIFT: if (done == 1) begin
            state <= DONE;
            end

        DONE: state <= IDLE;

        default: state <= IDLE;

    endcase
end

always @(posedge clk) begin
    if (rst) begin
        data_o <= {WIDTH{1'b0}};
        data_o_dv <= 1'b0;
    end else
        case (state)
        DONE: begin
        data_o <= sr_q;
        data_o_dv <= 1;
        end
        default: begin
            data_o_dv <= 0;
        end
        endcase
    end
endmodule



