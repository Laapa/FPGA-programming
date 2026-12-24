`timescale 1ns/1ps
// Самопроверяющийся тестбенч обёртки intl_avs (intl + Avalon-MM slave).
// Тестбенч играет роль процессора: пишет и читает регистры по шине.
// Входы меняются через 1 нс после фронта, проверка тоже через 1 нс после фронта.
// Карта: 0 data_mask (r/w), 1 ctrl_reg (w), 2 data_i (r), 3 data_flt (r),
//        4 status (r) = {gen_on, link_ok, rdy}
module tb_intl_avs;
    localparam N = 26;

    localparam [3:0] A_MASK   = 4'h0;
    localparam [3:0] A_CTRL   = 4'h1;
    localparam [3:0] A_DATA   = 4'h2;
    localparam [3:0] A_FLT    = 4'h3;
    localparam [3:0] A_STATUS = 4'h4;

    localparam [N-1:0] ALL_OK = {N{1'b1}};

    reg          clk;
    reg          rst;
    reg  [3:0]   address;
    wire [31:0]  readdata;
    reg  [31:0]  writedata;
    reg          write;
    reg          read;
    reg  [N-1:0] data_i;
    reg          gen_on;
    reg          link_ok;
    wire         rdy;

    intl_avs #(.N(N)) dut (
        .clk(clk),
        .rst(rst),
        .address(address),
        .readdata(readdata),
        .writedata(writedata),
        .write(write),
        .read(read),
        .data_i(data_i),
        .gen_on(gen_on),
        .link_ok(link_ok),
        .rdy(rdy)
    );

    // 50 МГц
    initial clk = 0;
    always #10 clk = ~clk;

    integer errors = 0;
    integer checks = 0;
    integer i;

    // один такт: ждём фронт и даём регистрам устояться
    task tick;
        begin
            @(posedge clk);
            #1;
        end
    endtask

    // сравнение с ожидаемым
    task check(input [3*8:1] tag, input [31:0] got, input [31:0] exp);
        begin
            checks = checks + 1;
            if (got !== exp) begin
                errors = errors + 1;
                $display("  FAIL %0s @%0t: got %h, expected %h", tag, $time, got, exp);
            end
        end
    endtask

    // запись по шине: ровно один такт, потом на шине мусор
    task bus_write(input [3:0] a, input [31:0] d);
        begin
            address = a; writedata = d; write = 1;
            tick;
            write = 0; address = 4'hF; writedata = 32'hDEAD_BEEF;
        end
    endtask

    // чтение по шине: запрос один такт, readdata готов сразу после фронта
    task bus_check(input [3*8:1] tag, input [3:0] a, input [31:0] exp);
        begin
            address = a; read = 1;
            tick;
            read = 0; address = 4'hF;
            check(tag, readdata, exp);
        end
    endtask

    initial begin
        rst = 1; address = 4'hF; writedata = 32'hDEAD_BEEF; write = 0; read = 0;
        data_i = ALL_OK; gen_on = 0; link_ok = 1;
        tick; tick;
        rst = 0;

        // ---------------------------------------------------------------
        $display("1. After reset: mask = 0, no fault");
        check("1a", readdata, 0);
        bus_check("1b", A_MASK, 0);
        bus_check("1c", A_FLT, 0);
        bus_check("1d", A_STATUS, 32'b011);

        // ---------------------------------------------------------------
        $display("2. data_mask: written value is held, upper bits read as 0");
        bus_write(A_MASK, 32'h0000_0005);
        bus_check("2a", A_MASK, 32'h0000_0005);
        tick; tick; tick;
        bus_check("2b", A_MASK, 32'h0000_0005);
        bus_write(A_MASK, 32'hFFFF_FFFF);
        bus_check("2c", A_MASK, 32'h03FF_FFFF);
        bus_write(A_MASK, 0);
        bus_check("2d", A_MASK, 0);

        // ---------------------------------------------------------------
        $display("3. No write strobe -> registers do not change");
        address = A_MASK; writedata = 32'h0000_00FF;
        tick; tick;
        bus_check("3a", A_MASK, 0);

        // ---------------------------------------------------------------
        $display("4. Write to read-only and empty addresses changes nothing");
        bus_write(A_MASK, 32'h0000_0010);
        for (i = 2; i < 16; i = i + 1) begin
            bus_write(i[3:0], 32'hFFFF_FFFF);
            check("4a", dut.ctrl_reg, 0);
        end
        bus_check("4b", A_MASK, 32'h0000_0010);
        bus_write(A_MASK, 0);

        // ---------------------------------------------------------------
        $display("5. ctrl_reg: one-clock pulse, only bit 0 works, mask untouched");
        bus_write(A_MASK, 32'h0000_0005);
        bus_write(A_CTRL, 1);
        check("5a", dut.ctrl_reg, 1);
        tick; check("5b", dut.ctrl_reg, 0);
        tick; check("5c", dut.ctrl_reg, 0);
        bus_write(A_CTRL, 32'hFFFF_FFFE);
        check("5d", dut.ctrl_reg, 0);
        bus_check("5e", A_MASK, 32'h0000_0005);
        bus_write(A_MASK, 0);

        // ---------------------------------------------------------------
        $display("6. data_i: every sensor is seen in its own bit");
        for (i = 0; i < N; i = i + 1) begin
            data_i = ALL_OK ^ (26'd1 << i);
            bus_check("6a", A_DATA, 32'h03FF_FFFF ^ (32'd1 << i));
        end
        data_i = ALL_OK;

        // ---------------------------------------------------------------
        $display("7. Read latency = 1, value held until next read");
        bus_check("7a", A_MASK, 0);
        address = A_DATA; read = 1;
        #1 check("7b", readdata, 0);              // до фронта ещё старое
        tick; read = 0;
        check("7c", readdata, 32'h03FF_FFFF);
        address = A_MASK;                         // read = 0 -> адрес не важен
        tick; tick;
        check("7d", readdata, 32'h03FF_FFFF);

        // ---------------------------------------------------------------
        $display("8. Write-only and empty addresses read as 0");
        bus_check("8-", A_DATA, 32'h03FF_FFFF);
        bus_check("8a", A_CTRL, 0);
        for (i = 5; i < 16; i = i + 1) begin
            bus_check("8-", A_DATA, 32'h03FF_FFFF);
            bus_check("8b", i[3:0], 0);
        end

        // ---------------------------------------------------------------
        $display("9. status = {gen_on, link_ok, rdy}");
        bus_check("9a", A_STATUS, 32'b011);
        gen_on = 1;  tick;
        bus_check("9b", A_STATUS, 32'b111);
        gen_on = 0;  tick;
        link_ok = 0;
        bus_check("9c", A_STATUS, 32'b000);
        link_ok = 1; data_i[0] = 0;               // IDLE, датчик плохой: rdy = 0, аварии нет
        bus_check("9d", A_STATUS, 32'b010);
        bus_check("9e", A_FLT, 0);
        data_i = ALL_OK;

        // ---------------------------------------------------------------
        $display("10. Sensor 3 blinks -> fault waits for operator");
        gen_on = 1; tick; tick;
        data_i[3] = 0; tick;
        data_i = ALL_OK; tick; tick; tick;
        check("10a", rdy, 0);
        bus_check("10b", A_FLT, 32'h0000_0008);
        bus_check("10c", A_STATUS, 32'b110);

        // ---------------------------------------------------------------
        $display("11. Reset over the bus, next fault is latched again");
        bus_write(A_CTRL, 1);
        tick; tick; tick;
        check("11a", rdy, 1);
        bus_check("11b", A_FLT, 0);
        data_i[7] = 0; tick;
        data_i = ALL_OK; tick; tick; tick;
        check("11c", rdy, 0);                     // залипший ctrl_reg сбросил бы аварию сам
        bus_check("11d", A_FLT, 32'h0000_0080);
        bus_write(A_CTRL, 1);
        tick; tick; tick;
        check("11e", rdy, 1);

        // ---------------------------------------------------------------
        $display("12. Mask written over the bus hides sensor 3 only");
        bus_write(A_MASK, 32'h0000_0008);
        data_i[3] = 0; tick; tick;
        check("12a", rdy, 1);
        bus_check("12b", A_FLT, 0);
        bus_check("12c", A_DATA, 32'h03FF_FFF7);  // сам датчик виден несмотря на маску
        data_i[4] = 0; tick; tick;
        check("12d", rdy, 0);
        bus_check("12e", A_FLT, 32'h0000_0010);
        data_i = ALL_OK;
        bus_write(A_CTRL, 1);
        tick; tick; tick;
        check("12f", rdy, 1);

        // ---------------------------------------------------------------
        $display("13. Link lost -> data_flt bit 26");
        link_ok = 0; tick;
        link_ok = 1; tick; tick;
        check("13a", rdy, 0);
        bus_check("13b", A_FLT, 32'h0400_0000);

        // ---------------------------------------------------------------
        $display("14. rst clears mask, fault and readdata");
        gen_on = 0; rst = 1; tick;
        check("14a", readdata, 0);
        rst = 0; tick;
        check("14b", rdy, 1);
        bus_check("14c", A_MASK, 0);
        bus_check("14d", A_FLT, 0);

        // ---------------------------------------------------------------
        $display("");
        if (errors == 0)
            $display("PASS: %0d checks, no errors", checks);
        else
            $display("FAIL: %0d errors out of %0d checks", errors, checks);
        $stop;
    end
endmodule
