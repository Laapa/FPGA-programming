module watchdog (
    input wire clk,
    input wire rst,
    input wire cs,
    output wire timeout
);

    localparam LIMIT = 14'd10000;
    reg [13:0] counter;
    reg CSn_prev;
    wire cs_fall;
    assign timeout = (counter == LIMIT);
    assign cs_fall = (CSn_prev == 1'b1) && (cs == 1'b0);

always @(posedge clk) begin
        CSn_prev <= cs;
        if (rst) begin
            CSn_prev <= 1'b1;
        end
    end

always @(posedge clk) begin
        counter <= counter + 1;
        if (rst) begin
            counter <= 14'd0;   
        end else if (cs_fall) begin
            counter <= 14'd0;                   
        end else if (counter == LIMIT) begin
            counter <= LIMIT;
        end
    end
endmodule