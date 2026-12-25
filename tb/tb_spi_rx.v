`timescale 1ns/1ps

// Приёмник spi_rx: целые посылки принимаются, обрезанные и слишком длинные - выкидываются.
// 1) посылка A5000001 (32 бита) -> принята;
// 2) посылка 5A000002 (32 бита) -> принята;
// 3) обрезанная (22 бита, кабель воткнули посреди кадра) -> data_o держит 5A000002, frame_ok = 0;
// 4) слишком длинная (33 бита) -> тоже выкинута;
// 5) снова целая 12345678 -> принята, frame_ok = 1.
module tb_spi_rx;
    reg clk;
    reg rst;
    reg CSn;
    reg di;
    reg [31:0] data_i;      // слово, которое "передатчик" отправляет
    wire [31:0] data_o;     // что собрал приёмник
    wire data_o_dv;
    wire frame_ok;

    integer k;
    integer errors = 0;
    integer checks = 0;
    integer dv_count = 0;   // сколько раз приёмник сказал "новые данные"

    spi_rx dut (
        .clk      (clk),
        .rst      (rst),
        .CSn      (CSn),
        .di       (di),
        .data_o   (data_o),
        .data_o_dv(data_o_dv),
        .frame_ok (frame_ok)
    );

    // clk 50 МГц: период 20 нс
    initial clk = 1'b0;
    always #10 clk = ~clk;

    always @(posedge clk) if (data_o_dv) dv_count = dv_count + 1;

    // посылка из nbits старших битов слова d, старшим вперёд, потом пауза
    task send(input [31:0] d, input integer nbits);
        begin
            CSn = 1'b0;
            for (k = 31; k > 31 - nbits; k = k - 1) begin
                di = (k >= 0) ? d[k] : 1'b1;   // 33-й бит - лишняя единица
                @(negedge clk);                // держим один такт
            end
            CSn = 1'b1;
            di  = 1'b0;
            repeat (5) @(negedge clk);         // пауза
        end
    endtask

    task check(input [3*8:1] tag, input [31:0] exp_data, input exp_ok, input integer exp_dv);
        begin
            checks = checks + 1;
            if (data_o !== exp_data || frame_ok !== exp_ok || dv_count !== exp_dv) begin
                errors = errors + 1;
                $display("  FAIL %0s: data_o=%h (exp %h) frame_ok=%b (exp %b) dv=%0d (exp %0d)",
                         tag, data_o, exp_data, frame_ok, exp_ok, dv_count, exp_dv);
            end
        end
    endtask

    // Тестбенч играет роль передатчика: всё меняет на СПАДЕ clk,
    // приёмник читает на ПОДЪЁМЕ.
    initial begin
        rst    = 1'b1;
        CSn    = 1'b1;
        di     = 1'b0;
        data_i = 32'h0;
        repeat (3) @(negedge clk);
        rst = 1'b0;
        repeat (2) @(negedge clk);
        check("0", 32'h0, 0, 0);

        $display("1-2. Two full frames");
        send(32'hA5000001, 32);
        check("1", 32'hA5000001, 1, 1);
        send(32'h5A000002, 32);
        check("2", 32'h5A000002, 1, 2);

        $display("3. Truncated frame (last 22 bits only) -> dropped");
        send(32'hFFFFFFFF << 10, 22);   // старшие 22 бита посылки = хвост 22 бит из единиц
        check("3", 32'h5A000002, 0, 2);

        $display("4. Too long frame (33 bits) -> dropped");
        send(32'h0F0F0F0F, 33);
        check("4", 32'h5A000002, 0, 2);

        $display("5. Full frame again -> accepted");
        send(32'h12345678, 32);
        check("5", 32'h12345678, 1, 3);

        $display("");
        if (errors == 0)
            $display("PASS: %0d checks, no errors", checks);
        else
            $display("FAIL: %0d errors out of %0d checks", errors, checks);
        $stop;
    end
endmodule
