`timescale 1ns/1ps
module tb_two_boards;
    bit passed=0;
    reg clk_a=0, clk_b=0;
    always #10 clk_a=~clk_a;
    always #10.1 clk_b=~clk_b;
    reg [1:0] key_a=3, key_b=3;
    reg [3:0] sw_a=5, sw_b=10;
    wire ab, ba;
    wire [7:0] led_a, led_b;
    de0_uart a(clk_a,key_a,sw_a,ba,ab,led_a);
    de0_uart b(clk_b,key_b,sw_b,ab,ba,led_b);
    integer starts=0;
    always @(posedge a.busy) starts++;

    // Decode A's TX independently of the RTL receiver.
    task automatic check_wire(input logic [7:0] expected);
        logic [10:0] bits;
        bits={1'b1,^expected,expected,1'b0};
        @(negedge ab); #4340;
        for (int i=0; i<11; i++) begin
            if (ab !== bits[i]) $fatal(1,"TX frame bit %0d",i);
            #8680;
        end
    endtask

    initial begin
        #50; key_a[0]=0; key_b[0]=0;
        #200; key_a[0]=1; key_b[0]=1;
        #200;
        fork
            check_wire(8'ha5);
            begin
                key_a[1]=0; key_b[1]=0;
                #120000;
                if (led_a!==8'haa || led_b!==8'ha5 || starts!==1)
                    $fatal(1,"Simultaneous transfer / held key");
                key_a[1]=1; key_b[1]=1;
            end
        join
        sw_a=1; #200; key_a[1]=0;
        #110000;
        if (led_a!==8'haa || led_b!==8'ha1 || starts!==2) $fatal(1,"Second press");
        passed=1;
        $display("PASS tb_two_boards");
        if (!$test$plusargs("batch_check")) $finish;
    end
    initial begin #400000; if (!passed) $fatal(1,"Timeout"); end
endmodule
