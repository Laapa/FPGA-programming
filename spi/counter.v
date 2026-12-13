module counter #(
    parameter WIDTH = 32,
    localparam DEPTH = $clog2(WIDTH)
)(
    output wire [DEPTH-1:0] cnt,
    output wire done,
    input wire clk,
    input wire rst,
    input wire en,
    input wire clear
);
reg [DEPTH-1:0] inreg;
assign cnt = inreg;
assign done = (inreg == WIDTH-1);
always @(posedge clk) begin
    if (rst) begin
        inreg <= {DEPTH{1'b0}};
    end else if (clear) begin
        inreg <= {DEPTH{1'b0}};
    end else if (en) begin
        inreg <= inreg + 1;
    end
end
endmodule
