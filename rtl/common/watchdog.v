module watchdog (
    input wire clk,
    input wire rst,
    input wire kick,
    output wire timeout
);

    localparam LIMIT = 14'd10000;   // 10000 тактов * 20 нс = 200 мкс
    reg [13:0] counter;
    assign timeout = (counter == LIMIT);

always @(posedge clk) begin
        counter <= counter + 1;
        if (rst) begin
            counter <= LIMIT;       // fail-safe: после сброса связи нет, пока не придёт первый кадр
        end else if (kick) begin
            counter <= 14'd0;
        end else if (counter == LIMIT) begin
            counter <= LIMIT;
        end
    end
endmodule
