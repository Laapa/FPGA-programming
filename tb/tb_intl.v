`timescale 1ns/1ps
// Самопроверяющийся тестбенч блокиратора intl.
// После каждого фронта clk тестбенч сравнивает state, rdy и data_flt
// с ожидаемыми значениями; в конце печатает PASS или FAIL с числом ошибок.
// Входы меняются через 1 нс после фронта, проверка тоже через 1 нс после фронта.
module tb_intl;
    localparam N = 8;

    localparam IDLE    = 2'b00;
    localparam MONITOR = 2'b01;
    localparam FAULT   = 2'b10;

    localparam [N-1:0] ALL_OK = {N{1'b1}};

    reg          clk_i;
    reg          rst_i;
    reg  [N-1:0] data_i;
    reg  [N-1:0] data_mask;
    reg          intl_rst;
    reg          gen_on;
    reg          link_ok;
    wire [N:0]   data_flt;
    wire         rdy;

    intl #(.N(N)) dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .data_i(data_i),
        .data_mask(data_mask),
        .intl_rst(intl_rst),
        .gen_on(gen_on),
        .link_ok(link_ok),
        .data_flt(data_flt),
        .rdy(rdy)
    );

    // 50 МГц
    initial clk_i = 0;
    always #10 clk_i = ~clk_i;

    integer errors = 0;
    integer checks = 0;

    // один такт: ждём фронт и даём регистрам устояться
    task tick;
        begin
            @(posedge clk_i);
            #1;
        end
    endtask

    // сравнение с ожидаемым
    task check(input [3*8:1] tag, input [1:0] exp_state, input exp_rdy, input [N:0] exp_flt);
        begin
            checks = checks + 1;
            if (dut.state !== exp_state || rdy !== exp_rdy || data_flt !== exp_flt) begin
                errors = errors + 1;
                $display("  FAIL %0s @%0t: state=%b (exp %b)  rdy=%b (exp %b)  flt=%b (exp %b)",
                         tag, $time, dut.state, exp_state, rdy, exp_rdy, data_flt, exp_flt);
            end
        end
    endtask

    // сброс модуля и входов в исходное: генератор выключен, связь есть, датчики в норме
    task do_reset;
        begin
            rst_i = 1; gen_on = 0; link_ok = 1; data_i = ALL_OK; data_mask = 0; intl_rst = 0;
            tick; tick;
            rst_i = 0;
            tick;
            check("R0", IDLE, 1, 0);
        end
    endtask

    // уборка после аварии: датчики в норме, связь есть, генератор выключен, intl_rst
    task clear_fault;
        begin
            data_i = ALL_OK; data_mask = 0; link_ok = 1; gen_on = 0; intl_rst = 1;
            tick;
            intl_rst = 0;
            tick;
            check("CL", IDLE, 1, 0);
        end
    endtask

    initial begin
        do_reset;

        // ---------------------------------------------------------------
        $display("1. All OK, generator on -> MONITOR");
        gen_on = 1;
        tick; check("1a", MONITOR, 1, 0);
        tick; check("1b", MONITOR, 1, 0);

        // ---------------------------------------------------------------
        $display("2. Sensor 2 drops -> FAULT, latched");
        data_i[2] = 0;
        #1 if (rdy !== 0) begin errors = errors + 1; $display("  FAIL 2-: rdy did not drop immediately"); end
        tick; check("2a", FAULT, 0, 9'b0_0000_0100);
        data_i = ALL_OK;              // датчик вернулся
        tick; check("2b", FAULT, 0, 9'b0_0000_0100);
        tick; check("2c", FAULT, 0, 9'b0_0000_0100);

        // ---------------------------------------------------------------
        $display("3. intl_rst with generator on -> IDLE -> MONITOR, flt cleared");
        intl_rst = 1;
        tick; check("3a", IDLE, 1, 9'b0_0000_0100);   // flt чистится на следующем такте
        intl_rst = 0;
        tick; check("3b", MONITOR, 1, 0);

        // ---------------------------------------------------------------
        $display("6. Generator off -> IDLE");
        gen_on = 0;
        tick; check("6a", IDLE, 1, 0);
        tick; check("6b", IDLE, 1, 0);

        // ---------------------------------------------------------------
        $display("4. Masked sensor 2 drops -> nothing");
        gen_on = 1;
        tick; check("4a", MONITOR, 1, 0);
        data_mask[2] = 1; data_i[2] = 0;
        tick; check("4b", MONITOR, 1, 0);
        tick; check("4c", MONITOR, 1, 0);

        // ---------------------------------------------------------------
        $display("15. Mask removed while sensor 2 is down -> FAULT");
        data_mask = 0;
        tick; check("15a", FAULT, 0, 9'b0_0000_0100);
        clear_fault;

        // ---------------------------------------------------------------
        $display("7. Link lost in IDLE -> rdy=0, no FAULT");
        link_ok = 0;
        tick; check("7a", IDLE, 0, 0);
        tick; check("7b", IDLE, 0, 0);

        // ---------------------------------------------------------------
        $display("8. gen_on while link is down -> MONITOR -> FAULT, link bit [N]");
        gen_on = 1;
        tick; check("8a", MONITOR, 0, 0);
        tick; check("8b", FAULT, 0, 9'b1_0000_0000);
        link_ok = 1;                  // связь вернулась
        tick; check("8c", FAULT, 0, 9'b1_0000_0000);
        clear_fault;

        // ---------------------------------------------------------------
        $display("9. gen_on with bad sensor 5 -> MONITOR -> FAULT");
        data_i[5] = 0;
        tick; check("9a", IDLE, 0, 0);
        gen_on = 1;
        tick; check("9b", MONITOR, 0, 0);
        tick; check("9c", FAULT, 0, 9'b0_0010_0000);
        clear_fault;

        // ---------------------------------------------------------------
        $display("10. MONITOR: gen_on=0 and sensor 1 drop at once -> FAULT");
        gen_on = 1;
        tick; check("10a", MONITOR, 1, 0);
        gen_on = 0; data_i[1] = 0;
        tick; check("10b", FAULT, 0, 9'b0_0000_0010);
        clear_fault;

        // ---------------------------------------------------------------
        $display("11. Accumulation: sensor 0, then sensor 7 -> both bits");
        gen_on = 1;
        tick; check("11a", MONITOR, 1, 0);
        data_i[0] = 0;
        tick; check("11b", FAULT, 0, 9'b0_0000_0001);
        data_i[0] = 1; data_i[7] = 0;
        tick; check("11c", FAULT, 0, 9'b0_1000_0001);
        data_i = ALL_OK;
        tick; check("11d", FAULT, 0, 9'b0_1000_0001);

        // ---------------------------------------------------------------
        $display("12. intl_rst with fault still present (sensor 3), gen_on=1 -> FAULT again");
        data_i[3] = 0;
        intl_rst = 1;
        tick; check("12a", IDLE, 0, 9'b0_1000_1001);  // в FAULT успел накопиться и датчик 3
        intl_rst = 0;
        tick; check("12b", MONITOR, 0, 0);
        tick; check("12c", FAULT, 0, 9'b0_0000_1000);
        clear_fault;

        // ---------------------------------------------------------------
        $display("13. intl_rst in MONITOR -> ignored");
        gen_on = 1;
        tick; check("13a", MONITOR, 1, 0);
        intl_rst = 1;
        tick; check("13b", MONITOR, 1, 0);
        intl_rst = 0;
        tick; check("13c", MONITOR, 1, 0);

        // ---------------------------------------------------------------
        $display("14. 1-clock glitch on sensor 4 -> latched");
        data_i[4] = 0;
        tick; check("14a", FAULT, 0, 9'b0_0001_0000);
        data_i = ALL_OK;
        tick; check("14b", FAULT, 0, 9'b0_0001_0000);
        clear_fault;

        // ---------------------------------------------------------------
        $display("16. Illegal state 2'b11 -> FAULT");
        @(negedge clk_i);
        force dut.state = 2'b11;
        #1 release dut.state;         // регистр держит 11 до следующего фронта
        tick; check("16a", FAULT, 0, 0);
        tick; check("16b", FAULT, 0, 0);
        clear_fault;

        // ---------------------------------------------------------------
        $display("17. rst_i in the middle of FAULT -> IDLE, flt=0");
        gen_on = 1;
        tick; check("17a", MONITOR, 1, 0);
        data_i[6] = 0;
        tick; check("17b", FAULT, 0, 9'b0_0100_0000);
        rst_i = 1;
        tick; check("17c", IDLE, 0, 0);               // датчик 6 всё ещё плохой -> rdy=0
        rst_i = 0; data_i = ALL_OK; gen_on = 0;
        tick; check("17d", IDLE, 1, 0);

        // ---------------------------------------------------------------
        $display("");
        if (errors == 0)
            $display("PASS: %0d checks, no errors", checks);
        else
            $display("FAIL: %0d errors out of %0d checks", errors, checks);
        $stop;
    end
endmodule
