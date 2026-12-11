`timescale 1ns/1ps
module tb_uart_rx;
    bit passed=0;
    reg clk=0, reset=1, rx=1;
    always #10 clk = ~clk;
    wire [7:0] data;
    wire valid, parity_error, frame_error;
    uart_rx dut(.*);
    integer good=0, pe=0, fe=0;
    always @(negedge clk) begin
        if (valid) good++;
        if (parity_error) pe++;
        if (frame_error) fe++;
    end

    // Independent wire driver at the nominal baud (nanoseconds per bit).
    localparam BIT_NS=8681;
    task automatic drive_frame(input logic [7:0] value, input bit flip, bad_stop);
        rx=0; #BIT_NS;
        for (int i=0; i<8; i++) begin
            rx=value[i]; #BIT_NS;
        end
        rx=(^value)^flip; #BIT_NS;
        rx=!bad_stop; #BIT_NS;
    endtask
    initial begin
        #100; reset=0;
        #113; rx=0; #500; rx=1; #(12*BIT_NS);
        if ({good,pe,fe} !== 0) $fatal(1,"False start accepted");
        for (int n=0; n<256; n++) begin
            drive_frame(n[7:0],0,0);
            if (data !== n[7:0] || good !== n+1) $fatal(1,"Byte %0d",n);
        end
        drive_frame(8'h53,1,0);
        if (pe!==1 || fe!==0 || good!==256 || data!==8'hff) $fatal(1,"Parity handling");
        drive_frame(8'h76,0,1);
        #(12*BIT_NS);
        if (fe!==1 || pe!==1 || good!==256 || data!==8'hff) $fatal(1,"Bad stop/break handling");
        rx=1; #BIT_NS;
        drive_frame(8'h5a,0,0);
        if (data!==8'h5a || good!==257) $fatal(1,"Recovery");
        passed=1;
        $display("PASS tb_uart_rx");
        if (!$test$plusargs("batch_check")) $finish;
    end
endmodule
