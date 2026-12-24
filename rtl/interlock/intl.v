module intl #(
parameter N = 32
)(
    input clk_i,
    input rst_i,
    input [N-1:0] data_i,
    input [N-1:0] data_mask,
    input intl_rst,
    input gen_on,
    input link_ok,
    output reg [N:0] data_flt,
    output wire rdy
);
localparam IDLE = 2'b00;
localparam MONITOR = 2'b01;
localparam FAULT = 2'b10;
reg [1:0] state;

assign rdy = ((state == FAULT) || (link_ok == 0)) ? 1'b0 : &(data_i | data_mask);

always @(posedge clk_i) begin
    if (rst_i) begin
        data_flt <= 0;
    end else begin
        data_flt <= (state != IDLE) ? data_flt | {~link_ok, ~(data_i | data_mask)} : 0;
    end
end

always @(posedge clk_i) begin
    if (rst_i) begin
        state <= IDLE;
    end else begin
        case (state)
            IDLE: begin
                if (gen_on) begin
                    state <= MONITOR;
                end
            end
            MONITOR: begin
                if (rdy == 1'b0) begin
                    state <= FAULT;
                end else if (gen_on == 1'b0) begin
                    state <= IDLE;
                end
            end
            FAULT: begin
                if (intl_rst) begin
                    state <= IDLE;
                end
            end
            default: begin
                state <= FAULT;
            end
        endcase
    end
end

endmodule