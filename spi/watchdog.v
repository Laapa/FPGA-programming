module watchdog (
    input wire clk,
    input wire rst,
    input wire cs,
    output wire timeout
);

    localparam LIMIT = 14'd10000;
    reg [13:0] counter;
    assign timeout = (counter == LIMIT);

    always @(posedge clk) begin
        counter <= counter + 1;
        if (rst) begin
            counter <= 14'd0;   
        end else if (!cs) begin
            counter <= 14'd0;                   
        end else if (counter == LIMIT) begin
            counter <= LIMIT;
        end
    end
endmodule