module master_top #(
    parameter WIDTH = 32
)(
    input wire clk_rx,
    output wire clk_tx,
    input wire CSn_rx,
    output wire CSn_tx,
    input wire di,
    output wire do,
    input wire clk,
    input wire rst,
    input wire [7:0] data_i,
    output wire [WIDTH-1:0] data_o,
    output wire link_ok,             // 1 = связь со slave есть (для блокиратора intl)
    input wire gen_on,
    input wire [25:0] data_mask,
    input wire intl_rst,
    output wire [26:0] data_flt,
    output wire rdy
);
    wire stb;
    wire kick;
    wire timeout;
    reg CSn_meta;
    reg CSn_sync;
    reg CSn_prev;
    localparam TOP = 6'd49;
    reg [5:0] counter;
    assign stb = (counter == TOP);
    assign clk_tx = clk;
    wire [WIDTH-1:0] rx_word;
    reg [WIDTH-1:0] rx_safe;
    assign data_o = {rx_safe[31:24], ~rx_safe[23:0]};

    always @(posedge clk) begin
        if (rst) begin
            counter <= 0;
        end else if (!stb) begin
            counter <= counter + 1;
        end
        if (stb) begin
            counter <= 0;
        end
    end

    // "фотография" принятого слова в домен clk: по kick rx_word уже стоит спокойно
    always @(posedge clk) begin
        if (rst) begin
            rx_safe <= 0;
        end else if (kick) begin
            rx_safe <= rx_word;
        end
    end

    spi_tx #(.WIDTH(WIDTH)) u_tx (
    .clk    (clk_tx),
    .rst    (rst),
    .stb    (stb),
    .data_i ({{WIDTH-9{1'b0}}, rdy, data_i}),   // [8] = rdy (все подсистемы в норме), [7:0] = реле
    .CSn    (CSn_tx),
    .do_o   (do)
);
    spi_rx #(.WIDTH(WIDTH)) u_rx (
    .clk    (clk_rx),
    .CSn    (CSn_rx),
    .rst    (rst),
    .di     (di),
    .data_o (rx_word),
    .data_o_dv ()
);

    // CSn_rx приходит от slave (чужой домен clk_rx) -> синхронизатор на своём clk
    always @(posedge clk) begin
        if (rst) begin
            CSn_meta <= 1'b1;
            CSn_sync <= 1'b1;
            CSn_prev <= 1'b1;   // 1, иначе после сброса ложный kick
        end else begin
            CSn_meta <= CSn_rx;
            CSn_sync <= CSn_meta;
            CSn_prev <= CSn_sync;
        end
    end

    assign kick = (CSn_prev == 1'b0) && (CSn_sync == 1'b1);   // подъём CSn = конец кадра от slave

    watchdog u_wd(
        .clk(clk),
        .rst(rst),
        .kick(kick),
        .timeout(timeout)
    );

    intl #(.N(26)) u_intl (
        .clk_i(clk),
        .rst_i(rst),
        .gen_on(gen_on),
        .data_i(data_o[25:0]),
        .data_mask(data_mask),
        .intl_rst(intl_rst),
        .data_flt(data_flt),
        .rdy(rdy),
        .link_ok(~timeout)
    );

    assign link_ok = ~timeout;

endmodule