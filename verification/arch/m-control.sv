module m_control;
    reg clk=0,reset=1,flush=0,issue=0,take=0,word_op=0;
    reg [63:0] a=0,b=0;
    reg [2:0] op=0;
    wire [63:0] result;
    wire busy,ready;
    muldiv dut(.*);
    always #5 clk=!clk;
    initial begin
        @(negedge clk);
        reset=0; issue=1; a=-64'd37; b=5; op=4;
        @(negedge clk);
        issue=0;
        repeat(19) @(negedge clk);
        if(!busy || ready) $fatal(1,"divider prematurely done");
        flush=1;
        @(negedge clk);
        if(busy || ready) $fatal(1,"flush left transaction");
        flush=0; issue=1; a=17; b=9; op=0;
        @(negedge clk);
        a=0; b=0; op=7;
        repeat(2) @(negedge clk);
        repeat(5) begin
            if(!busy || !ready || result!==64'd153) $fatal(1,"unstable stalled product");
            @(negedge clk);
        end
        take=1; issue=0;
        @(negedge clk);
        if(busy || ready) $fatal(1,"did not consume");
        issue=1; take=0; a=37; b=5; op=7;
        @(negedge clk);
        issue=0;
        repeat(66) @(negedge clk);
        if(!ready || result!==64'd2) $fatal(1,"remainder latency");
        flush=1;
        @(negedge clk);
        if(busy || ready) $fatal(1,"held response survived kill");
        $display("PASS M flush, latency and backpressure");
        $finish;
    end
endmodule
