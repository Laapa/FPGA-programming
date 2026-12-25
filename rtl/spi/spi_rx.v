module spi_rx #(
    parameter WIDTH = 32
)
(
    input wire clk,
    input wire CSn,
    input wire rst,
    input wire di,
    output reg [WIDTH-1:0] data_o,
    output reg data_o_dv,
    output reg frame_ok          // 1 = последний кадр был целым (ровно WIDTH бит)
);

// Кадр принимается, только если за время CSn = 0 пришло ровно WIDTH бит.
// Обрезанный кадр (кабель воткнули посреди кадра) или слишком длинный - выкидывается:
// data_o держит последний целый кадр, data_o_dv не выдаётся, frame_ok = 0.
localparam CW = $clog2(WIDTH + 2);

reg CSn_prev;
reg [WIDTH-1:0] rx;
reg [CW-1:0] cnt;                // сколько бит пришло в текущем кадре (стоит на WIDTH+1 = "слишком много")

wire stb_end;
wire full;
assign stb_end = (CSn_prev == 1'b0) && (CSn == 1'b1);
assign full    = (cnt == WIDTH);

always @(posedge clk) begin
     CSn_prev <= CSn;
     if (rst) begin
         CSn_prev <= 1'b1;
     end
end

always @(posedge clk) begin
    data_o_dv <= stb_end && full;
    if (rst) begin
        data_o   <= 0;
        rx       <= 0;
        cnt      <= 0;
        frame_ok <= 1'b0;
    end else begin
        if (CSn == 1'b0) begin
            rx <= {rx[WIDTH-2:0], di};
            if (cnt != WIDTH + 1) begin
                cnt <= cnt + 1'b1;
            end
        end else begin
            cnt <= 0;                // между кадрами счёт с нуля
        end
        if (stb_end) begin
            frame_ok <= full;
            if (full) begin
                data_o <= rx;
            end
        end
    end
end

endmodule
