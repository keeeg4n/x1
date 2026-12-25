module serial_test;
    reg clk=0, reset=1, send=0, pop=0, loopback=1;
    reg [7:0] data;
    wire tx,ready;
    wire [7:0] received,status;
    always #5 clk=!clk;
    uart dut(clk,reset,tx && loopback,send,pop,data,tx,ready,received,status);
    integer i;
    initial begin
        repeat(3) @(negedge clk);
        reset=0;
        for(i=0;i<5;i++) begin
            data=8'ha5+i;
            send=1;
            @(negedge clk);
        end
        send=0;
        if (ready !== 0) $fatal(1,"TX FIFO full");
        repeat(410) @(negedge clk);
        if (status !== 8'h0f) $fatal(1,"overrun %h",status);
        for(i=0;i<4;i++) begin
            if (received !== 8'ha5+i) $fatal(1,"RX byte %d",i);
            pop=1;
            @(negedge clk);
        end
        pop=0;
        if (status[2] !== 0) $fatal(1,"empty");
        loopback=0;
        repeat(90) @(negedge clk);
        if (status[4] !== 1) $fatal(1,"framing");
        $display("PASS serial loopback, overrun, framing");
        $finish;
    end
endmodule
