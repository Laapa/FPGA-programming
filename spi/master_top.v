module master_top #(
    parameter WIDTH = 32
)(
    input wire clk_rx,
    output wire clk_tx,
    input wire CSn_rx,
    output wire CSn_tx,
    input wire di,
    output wire do,
    input wire clk,
    input wire rst,
    input wire [7:0] data_i,
    output wire [WIDTH-1:0] data_o
);
    wire stb;
    localparam TOP = 6'd49;
    reg [5:0] counter;
    assign stb = (counter == TOP);
    assign clk_tx = clk;
    wire [WIDTH-1:0] rx_word;
    assign data_o = {rx_word[31:24], ~rx_word[23:0]};

    always @(posedge clk) begin
        if (rst) begin
            counter <= 0;
        end else if (!stb) begin
            counter <= counter + 1;
        end
        if (stb) begin
            counter <= 0;
        end
    end

    spi_tx #(.WIDTH(WIDTH)) u_tx (
    .clk    (clk_tx),
    .rst    (rst),
    .stb    (stb),
    .data_i ({{WIDTH-8{1'b0}}, data_i}),
    .CSn    (CSn_tx),
    .do_o   (do)
);
    spi_rx #(.WIDTH(WIDTH)) u_rx (
    .clk    (clk_rx),
    .CSn    (CSn_rx),
    .rst    (rst),
    .di     (di),
    .data_o (rx_word),
    .data_o_dv ()
);

endmodule