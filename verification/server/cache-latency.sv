// Sweep all sets and all 64-bit lanes, including same-set alias and snoop.
module cache_latency #(parameter LINES=64);
    reg clk=0,reset=1,access=0,fill=0,invalidate=0;
    reg [63:0] addr=0,snoop=0;
    reg [511:0] incoming;
    wire [511:0] line;
    wire [63:0] hits,misses;
    wire hit,ready;
    integer i,j;
    always #5 clk=!clk;
    line_cache #(.LINES(LINES)) dut(.*);
    initial begin
        @(negedge clk);
        reset=0;
        for(i=0;i<LINES;i=i+1) begin
            addr=i*64;
            for(j=0;j<8;j=j+1) incoming[64*j+:64]={i,j};
            fill=1;
            @(negedge clk);
            if(!ready || !hit || line!==incoming) $fatal(1,"refill bypass");
        end
        fill=0;
        for(i=0;i<LINES;i=i+1) begin
            addr=i*64;
            #1;
            if(ready!==0 || hit!==0) $fatal(1,"stale set");
            @(negedge clk);
            if(ready!==1 || hit!==1) $fatal(1,"read latency");
            for(j=0;j<8;j=j+1)
                if(line[64*j+:64]!=={i,j}) $fatal(1,"lane alias");
        end
        invalidate=1; snoop=0;
        @(negedge clk);
        addr=0; snoop=64;
        @(negedge clk);
        if(hit!==0) $fatal(1,"missed snoop 0");
        invalidate=0; addr=64;
        @(negedge clk);
        if(hit!==0) $fatal(1,"missed snoop 1");
        $display("PASS %0d sets, eight lanes, consecutive snoops",LINES);
        $finish;
    end
endmodule
