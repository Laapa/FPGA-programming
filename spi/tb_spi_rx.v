`timescale 1ns/1ps

module tb_spi_rx;
    reg clk;
    reg rst;
    reg CSn;
    reg di;
    reg [31:0] data_i;      // слово, которое "передатчик" отправляет
    wire [31:0] data_o;     // что собрал приёмник

    integer k;

    spi_rx dut (
        .clk    (clk),
        .rst    (rst),
        .CSn    (CSn),
        .di     (di),
        .data_o (data_o)
    );

    // clk 50 МГц: период 20 нс
    initial clk = 1'b0;
    always #10 clk = ~clk;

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

        // посылка 1
        data_i = 32'hA5000001;
        CSn = 1'b0;
        for (k = 31; k >= 0; k = k - 1) begin
            di = data_i[k];          // бит k на провод
            @(negedge clk);          // держим один такт
        end
        CSn = 1'b1;                  // 32 такта прошло: конец посылки
        di  = 1'b0;

        repeat (5) @(negedge clk);   // пауза

        // посылка 2
        data_i = 32'h5A000002;
        CSn = 1'b0;
        for (k = 31; k >= 0; k = k - 1) begin
            di = data_i[k];
            @(negedge clk);
        end
        CSn = 1'b1;
        di  = 1'b0;

        repeat (5) @(negedge clk);
        $stop;
    end
endmodule