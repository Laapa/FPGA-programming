module shift_reg (
    input wire clk,
    input wire load,
    input wire [31:0] data_in,
    input wire di,
    input wire rst,
    output wire do_o,
    output wire [31:0] q
);
    reg [31:0] shreg;
    assign q = shreg;
    assign do_o = shreg[31];
        always @(posedge clk) begin
            if (rst) begin
                shreg <= 32'd0;
            end else if (load) begin
                shreg <= data_in;
            end else begin
                shreg <= {shreg[30:0], di};
            end
        end
endmodule
