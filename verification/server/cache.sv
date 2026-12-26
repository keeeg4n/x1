module cache_test;
    reg clk=0,reset=1,access=0,fill=0,invalidate=0;
    reg [63:0] addr=0,snoop=0;
    reg [511:0] incoming;
    wire [511:0] line;
    wire [63:0] hits,misses;
    wire hit,ready;
    always #5 clk=!clk;
    line_cache #(.LINES(4)) dut(.*);
    initial begin
        @(negedge clk); reset=0; access=1; fill=1; incoming='1;
        @(negedge clk); fill=0; addr=63;
        #1; if(hit!==1 || line!=='1) $fatal(1,"offset or fill");
        @(negedge clk); addr=256; fill=1; incoming=42;
        #1; if(hit!==0) $fatal(1,"tag alias");
        @(negedge clk); fill=0; snoop=0; invalidate=1;
        @(negedge clk); if(hit!==1 || line!==42) $fatal(1,"false snoop");
        snoop=256; fill=1;
        @(negedge clk); if(hit!==0 || hits!==3 || misses!==2) $fatal(1,"invalidation");
        $display("PASS cache conflict, snoop priority and counters"); $finish;
    end
endmodule
