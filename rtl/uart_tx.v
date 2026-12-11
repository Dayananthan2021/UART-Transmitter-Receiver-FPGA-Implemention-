`timescale 1ns/1ps
// Accept one byte on a rising edge with send && !busy.
module uart_tx #(parameter integer CLKS_PER_BIT = 434)(
    input wire clk, reset, send,
    input wire [7:0] data,
    output wire tx,
    output reg busy
);
    localparam WIDTH = $clog2(CLKS_PER_BIT);
    localparam integer LAST_COUNT = CLKS_PER_BIT-1;
    localparam [WIDTH-1:0] LAST = LAST_COUNT[WIDTH-1:0];
    reg [WIDTH-1:0] timer;
    reg [10:0] frame;
    reg [3:0] bit_index;
    assign tx = frame[0];
    always @(posedge clk) begin
        if (reset) begin
            busy <= 0;
            frame <= 11'h7ff;
            timer <= 0;
            bit_index <= 0;
        end else if (!busy) begin
            if (send) begin
                frame <= {1'b1, ^data, data, 1'b0};
                busy <= 1;
                timer <= 0;
                bit_index <= 0;
            end
        end else if (timer == LAST) begin
            timer <= 0;
            frame <= {1'b1, frame[10:1]};
            if (bit_index == 10)
                busy <= 0;
            else
                bit_index <= bit_index + 1'b1;
        end else
            timer <= timer + 1'b1;
    end
endmodule
