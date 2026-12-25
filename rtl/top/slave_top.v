module slave_top #(
    parameter WIDTH = 32
)
(
    input wire clk_rx,
    output wire clk_tx,
    input wire CSn_rx,
    output wire CSn_tx,
    input wire clk10,
    input wire rst,
    input wire di,
    output wire do_o,
    output wire [7:0] relay,
    output wire rdy,                // 1 = все подсистемы в норме (от блокиратора мастера, бит 8 кадра)
    input wire [23:0] inputs,
    input wire [1:0] power
);

wire stb;
wire data_o_dv;
wire [WIDTH-1:0] data_o;
wire [WIDTH-1:0] data_i;
wire timeout;
wire frame_end;
wire frame_ok;
wire kick;
reg CSn_meta;
reg CSn_sync;
reg CSn_prev;

assign data_i = {6'b0, power, inputs};
assign frame_end = (CSn_prev == 1'b0) && (CSn_sync == 1'b1);
assign kick = frame_end && frame_ok;   // сторож кормится только целыми кадрами
assign clk_tx = clk_rx;

    spi_tx #(.WIDTH(WIDTH)) u_tx (
    .clk    (clk_tx),
    .rst    (rst),
    .stb    (stb),
    .data_i (data_i),
    .CSn    (CSn_tx),
    .do_o   (do_o)
);
    spi_rx #(.WIDTH(WIDTH)) u_rx (
    .clk    (clk_rx),
    .CSn    (CSn_rx),
    .rst    (rst),
    .di     (di),
    .data_o (data_o),
    .data_o_dv (stb),               // ответ только на целый кадр
    .frame_ok (frame_ok)
);

always @(posedge clk10) begin
    if (rst) begin
        CSn_meta <= 1'b1;
        CSn_sync <= 1'b1;
        CSn_prev <= 1'b1;
    end else begin
        CSn_meta <= CSn_rx;
        CSn_sync <= CSn_meta;
        CSn_prev <= CSn_sync;
    end
end

    watchdog u_wd(
        .clk(clk10),
        .rst(rst),
        .kick(kick),
        .timeout(timeout)
    );

assign relay = ~(timeout ? 8'd0 : data_o[7:0]);
assign rdy   = timeout ? 1'b0 : data_o[8];   // нет кадров от мастера -> не "всё в норме"

endmodule