`timescale 1ns/1ps
// Самопроверяющийся тестбенч dio_avs (dio + Avalon-MM slave, только чтение) вместе с slave_top.
// Тестбенч играет роль процессора: читает регистры по шине.
// Карта: 0 data_o (r), 1 status (r) = {31'b0, link_ok}, остальное читается как 0.
// 1) после сброса: data_o = 00ffffff (входы инвертированы), связи нет;
// 2) обмен идёт: входы и питание slave'а читаются по шине, link_ok = 1;
// 3) входы поменялись -> по шине новое значение;
// 4) латентность чтения 1 такт, readdata держится без read;
// 5) пустые адреса читаются как 0;
// 6) провод rdy доходит до ноги rdy slave'а, реле = ~data_i;
// 7) обрыв кабеля slave -> мастер: через 200 мкс link_ok = 0, data_o держит последнее;
// 8) кабель вернулся -> link_ok = 1, данные снова свежие;
// 9) rst обнуляет readdata.
module tb_dio_avs;
    localparam [3:0] A_DATA   = 4'h0;
    localparam [3:0] A_STATUS = 4'h1;

    reg clk;                 // 50 МГц, мастер
    reg clk10;               // генератор slave'а (как в tb_system)
    reg rst;
    reg cut;                 // 1 = кабель slave -> мастер оборван

    // Avalon
    reg  [3:0]  address;
    reg         read;
    wire [31:0] readdata;

    // провода dio_avs
    reg  [7:0]  cmd;         // реле
    reg         rdy;         // как будто от блокиратора
    wire [31:0] data_o;
    wire        link_ok;

    // slave
    reg  [23:0] inputs;      // на плате 0 = норма, мастер инвертирует
    reg  [1:0]  power;
    wire [7:0]  relay;
    wire        s_rdy;

    wire m_clk, m_cs, m_d;
    wire s_clk, s_cs, s_d;

    dio_avs dut (
        .clk     (clk),
        .rst     (rst),
        .address (address),
        .read    (read),
        .readdata(readdata),
        .clk_rx  (s_clk & ~cut),
        .clk_tx  (m_clk),
        .CSn_rx  (s_cs | cut),
        .CSn_tx  (m_cs),
        .di      (s_d),
        .do_o    (m_d),
        .data_i  (cmd),
        .rdy     (rdy),
        .data_o  (data_o),
        .link_ok (link_ok)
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
        .rdy    (s_rdy),
        .inputs (inputs),
        .power  (power)
    );

    initial clk = 1'b0;
    always #10 clk = ~clk;
    initial clk10 = 1'b0;
    always #50 clk10 = ~clk10;

    integer errors = 0;
    integer checks = 0;
    integer i;

    task tick;
        begin
            @(posedge clk);
            #1;
        end
    endtask

    task check(input [3*8:1] tag, input [31:0] got, input [31:0] exp);
        begin
            checks = checks + 1;
            if (got !== exp) begin
                errors = errors + 1;
                $display("  FAIL %0s @%0t ns: got %h, expected %h", tag, $time, got, exp);
            end
        end
    endtask

    // чтение по шине: запрос один такт, readdata готов сразу после фронта
    task bus_check(input [3*8:1] tag, input [3:0] a, input [31:0] exp);
        begin
            tick;
            address = a; read = 1;
            tick;
            read = 0; address = 4'hF;
            check(tag, readdata, exp);
        end
    endtask

    initial begin
        rst = 1; cut = 0; address = 4'hF; read = 0;
        cmd = 8'hA5; rdy = 0; inputs = 24'h123456; power = 2'b10;
        repeat (3) @(posedge clk10);
        rst = 0;

        // ---------------------------------------------------------------
        $display("1. After reset, before first frame: data_o = 00ffffff, no link");
        check("1a", readdata, 0);
        bus_check("1b", A_DATA, 32'h00FF_FFFF);
        bus_check("1c", A_STATUS, 0);

        // ---------------------------------------------------------------
        $display("2. Frames go: slave inputs and power are read over the bus");
        #5000;
        bus_check("2a", A_DATA, 32'h02ED_CBA9);   // {power=10, ~123456}
        bus_check("2b", A_STATUS, 1);

        // ---------------------------------------------------------------
        $display("3. Inputs change -> new value on the bus");
        inputs = 24'hABCDEF; power = 2'b01;
        #5000;
        bus_check("3a", A_DATA, 32'h0154_3210);

        // ---------------------------------------------------------------
        $display("4. Read latency = 1, value held until next read");
        bus_check("4a", A_STATUS, 1);
        tick;
        address = A_DATA; read = 1;
        #1 check("4b", readdata, 1);              // до фронта ещё старое
        tick; read = 0;
        check("4c", readdata, 32'h0154_3210);
        address = A_STATUS;                       // read = 0 -> адрес не важен
        tick; tick;
        check("4d", readdata, 32'h0154_3210);

        // ---------------------------------------------------------------
        $display("5. Empty addresses read as 0");
        for (i = 2; i < 16; i = i + 1) begin
            bus_check("5-", A_DATA, 32'h0154_3210);
            bus_check("5a", i[3:0], 0);
        end

        // ---------------------------------------------------------------
        $display("6. rdy wire reaches slave rdy pin, relay = ~data_i");
        rdy = 1; cmd = 8'h3C;
        #5000;
        check("6a", s_rdy, 1);
        check("6b", relay, 8'hC3);
        rdy = 0;
        #5000;
        check("6c", s_rdy, 0);

        // ---------------------------------------------------------------
        $display("7. Cable slave -> master cut: link_ok = 0 after 200 us, data_o holds");
        cut = 1;
        inputs = 24'h000000;                      // уже не дойдёт
        #150000;
        bus_check("7a", A_STATUS, 1);             // 150 мкс: ещё ждём
        #100000;
        bus_check("7b", A_STATUS, 0);             // 250 мкс: связи нет
        check("7c", link_ok, 0);
        bus_check("7d", A_DATA, 32'h0154_3210);   // последнее принятое

        // ---------------------------------------------------------------
        $display("8. Cable back -> link_ok = 1, fresh data");
        cut = 0;
        #5000;
        bus_check("8a", A_STATUS, 1);
        bus_check("8b", A_DATA, 32'h01FF_FFFF);   // {power=01, ~000000}

        // ---------------------------------------------------------------
        $display("9. rst clears readdata");
        rst = 1; tick;
        check("9a", readdata, 0);
        rst = 0;

        // ---------------------------------------------------------------
        $display("");
        if (errors == 0)
            $display("PASS: %0d checks, no errors", checks);
        else
            $display("FAIL: %0d errors out of %0d checks", errors, checks);
        $stop;
    end
endmodule
