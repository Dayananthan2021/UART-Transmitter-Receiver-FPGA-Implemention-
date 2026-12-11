`timescale 1ns/1ps
module uart_rx #(parameter integer CLKS_PER_BIT = 434)(
    input wire clk, reset, rx,
    output reg [7:0] data,
    output reg valid, parity_error, frame_error
);
    localparam WIDTH = $clog2(CLKS_PER_BIT);
    localparam integer FULL_COUNT = CLKS_PER_BIT-1, HALF_COUNT = CLKS_PER_BIT/2-1;
    localparam [WIDTH-1:0] FULL = FULL_COUNT[WIDTH-1:0], HALF = HALF_COUNT[WIDTH-1:0];
    localparam IDLE=0, START=1, DATA=2, PARITY=3, STOP=4, WAIT_HIGH=5;
    reg [2:0] state, bit_index;
    reg [WIDTH-1:0] timer;
    reg rx_meta, rx_sync, bad_parity;
    reg [7:0] shift;
    always @(posedge clk) begin
        if (reset) begin
            rx_meta <= 1;
            rx_sync <= 1;
        end else begin
            rx_meta <= rx;
            rx_sync <= rx_meta;
        end
    end

    always @(posedge clk) begin
        valid <= 0;
        parity_error <= 0;
        frame_error <= 0;
        if (reset) begin
            state <= IDLE;
            data <= 0;
            timer <= 0;
            bit_index <= 0;
            shift <= 0;
            bad_parity <= 0;
        end else if (state == IDLE) begin
            if (!rx_sync) begin
                timer <= HALF;
                state <= START;
            end
        end else if (state == WAIT_HIGH) begin
            if (rx_sync) state <= IDLE;
        end else if (timer != 0)
            timer <= timer - 1'b1;
        else begin
            timer <= FULL;
            case (state)
                START: begin
                    bit_index <= 0;
                    state <= rx_sync ? IDLE : DATA;
                end
                DATA: begin
                    shift[bit_index] <= rx_sync;
                    if (bit_index == 7) state <= PARITY;
                    else bit_index <= bit_index + 1'b1;
                end
                PARITY: begin
                    bad_parity <= rx_sync != (^shift);
                    state <= STOP;
                end
                STOP: begin
                    parity_error <= bad_parity;
                    frame_error <= !rx_sync;
                    if (rx_sync && !bad_parity) begin
                        data <= shift;
                        valid <= 1;
                    end
                    state <= rx_sync ? IDLE : WAIT_HIGH;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
