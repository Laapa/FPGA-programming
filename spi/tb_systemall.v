`timescale 1ns/1ps

// Проверка всей системы: master_top (Cyclone V) <-> slave_top (Cyclone III).
// 1) обычный обмен: команда мастера доходит до реле, входы slave'а доходят до мастера;
// 2) мастер "пропадает" (клок остановлен) -> через 1 мс сторож выключает реле;
// 3) мастер возвращается -> реле снова включаются.
module tb_system;
    reg clk;                 // 50 МГц, кварц мастера
    reg clk10;               // 10 МГц, свой генератор slave'а
    reg rst;
    reg run;                 // 1 = мастер работает, 0 = мастер "пропал"

    reg  [7:0]  cmd;         // команда для реле (data_i мастера)
    wire [31:0] answer;      // ответ slave'а, принятый мастером
    reg  [23:0] inputs;      // 24 входа slave'а
    reg  [1:0]  power;       // 2 бита питания
    wire [7:0]  relay;       // реле на плате slave'а

    // провода кабеля: мастер -> slave
    wire m_clk, m_cs, m_d;
    // провода кабеля: slave -> мастер
    wire s_clk, s_cs, s_d;

    master_top u_master (
        .clk    (clk & run),     // остановленный клок = мастер пропал
        .rst    (rst),
        .data_i (cmd),
        .data_o (answer),
        .clk_tx (m_clk),
        .CSn_tx (m_cs),
        .do     (m_d),
        .clk_rx (s_clk),
        .CSn_rx (s_cs),
        .di     (s_d)
    );

    slave_top u_slave (
        .clk_rx (m_clk),
        .CSn_rx (m_cs),
        .di     (m_d),
        .clk_tx (s_clk),
        .CSn_tx (s_cs),
        .do_o   (s_d),
        .clk10  (clk10),
        .rst    (rst),
        .relay  (relay),
        .inputs (inputs),
        .power  (power)
    );

    initial clk = 1'b0;
    always #10 clk = ~clk;       // 50 МГц
    initial clk10 = 1'b0;
    always #50 clk10 = ~clk10;   // 10 МГц

    initial begin
        rst    = 1'b1;
        run    = 1'b1;
        cmd    = 8'hA5;
        inputs = 24'h123456;
        power  = 2'b10;
        repeat (3) @(posedge clk10);
        rst = 1'b0;

        // 1) обычный обмен
        #3000;                   // ждём: relay = a5, answer = 12345680
        cmd    = 8'h3C;
        inputs = 24'hABCDEF;
        power  = 2'b01;
        #2500;                   // ждём: relay = 3c, answer = abcdef40

        // 2) мастер пропал
        run = 1'b0;
        #1200000;                // 1,2 мс: через 1 мс relay должен стать 00

        // 3) мастер вернулся
        run = 1'b1;
        #3000;                   // relay снова 3c

        $stop;
    end
endmodule