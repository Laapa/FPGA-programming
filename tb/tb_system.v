`timescale 1ns/1ps

// Проверка всей системы: мастер (Cyclone V: dio_avs + intl_avs) <-> slave_top (Cyclone III).
// В мастере два блока на одном clk, соединены проводами:
//   dio.data_o[25:0] -> intl.data_i, dio.link_ok -> intl.link_ok, intl.rdy -> dio.rdy.
// Тестбенч играет роль процессора: data_mask и сброс аварии пишет по шине Avalon в intl_avs,
// часть результатов читает по шине.
// 0) сразу после сброса связи нет -> rdy блокиратора = 0, хотя data_o "всё в норме";
// 1) обычный обмен: команда мастера доходит до реле, входы slave'а доходят до мастера (и до шины);
// 2) мастер "пропадает" (клок остановлен) -> через 1 мс сторож выключает реле;
// 3) мастер возвращается -> реле снова включаются;
// 4) обрыв кабеля slave -> мастер: через 200 мкс link_ok мастера = 0, потом связь возвращается.
// Блокиратор (сценарии 5-9, с самопроверкой):
// 5) все входы в норме, генератор включён -> MONITOR, rdy = 1;
// 6) вход 7 на slave'е ушёл в аварию -> FAULT, бит 7 в data_flt, сброс по шине;
// 7) замаскированный (по шине) вход 3 в аварии -> MONITOR, ничего;
// 8) обрыв кабеля в MONITOR -> через 200 мкс FAULT, бит связи data_flt[26];
// 9) обрыв линии мастер -> slave в MONITOR -> slave сам гасит ногу rdy по своему сторожу.
// Обрезанные кадры (кабель воткнули посреди кадра) должны выкидываться:
// 10) кабель slave -> мастер вернулся посреди кадра -> мусор не попал ни в data_o, ни в data_flt;
// 11) кабель мастер -> slave вернулся посреди кадра -> реле и нога rdy не дёрнулись;
// 12) плохой контакт: 300 мкс приходят только обрезанные кадры -> сторож мастера срабатывает.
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

    reg         gen_on;      // внешний провод: генератор включён
    wire        rdy;         // intl_avs -> dio_avs

    // шина Avalon к dio_avs (только чтение)
    reg  [3:0]  d_address;
    reg         d_read;
    wire [31:0] d_readdata;
    // шина Avalon к intl_avs
    reg  [3:0]  i_address;
    reg         i_read;
    reg         i_write;
    reg  [31:0] i_writedata;
    wire [31:0] i_readdata;
    reg  [31:0] rd;          // сюда кладём прочитанное

    // карты регистров
    localparam [3:0] D_DATA = 4'h0, D_STATUS = 4'h1;
    localparam [3:0] I_MASK = 4'h0, I_CTRL = 4'h1, I_FLT = 4'h3;

    // провода кабеля: мастер -> slave
    wire m_clk, m_cs, m_d;
    // провода кабеля: slave -> мастер
    wire s_clk, s_cs, s_d;

    wire m_clk_run = clk & run;  // остановленный клок = мастер пропал (весь чип)

    dio_avs u_dio_avs (
        .clk     (m_clk_run),
        .rst     (rst),
        .address (d_address),
        .read    (d_read),
        .readdata(d_readdata),
        .data_i  (cmd),
        .rdy     (rdy),
        .data_o  (answer),
        .link_ok (m_link_ok),
        .clk_tx  (m_clk),
        .CSn_tx  (m_cs),
        .do_o    (m_d),
        .clk_rx  (s_clk & ~cut),     // оборванный кабель: клока нет,
        .CSn_rx  (s_cs | cut),       // CSn висит в 1
        .di      (s_d)
    );

    intl_avs #(.N(26)) u_intl_avs (
        .clk      (m_clk_run),
        .rst      (rst),
        .address  (i_address),
        .readdata (i_readdata),
        .writedata(i_writedata),
        .write    (i_write),
        .read     (i_read),
        .data_i   (answer[25:0]),
        .gen_on   (gen_on),
        .link_ok  (m_link_ok),
        .rdy      (rdy)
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

    // ---------------- шина (процессор) ----------------
    // запись: один такт write, потом на шине покой
    task intl_write(input [3:0] a, input [31:0] d);
        begin
            @(posedge clk); #1;
            i_address = a; i_writedata = d; i_write = 1'b1;
            @(posedge clk); #1;
            i_write = 1'b0; i_address = 4'hF; i_writedata = 32'h0;
        end
    endtask

    // чтение: один такт read, readdata готов сразу после фронта (латентность 1)
    task intl_read(input [3:0] a, output [31:0] d);
        begin
            @(posedge clk); #1;
            i_address = a; i_read = 1'b1;
            @(posedge clk); #1;
            i_read = 1'b0; i_address = 4'hF;
            d = i_readdata;
        end
    endtask

    task dio_read(input [3:0] a, output [31:0] d);
        begin
            @(posedge clk); #1;
            d_address = a; d_read = 1'b1;
            @(posedge clk); #1;
            d_read = 1'b0; d_address = 4'hF;
            d = d_readdata;
        end
    endtask

    // ---------------- самопроверка ----------------
    localparam IDLE = 2'b00, MONITOR = 2'b01, FAULT = 2'b10;
    integer errors = 0;
    integer checks = 0;

    task check(input [3*8:1] tag, input [1:0] exp_state, input exp_rdy, input [26:0] exp_flt);
        begin
            checks = checks + 1;
            if (u_intl_avs.u_intl.state !== exp_state || rdy !== exp_rdy || u_intl_avs.data_flt !== exp_flt) begin
                errors = errors + 1;
                $display("  FAIL %0s @%0t ns: state=%b (exp %b) rdy=%b (exp %b) flt=%h (exp %h)",
                         tag, $time/1000, u_intl_avs.u_intl.state, exp_state, rdy, exp_rdy,
                         u_intl_avs.data_flt, exp_flt);
            end
        end
    endtask

    // сравнение слова, прочитанного по шине
    task check_bus(input [3*8:1] tag, input [31:0] got, input [31:0] exp);
        begin
            checks = checks + 1;
            if (got !== exp) begin
                errors = errors + 1;
                $display("  FAIL %0s @%0t ns: bus got %h, expected %h", tag, $time/1000, got, exp);
            end
        end
    endtask

    // сброс аварии оператором: генератор выключен, запись в ctrl_reg по шине
    task operator_reset;
        begin
            gen_on = 1'b0;
            intl_write(I_CTRL, 1);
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
        d_address = 4'hF; d_read = 1'b0;
        i_address = 4'hF; i_read = 1'b0; i_write = 1'b0; i_writedata = 32'h0;
        repeat (3) @(posedge clk10);
        rst = 1'b0;
        // маскируем питание: после сброса data_o[25:0] = 00ffffff -> "всё в норме"
        intl_write(I_MASK, 32'h0300_0000);

        // 0) первый кадр ещё не пришёл: данные "в норме", но связи нет -> rdy = 0
        $display("0. After reset, before first frame: rdy must be 0 (link_ok=0)");
        #500;
        if (answer !== 32'h00ffffff) begin errors = errors + 1; $display("  FAIL 0: answer=%h", answer); end
        check("0", IDLE, 0, 0);
        intl_write(I_MASK, 0);

        // 1) обычный обмен
        #2500;                   // ждём: relay = 5a (a5 инвертированное), answer = 02edcba9
        dio_read(D_DATA, rd);
        check_bus("1a", rd, 32'h02ED_CBA9);
        dio_read(D_STATUS, rd);
        check_bus("1b", rd, 1);
        cmd    = 8'h3C;
        inputs = 24'hABCDEF;
        power  = 2'b01;
        #2500;                   // ждём: relay = c3, answer = 01543210
        dio_read(D_DATA, rd);
        check_bus("1c", rd, 32'h0154_3210);

        // 2) мастер пропал
        run = 1'b0;
        #1200000;                // 1,2 мс: через 1 мс relay должен стать ff (все реле выкл.)

        // 3) мастер вернулся
        run = 1'b1;
        #3000;                   // relay снова c3

        // 4) оборван кабель slave -> мастер
        cut = 1'b1;
        #250000;                 // 250 мкс: через 200 мкс m_link_ok должен стать 0
        dio_read(D_STATUS, rd);
        check_bus("4a", rd, 0);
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
        $display("6. Slave input 7 fails -> FAULT, data_flt bit 7; reset over the bus -> IDLE");
        inputs[7] = 1'b1;
        #3000;
        check("6a", FAULT, 0, 27'h0000080);
        intl_read(I_FLT, rd);
        check_bus("6x", rd, 32'h0000_0080);
        inputs[7] = 1'b0;        // вход вернулся, авария держится
        #3000;
        check("6b", FAULT, 0, 27'h0000080);
        operator_reset;
        check("6c", IDLE, 1, 0);

        // 7) замаскированный вход 3
        $display("7. Masked input 3 fails -> stays MONITOR");
        gen_on = 1'b1;
        intl_write(I_MASK, 32'h0000_0008);
        inputs[3] = 1'b1;
        #3000;
        check("7a", MONITOR, 1, 0);
        inputs[3] = 1'b0;        // сначала вход возвращается в норму...
        #3000;                   // ...ждём, пока это дойдёт по кабелю (данные идут с задержкой ~1-2 мкс)...
        intl_write(I_MASK, 0);   // ...и только потом снимаем маску
        #100;
        check("7b", MONITOR, 1, 0);

        // 8) обрыв кабеля в MONITOR
        $display("8. Cable cut in MONITOR -> FAULT after 200 us, data_flt[26]");
        cut = 1'b1;
        #100000;                 // 100 мкс: данные застыли "в норме", сторож ещё не сработал
        check("8a", MONITOR, 1, 0);
        #150000;                 // ещё 150 мкс: сторож сработал
        check("8b", FAULT, 0, 27'h4000000);
        intl_read(I_FLT, rd);
        check_bus("8x", rd, 32'h0400_0000);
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

        // 10) кабель slave -> мастер вернулся посреди кадра
        $display("10. Cable slave->master back in the middle of a frame -> truncated frame dropped");
        gen_on = 1'b1;
        #3000;
        check("10a", MONITOR, 1, 0);
        cut = 1'b1;
        #10000;                          // 10 мкс без связи (сторож 200 мкс не успеет)
        @(negedge s_cs);                 // slave начал кадр...
        repeat (10) @(posedge clk);      // ...10 бит уже ушли в никуда
        cut = 1'b0;                      // остальные 22 бита дойдут до мастера
        #600;                            // обрезанный кадр закончился, следующий ещё не пришёл
        check_bus("10b", answer, 32'h03FF_FFFF);   // data_o не испорчен
        check("10c", MONITOR, 1, 0);
        #3000;                           // пришли целые кадры
        check("10d", MONITOR, 1, 0);
        check_bus("10e", answer, 32'h03FF_FFFF);

        // 11) кабель мастер -> slave вернулся посреди кадра
        $display("11. Cable master->slave back in the middle of a frame -> relay and rdy pin do not glitch");
        check_bus("11a", relay, 8'hC3);
        cut_ms = 1'b1;
        #10000;                          // 10 мкс (сторож slave'а 1 мс не успеет)
        @(negedge m_cs);
        repeat (10) @(posedge clk);
        cut_ms = 1'b0;
        #600;
        check_bus("11b", relay, 8'hC3);
        check_bus("11c", s_rdy, 1);
        #3000;
        check_bus("11d", relay, 8'hC3);
        check_bus("11e", s_rdy, 1);
        check("11f", MONITOR, 1, 0);

        // 12) плохой контакт: каждый кадр от slave приходит обрезанным
        $display("12. Bad contact: only truncated frames for 300 us -> master watchdog fires");
        repeat (300) begin
            @(negedge s_cs);
            cut = 1'b1;                  // начало кадра теряется
            repeat (10) @(posedge clk);
            cut = 1'b0;                  // хвост доходит
        end
        check_bus("12a", m_link_ok, 0);
        check("12b", FAULT, 0, 27'h4000000);       // только бит связи, мусора нет
        check_bus("12c", answer, 32'h03FF_FFFF);
        #3000;                           // контакт починили: целые кадры
        check_bus("12d", m_link_ok, 1);
        operator_reset;
        check("12e", IDLE, 1, 0);

        $display("");
        if (errors == 0)
            $display("PASS: interlock, %0d checks, no errors", checks);
        else
            $display("FAIL: interlock, %0d errors out of %0d checks", errors, checks);
        $stop;
    end
endmodule
