module counter(
    output wire [4:0] cnt,
    output wire done,
    input wire clk,
    input wire rst,
    input wire en,
    input wire clear
);
reg [4:0] inreg;
assign cnt = inreg;
assign done = (inreg == 5'd31);
always @(posedge clk) begin
    if (rst) begin
        inreg <= 5'd0;
    end else if (clear) begin
        inreg <= 5'd0;
    end else if (en) begin
        inreg <= inreg + 1;
    end
end
endmodule
