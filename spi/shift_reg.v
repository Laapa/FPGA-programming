module shift_reg (
    input wire clk,
    input wire load,
    input wire [7:0] data_in,
    input wire di,
    input wire rst,
    output wire do_o,
    output wire [7:0] q
);
    reg [7:0] shreg;
    assign q = shreg;
    assign do_o = shreg[7];
        always @(posedge clk) begin
            if (rst) begin
                shreg <= 8'b00000000;
            end else if (load) begin
                shreg <= data_in;
            end else begin
                shreg <= {shreg[6:0], di};
            end
        end
endmodule
