module shift_reg #(
    parameter WIDTH = 32
)(
    input wire clk,
    input wire load,
    input wire [WIDTH-1:0] data_in,
    input wire di,
    input wire rst,
    input wire en,
    output wire do_o,
    output wire [WIDTH-1:0] q
);
    reg [WIDTH-1:0] shreg;
    assign q = shreg;
    assign do_o = shreg[WIDTH-1];
        always @(posedge clk) begin
            if (rst) begin
                shreg <= {WIDTH{1'b0}};
            end else if (load) begin
                shreg <= data_in;
            end else if (en) begin
                shreg <= {shreg[WIDTH-2:0], di};
            end
        end
endmodule
