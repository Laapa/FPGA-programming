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
    input wire [23:0] inputs,
    input wire [1:0] power
);

wire stb;
wire data_o_dv;
wire [WIDTH-1:0] data_o;
wire [WIDTH-1:0] data_i;
wire timeout;

assign data_i = {inputs, power, 6'b0};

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
    .data_o_dv (stb)
);

reg CSn_meta;
reg CSn_sync;

always @(posedge clk10) begin
    if (rst) begin
        CSn_meta <= 1'b1;
        CSn_sync <= 1'b1;
    end else begin
        CSn_meta <= CSn_rx;
        CSn_sync <= CSn_meta;
    end
end

    watchdog u_wd(
        .clk(clk10),
        .rst(rst),
        .cs(CSn_sync),
        .timeout(timeout)
    );

assign relay = timeout ? 8'd0 : data_o[WIDTH-1:WIDTH-8];

endmodule