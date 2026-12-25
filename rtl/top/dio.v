// dio: связь со slave (Cyclone V). Бывший master_top без блокиратора внутри.
// Блокиратор intl_avs стоит рядом в том же чипе и соединён проводами:
//   dio.data_o[25:0] -> intl_avs.data_i,  dio.link_ok -> intl_avs.link_ok,
//   intl_avs.rdy     -> dio.rdy (уходит в slave битом 8 кадра).
module dio #(
    parameter WIDTH = 32
)(
    input wire clk,
    input wire rst,
    // линии к slave
    input wire clk_rx,
    output wire clk_tx,
    input wire CSn_rx,
    output wire CSn_tx,
    input wire di,
    output wire do_o,
    // данные
    input wire [7:0] data_i,           // реле slave'а
    input wire rdy,                    // от блокиратора: все подсистемы в норме
    output wire [WIDTH-1:0] data_o,    // {power[1:0] без инверсии, входы [23:0] инвертированы}
    output wire link_ok                // 1 = связь со slave есть
);
    wire stb;
    wire frame_end;
    wire frame_ok;
    wire kick;
    wire timeout;
    reg CSn_meta;
    reg CSn_sync;
    reg CSn_prev;
    localparam TOP = 6'd49;
    reg [5:0] counter;
    assign stb = (counter == TOP);
    assign clk_tx = clk;
    wire [WIDTH-1:0] rx_word;
    reg [WIDTH-1:0] rx_safe;
    assign data_o = {rx_safe[31:24], ~rx_safe[23:0]};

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

    // "фотография" принятого слова в домен clk: по kick rx_word уже стоит спокойно
    always @(posedge clk) begin
        if (rst) begin
            rx_safe <= 0;
        end else if (kick) begin
            rx_safe <= rx_word;
        end
    end

    spi_tx #(.WIDTH(WIDTH)) u_tx (
    .clk    (clk_tx),
    .rst    (rst),
    .stb    (stb),
    .data_i ({{WIDTH-9{1'b0}}, rdy, data_i}),   // [8] = rdy (все подсистемы в норме), [7:0] = реле
    .CSn    (CSn_tx),
    .do_o   (do_o)
);
    spi_rx #(.WIDTH(WIDTH)) u_rx (
    .clk    (clk_rx),
    .CSn    (CSn_rx),
    .rst    (rst),
    .di     (di),
    .data_o (rx_word),
    .data_o_dv (),
    .frame_ok (frame_ok)
);

    // CSn_rx приходит от slave (чужой домен clk_rx) -> синхронизатор на своём clk
    always @(posedge clk) begin
        if (rst) begin
            CSn_meta <= 1'b1;
            CSn_sync <= 1'b1;
            CSn_prev <= 1'b1;   // 1, иначе после сброса ложный kick
        end else begin
            CSn_meta <= CSn_rx;
            CSn_sync <= CSn_meta;
            CSn_prev <= CSn_sync;
        end
    end

    assign frame_end = (CSn_prev == 1'b0) && (CSn_sync == 1'b1);   // подъём CSn = конец кадра от slave
    // kick только от целого кадра: обрезанный не обновляет данные и не кормит сторожа.
    // frame_ok (домен clk_rx) меняется сразу после подъёма CSn и к frame_end уже стоит спокойно,
    // как и rx_word.
    assign kick = frame_end && frame_ok;

    watchdog u_wd(
        .clk(clk),
        .rst(rst),
        .kick(kick),
        .timeout(timeout)
    );

    assign link_ok = ~timeout;

endmodule
