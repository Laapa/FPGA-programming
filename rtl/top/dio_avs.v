// dio_avs: блок связи со slave (dio) + Avalon-MM slave для Platform Designer.
// Сам dio.v не меняется, обёртка только даёт процессору читать его выходы.
// Карта (только чтение, read latency = 1):
//   0 data_o (r)  = {6'b0, power[1:0], входы[23:0]}  (как отдаёт dio: входы уже инвертированы)
//   1 status (r)  = {31'b0, link_ok}
//   остальные адреса читаются как 0
// Провода в обход шины: data_o и link_ok -> intl_avs, rdy <- intl_avs.
module dio_avs #(
    parameter WIDTH = 32
)(
    input wire clk,
    input wire rst,
    // Avalon-MM slave
    input wire [3:0] address,
    input wire read,
    output reg [31:0] readdata,
    // линии к slave
    input wire clk_rx,
    output wire clk_tx,
    input wire CSn_rx,
    output wire CSn_tx,
    input wire di,
    output wire do_o,
    // провода
    input wire [7:0] data_i,           // реле slave'а
    input wire rdy,                    // от блокиратора -> бит 8 кадра
    output wire [WIDTH-1:0] data_o,    // -> intl_avs.data_i (младшие 26 бит)
    output wire link_ok                // -> intl_avs.link_ok
);

dio #(.WIDTH(WIDTH)) u_dio (
    .clk     (clk),
    .rst     (rst),
    .clk_rx  (clk_rx),
    .clk_tx  (clk_tx),
    .CSn_rx  (CSn_rx),
    .CSn_tx  (CSn_tx),
    .di      (di),
    .do_o    (do_o),
    .data_i  (data_i),
    .rdy     (rdy),
    .data_o  (data_o),
    .link_ok (link_ok)
);

always @(posedge clk) begin
    if (rst) begin
        readdata <= 0;
    end else if (read) begin
        case (address)
            4'h0: readdata <= data_o;
            4'h1: readdata <= {31'b0, link_ok};
            default: readdata <= 0;
        endcase
    end
end

endmodule
