`timescale 1ns/1ps
module de0_uart #(parameter integer CLKS_PER_BIT = 434)(
    input wire CLOCK_50,
    input wire [1:0] KEY,
    input wire [3:0] SW,
    input wire UART_RX,
    output wire UART_TX,
    output wire [7:0] LED
);
    // KEY0 asserts reset asynchronously. Release propagates on clock edges.
    reg [1:0] reset_pipe;
    always @(posedge CLOCK_50 or negedge KEY[0])
        if (!KEY[0]) reset_pipe <= 2'b11;
        else reset_pipe <= {reset_pipe[0], 1'b0};
    wire reset = reset_pipe[1];

    // The original board debounces KEY in hardware. Synchronize its level
    // and detect a press. Set the DIP switches before pressing send.
    reg key_meta, key_sync, key_prev;
    reg [3:0] sw_meta, sw_sync;
    always @(posedge CLOCK_50) begin
        if (reset) begin
            {key_meta,key_sync,key_prev} <= 3'b111;
            sw_meta <= 0;
            sw_sync <= 0;
        end else begin
            {key_prev,key_sync,key_meta} <= {key_sync,key_meta,KEY[1]};
            sw_meta <= SW;
            sw_sync <= sw_meta;
        end
    end

    wire busy, valid, parity_error, frame_error;
    wire [7:0] received;
    uart_tx #(CLKS_PER_BIT) transmitter(
        .clk(CLOCK_50), .reset(reset), .send(key_prev && !key_sync),
        .data({4'hA, sw_sync}), .tx(UART_TX), .busy(busy));
    uart_rx #(CLKS_PER_BIT) receiver(
        .clk(CLOCK_50), .reset(reset), .rx(UART_RX), .data(received),
        .valid(valid), .parity_error(parity_error), .frame_error(frame_error));

    assign LED = received;
endmodule
