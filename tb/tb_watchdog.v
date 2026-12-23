`timescale 1ns/1ps
module tb_watchdog;
    reg clk;
    reg rst;
    reg kick;
    wire timeout;
    watchdog dut (
        .clk(clk),
        .rst(rst),
        .kick(kick),
        .timeout(timeout)
    );

    always begin
        #50 clk = ~clk;
    end

    // однотактный строб kick
    task pulse_kick;
        begin
            @(posedge clk); #1 kick = 1;
            @(posedge clk); #1 kick = 0;
        end
    endtask

    initial begin
        clk = 0;
        rst = 1;
        kick = 0;
        #100;
        rst = 0;
        repeat (100) @(posedge clk);    // после сброса кадров нет: timeout должен быть 1
        repeat (10) begin
            pulse_kick;                 // кадры идут регулярно: timeout = 0
            repeat (20) @(posedge clk);
        end
        repeat (10100) @(posedge clk);  // кадры пропали: через LIMIT тактов timeout = 1
        pulse_kick;                     // связь вернулась: timeout = 0
        repeat (10000) @(posedge clk);
        $stop;
    end
endmodule
