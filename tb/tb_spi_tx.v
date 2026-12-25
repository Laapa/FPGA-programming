`timescale 1ns/1ps

// Проверка spi_tx в связке со spi_rx:
// передатчик отправляет слово, приёмник должен собрать его в data_o.
module tb_spi_tx;
    reg clk;
    reg rst;
    reg stb;
    reg [31:0] data_i;      // слово на отправку
    wire CSn;               // провод CSn между tx и rx
    wire d;                 // провод данных: tx.do_o -> rx.di
    wire [31:0] data_o;     // слово, собранное приёмником

    spi_tx u_tx (
        .clk    (clk),
        .rst    (rst),
        .stb    (stb),
        .data_i (data_i),
        .CSn    (CSn),
        .do_o   (d)
    );

    spi_rx u_rx (
        .clk    (clk),
        .rst    (rst),
        .CSn    (CSn),
        .di     (d),
        .data_o (data_o),
        .data_o_dv (),
        .frame_ok ()
    );

    // clk 50 МГц: период 20 нс
    initial clk = 1'b0;
    always #10 clk = ~clk;

    initial begin
        rst    = 1'b1;
        stb    = 1'b0;
        data_i = 32'h0;
        repeat (3) @(posedge clk);
        rst = 1'b0;
        repeat (2) @(posedge clk);

        // посылка 1: импульс stb на один такт
        data_i = 32'hA5000001;
        stb = 1'b1;
        @(posedge clk);
        stb = 1'b0;
        repeat (40) @(posedge clk);   // ждём конца посылки (32 такта + запас)

        // посылка 2
        data_i = 32'h5A000002;
        stb = 1'b1;
        @(posedge clk);
        stb = 1'b0;
        repeat (40) @(posedge clk);

        $stop;
    end
endmodule