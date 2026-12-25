module device_test;
    reg clk=0,reset=1,valid=0,we=0;
    always #5 clk=!clk;
    wire tx,ready,error;
    wire rx=tx;
    wire [63:0] rdata,ticks;
    wire [7:0] timer_irq,software_irq;
    reg [63:0] addr,wdata;
    reg [7:0] sel;
    devices #(.HARTS(8)) dut(.*);
    task put(input [63:0] a,d,input [7:0] s);
        addr=a; wdata=d; sel=s; valid=1; we=1;
        #1; if(ready!==1) $fatal(1,"write %h",a);
        @(negedge clk); we=0;
    endtask
    initial begin
        repeat(3) @(negedge clk);
        reset=0;
        put('h200001c,64'h100000000,'hf0);
        if(software_irq!==128) $fatal(1,"IPI");
        put('h200001c,0,'hf0);
        put('h2004010,ticks+4,'hff);
        repeat(5) @(negedge clk);
        if(timer_irq!==4 || software_irq!==0) $fatal(1,"MTIP");
        put('h2004014,64'hffffffff00000000,'hf0);
        put('h10000003,'h80000000,8);
        put('h10000000,7,1);
        #1; if(rdata!==7) $fatal(1,"DLAB");
        put('h10000003,'h03000000,8);
        put('h10000000,'ha5,1);
        valid=0;
        repeat(95) @(negedge clk);
        valid=1;
        #1; if(rdata!=='ha5 || timer_irq!==0) $fatal(1,"serial");
        @(negedge clk); addr='h10000005; sel=32;
        #1; if(rdata[40]!==0) $fatal(1,"pop");
        addr=0; #1; if(error!==1) $fatal(1,"unmapped");
        $display("PASS CLINT and MMIO UART"); $finish;
    end
endmodule
