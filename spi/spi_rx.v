module spi_rx #(
    parameter WIDTH = 32
)
(
    input wire clk,
    input wire CSn,
    input wire rst,
    input wire di,
    output reg [WIDTH-1:0] data_o,
    output reg data_o_dv
);

reg CSn_prev;
reg [WIDTH-1:0] rx;

wire stb_end;
assign stb_end = (CSn_prev == 1'b0) && (CSn == 1'b1);

always @(posedge clk) begin
     CSn_prev <= CSn;
     if (rst) begin
         CSn_prev <= 1'b1;
     end
end

always @(posedge clk) begin
    data_o_dv <= stb_end;
    if (rst) begin
        data_o <= 0;
        rx <= 0;
    end else if (CSn == 1'b0) begin
        rx <= {rx[WIDTH-2:0], di};
    end
    if (stb_end) begin
        data_o <= rx;
    end
end

endmodule