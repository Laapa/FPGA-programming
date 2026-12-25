`timescale 1ns/1ps

// Проверка dio "петлёй": выходы в кабель замкнуты на входы из кабеля.
// Мастер сам себе отправляет слово и сам его принимает (смотреть на временной диаграмме).
// Отправляется {нули, rdy, data_i}; в data_o младшие 24 бита инвертируются,
// поэтому ждём data_o = {8'h00, ~{15'b0, rdy, data_i}}.
module tb_dio;
    reg clk;
    reg rst;
    reg [7:0] data_i;        // 8 бит для реле
    reg rdy;                 // как будто от блокиратора
    wire c;                  // провод клока:  clk_tx -> clk_rx
    wire cs;                 // провод CSn:    CSn_tx -> CSn_rx
    wire d;                  // провод данных: do_o   -> di
    wire [31:0] data_o;      // слово, принятое мастером
    wire link_ok;            // 0 после сброса, 1 после первого принятого кадра

    dio u_dio (
        .clk    (clk),
        .rst    (rst),
        .data_i (data_i),
        .rdy    (rdy),
        .data_o (data_o),
        .link_ok(link_ok),
        .clk_tx (c),
        .CSn_tx (cs),
        .do_o   (d),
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
        rdy    = 1'b0;
        repeat (3) @(posedge clk);
        rst = 1'b0;

        #2500;                   // пара посылок с A5
        data_i = 8'h3C;          // меняем биты для реле
        rdy    = 1'b1;           // и бит 8
        #2500;                   // пара посылок с 3C и rdy

        $stop;
    end
endmodule
