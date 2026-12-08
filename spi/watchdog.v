module watchdog (
    input wire clk,
    input wire rst,
    input wire en,
    input wire clear,
    output reg timeout
);
    reg [31:0] counter;
    always @(posedge clk) begin
        if (rst) begin
            counter <= 32'd0;
            timeout <= 1'b0;
        end else if (clear) begin
            counter <= 32'd0;
            timeout <= 1'b0;
        end else if (en) begin
            if (counter == 32'hFFFFFFFF) begin
                timeout <= 1'b1;
            end else begin
                counter <= counter + 1;
                timeout <= 1'b0;
            end
        end else begin
            timeout <= 1'b0;
        end
    end
endmodule