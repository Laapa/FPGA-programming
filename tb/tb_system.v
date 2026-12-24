`timescale 1ns/1ps

// Проверка всей системы: master_top (Cyclone V) <-> slave_top (Cyclone III).
// 0) сразу после сброса связи нет -> rdy блокиратора = 0, хотя data_o "всё в норме";
// 1) обычный обмен: команда мастера доходит до реле, входы slave'а доходят до мастера;
// 2) мастер "пропадает" (клок остановлен) -> через 1 мс сторож выключает реле;
// 3) мастер возвращается -> реле снова включаются;
// 4) обрыв кабеля slave -> мастер: через 200 мкс link_ok мастера = 0, потом связь возвращается.
// Блокиратор intl в мастере (сценарии 5-8, с самопроверкой):
// 5) все входы в норме, генератор включён -> MONITOR, rdy = 1;
// 6) вход 7 на slave'е ушёл в аварию -> FAULT, бит 7 в data_flt, сброс intl_rst;
// 7) замаскированный вход 3 в аварии -> MONITOR, ничего;
// 8) обрыв кабеля в MONITOR -> через 200 мкс FAULT, бит связи data_flt[26];
// 9) обрыв линии мастер -> slave в MONITOR -> slave сам гасит ногу rdy по своему сторожу.
module tb_system;
    reg clk;                 // 50 МГц, кварц мастера
    reg clk10;               // 10 МГц, свой генератор slave'а
    reg rst;
    reg run;                 // 1 = мастер работает, 0 = мастер "пропал"
    reg cut;                 // 1 = кабель slave -> мастер оборван
    reg cut_ms;              // 1 = кабель мастер -> slave оборван
    wire s_rdy;              // нога rdy на slave'е (для конечного оборудования)
    wire m_link_ok;          // мастер: связь со slave есть

    reg  [7:0]  cmd;         // команда для реле (data_i мастера)
    wire [31:0] answer;      // ответ slave'а, принятый мастером
    reg  [23:0] inputs;      // 24 входа slave'а (на плате: 0 = норма, мастер инвертирует)
    reg  [1:0]  power;       // 2 бита питания (1 = норма)
    wire [7:0]  relay;       // реле на плате slave'а

    // блокиратор: заглушки вместо регистров CPU
    reg         gen_on;
    reg  [25:0] data_mask;
    reg         intl_rst;
    wire [26:0] data_flt;
    wire        rdy;

    // провода кабеля: мастер -> slave
    wire m_clk, m_cs, m_d;
    // провода кабеля: slave -> мастер
    wire s_clk, s_cs, s_d;

    master_top u_master (
        .clk    (clk & run),     // остановленный клок = мастер пропал
        .rst    (rst),
        .data_i (cmd),
        .data_o (answer),
        .link_ok(m_link_ok),
        .gen_on (gen_on),
        .data_mask(data_mask),
        .intl_rst (intl_rst),
        .data_flt(data_flt),
        .rdy    (rdy),
        .clk_tx (m_clk),
        .CSn_tx (m_cs),
        .do     (m_d),
        .clk_rx (s_clk & ~cut),      // оборванный кабель: клока нет,
        .CSn_rx (s_cs | cut),        // CSn висит в 1
        .di     (s_d)
    );

    slave_top u_slave (
        .clk_rx (m_clk & ~cut_ms),   // оборванный кабель: клока нет,
        .CSn_rx (m_cs | cut_ms),     // CSn висит в 1
        .di     (m_d),
        .clk_tx (s_clk),
        .CSn_tx (s_cs),
        .do_o   (s_d),
        .clk10  (clk10),
        .rst    (rst),
        .relay  (relay),
        .rdy    (s_rdy),
        .inputs (inputs),
        .power  (power)
    );

    initial clk = 1'b0;
    always #10 clk = ~clk;       // 50 МГц
    initial clk10 = 1'b0;
    always #50 clk10 = ~clk10;   // 10 МГц

    // ---------------- самопроверка блокиратора ----------------
    localparam IDLE = 2'b00, MONITOR = 2'b01, FAULT = 2'b10;
    integer errors = 0;
    integer checks = 0;

    task check(input [3*8:1] tag, input [1:0] exp_state, input exp_rdy, input [26:0] exp_flt);
        begin
            checks = checks + 1;
            if (u_master.u_intl.state !== exp_state || rdy !== exp_rdy || data_flt !== exp_flt) begin
                errors = errors + 1;
                $display("  FAIL %0s @%0t ns: state=%b (exp %b) rdy=%b (exp %b) flt=%h (exp %h)",
                         tag, $time/1000, u_master.u_intl.state, exp_state, rdy, exp_rdy, data_flt, exp_flt);
            end
        end
    endtask

    // intl_rst от оператора: генератор выключен, импульс на пару тактов clk
    task operator_reset;
        begin
            gen_on = 1'b0;
            intl_rst = 1'b1;
            #40;
            intl_rst = 1'b0;
            #100;
        end
    endtask

    initial begin
        rst       = 1'b1;
        run       = 1'b1;
        cut       = 1'b0;
        cut_ms    = 1'b0;
        cmd       = 8'hA5;
        inputs    = 24'h123456;
        power     = 2'b10;
        gen_on    = 1'b0;
        data_mask = 26'h3000000;     // маскируем питание: после сброса data_o[25:0] = 00ffffff -> "всё в норме"
        intl_rst    = 1'b0;
        repeat (3) @(posedge clk10);
        rst = 1'b0;

        // 0) первый кадр ещё не пришёл: данные "в норме", но связи нет -> rdy = 0
        $display("0. After reset, before first frame: rdy must be 0 (link_ok=0)");
        #500;
        if (answer !== 32'h00ffffff) begin errors = errors + 1; $display("  FAIL 0: answer=%h", answer); end
        check("0", IDLE, 0, 0);
        data_mask = 26'd0;

        // 1) обычный обмен
        #2500;                   // ждём: relay = 5a (a5 инвертированное), answer = 02edcba9
        cmd    = 8'h3C;
        inputs = 24'hABCDEF;
        power  = 2'b01;
        #2500;                   // ждём: relay = c3, answer = 01543210

        // 2) мастер пропал
        run = 1'b0;
        #1200000;                // 1,2 мс: через 1 мс relay должен стать ff (все реле выкл.)

        // 3) мастер вернулся
        run = 1'b1;
        #3000;                   // relay снова c3

        // 4) оборван кабель slave -> мастер
        cut = 1'b1;
        #250000;                 // 250 мкс: через 200 мкс m_link_ok должен стать 0
        cut = 1'b0;
        #3000;                   // первый кадр -> m_link_ok снова 1

        // 5) всё в норме, генератор включён
        $display("5. All inputs OK, generator on -> MONITOR, rdy=1");
        inputs = 24'h000000;     // на плате 0 = норма
        power  = 2'b11;
        #3000;
        check("5a", IDLE, 1, 0);
        gen_on = 1'b1;
        #100;
        check("5b", MONITOR, 1, 0);
        #3000;
        if (s_rdy !== 1'b1) begin errors = errors + 1; $display("  FAIL 5c: slave rdy pin=%b, exp 1", s_rdy); end

        // 6) вход 7 ушёл в аварию
        $display("6. Slave input 7 fails -> FAULT, data_flt bit 7; intl_rst -> IDLE");
        inputs[7] = 1'b1;
        #3000;
        check("6a", FAULT, 0, 27'h0000080);
        inputs[7] = 1'b0;        // вход вернулся, авария держится
        #3000;
        check("6b", FAULT, 0, 27'h0000080);
        operator_reset;
        check("6c", IDLE, 1, 0);

        // 7) замаскированный вход 3
        $display("7. Masked input 3 fails -> stays MONITOR");
        gen_on = 1'b1;
        data_mask[3] = 1'b1;
        inputs[3] = 1'b1;
        #3000;
        check("7a", MONITOR, 1, 0);
        inputs[3] = 1'b0;        // сначала вход возвращается в норму...
        #3000;                   // ...ждём, пока это дойдёт по кабелю (данные идут с задержкой ~1-2 мкс)...
        data_mask = 26'd0;       // ...и только потом снимаем маску
        #100;
        check("7b", MONITOR, 1, 0);

        // 8) обрыв кабеля в MONITOR
        $display("8. Cable cut in MONITOR -> FAULT after 200 us, data_flt[26]");
        cut = 1'b1;
        #100000;                 // 100 мкс: данные застыли "в норме", сторож ещё не сработал
        check("8a", MONITOR, 1, 0);
        #150000;                 // ещё 150 мкс: сторож сработал
        check("8b", FAULT, 0, 27'h4000000);
        cut = 1'b0;              // связь вернулась, авария держится
        #3000;
        if (m_link_ok !== 1'b1) begin errors = errors + 1; $display("  FAIL 8c: link_ok not back"); end
        check("8c", FAULT, 0, 27'h4000000);
        operator_reset;
        check("8d", IDLE, 1, 0);

        // 9) обрыв линии мастер -> slave
        $display("9. Cable master->slave cut in MONITOR -> slave rdy pin drops by its own watchdog");
        gen_on = 1'b1;
        #3000;
        check("9a", MONITOR, 1, 0);
        if (s_rdy !== 1'b1) begin errors = errors + 1; $display("  FAIL 9a: slave rdy pin=%b, exp 1", s_rdy); end
        cut_ms = 1'b1;
        #500000;                 // 500 мкс: мастер уже в FAULT (slave не отвечает), но rdy=0 до slave'а не доходит
        check("9b", FAULT, 0, 27'h4000000);
        $display("  t=%0t ns: master rdy=%b, slave rdy pin=%b (slave watchdog not yet expired)", $time/1000, rdy, s_rdy);
        #700000;                 // ещё 700 мкс (сторож slave'а в тесте = 1 мс): нога rdy должна быть 0
        if (s_rdy !== 1'b0) begin errors = errors + 1; $display("  FAIL 9c: slave rdy pin=%b, exp 0", s_rdy); end
        cut_ms = 1'b0;           // связь вернулась: мастер в FAULT -> в кадре rdy=0
        #3000;
        if (s_rdy !== 1'b0) begin errors = errors + 1; $display("  FAIL 9d: slave rdy pin=%b, exp 0", s_rdy); end
        check("9d", FAULT, 0, 27'h4000000);
        operator_reset;
        #3000;
        check("9e", IDLE, 1, 0);
        if (s_rdy !== 1'b1) begin errors = errors + 1; $display("  FAIL 9e: slave rdy pin=%b, exp 1", s_rdy); end

        $display("");
        if (errors == 0)
            $display("PASS: interlock, %0d checks, no errors", checks);
        else
            $display("FAIL: interlock, %0d errors out of %0d checks", errors, checks);
        $stop;
    end
endmodule
