`timescale 1ns/1ps

// Проверка master_top "петлёй": выходы в кабель замкнуты на входы из кабеля.
// Мастер сам себе отправляет слово и сам его принимает.
// Ожидаем: CSn падает раз в 1 мкс, в data_o приходит {data_i, 24 нуля}.
module tb_master_top;
    reg clk;
    reg rst;
    reg [7:0] data_i;        // 8 бит для реле
    wire c;                  // провод клока:  clk_tx -> clk_rx
    wire cs;                 // провод CSn:    CSn_tx -> CSn_rx
    wire d;                  // провод данных: do     -> di
    wire [31:0] data_o;      // слово, принятое мастером
    wire link_ok;            // 0 после сброса, 1 после первого принятого кадра

    master_top u_master (
        .clk    (clk),
        .rst    (rst),
        .data_i (data_i),
        .data_o (data_o),
        .link_ok(link_ok),
        .gen_on (1'b0),          // блокиратор здесь не проверяем: генератор выключен
        .data_mask(26'd0),
        .intl_rst (1'b0),
        .data_flt(),
        .rdy    (),
        .clk_tx (c),
        .CSn_tx (cs),
        .do     (d),
        .clk_rx (c),
        .CSn_rx (cs),
        .di     (d)
    );

    // clk 50 МГц: период 20 нс
    initial clk = 1'b0;
    always #10 clk = ~clk;

    initial begin
        rst    = 1'b1;
        data_i = 8'hA5;
        repeat (3) @(posedge clk);
        rst = 1'b0;

        #2500;                   // пара посылок с A5
        data_i = 8'h3C;          // меняем биты для реле
        #2500;                   // пара посылок с 3C

        $stop;
    end
endmodule