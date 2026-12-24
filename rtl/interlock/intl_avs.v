module intl_avs #(
    parameter N = 26
)(
    input wire clk,
    input wire rst,
    input wire [3:0] address,
    output reg [31:0] readdata,
    input wire [31:0] writedata,
    input wire write,
    input wire read,
    input wire [N-1:0] data_i,
    input wire gen_on,
    input wire link_ok,
    output wire rdy
);

reg [N-1:0] data_mask;
reg ctrl_reg;
wire [N:0] data_flt;

always @(posedge clk) begin
    if (rst) begin
        data_mask <= {N{1'b0}};
        ctrl_reg <= 1'h0;
    end else begin
        ctrl_reg <= 0;
        if (write) begin
            case (address)
                4'h0: data_mask <= writedata[N-1:0];
                4'h1: ctrl_reg <= writedata[0];
            endcase
            end
        end
    end

intl #(.N(N)) u_intl (
    .clk_i     (clk),
    .rst_i     (rst),
    .data_i    (data_i),
    .data_mask (data_mask),
    .intl_rst  (ctrl_reg),
    .gen_on    (gen_on),
    .link_ok   (link_ok),
    .data_flt  (data_flt),
    .rdy       (rdy)
);

always @(posedge clk) begin
    if (rst) begin
        readdata <= 0;
    end else if (read) begin
        case (address)
            4'h0: readdata <= data_mask;
            4'h2: readdata <= data_i;
            4'h3: readdata <= data_flt[N:0];
            4'h4: readdata <= {gen_on, link_ok, rdy};
            default: readdata <= 0;
        endcase
    end
end

endmodule