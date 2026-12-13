`timescale 1ns/1ps
module tb_watchdog;
    reg clk;
    reg rst;
    reg cs;
    wire timeout;
    watchdog dut (
        .clk(clk),
        .rst(rst),
        .cs(cs),
        .timeout(timeout)
    );

    always begin
        #50 clk = ~clk;
    end
    initial begin
        clk = 0;
        rst = 1;
        cs = 1;
        #100;
        rst = 0;
        repeat (10) begin
            cs = 0; // Enable the watchdog
            repeat (10) @(posedge clk);
                cs = 1; // Reset the watchdog
            repeat (10) @(posedge clk);
        end
        repeat (10100) @(posedge clk);
        cs = 0; // Reset the watchdog
        repeat (10) @(posedge clk);
        cs = 1; // Enable the watchdog again
        repeat (10000) @(posedge clk);
        $stop;
    end
endmodule

