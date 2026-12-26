// Abstract one data bit per line. Four line addresses alias into two sets.
// Both clients can complete a fill on the edge of a broadcast write.
module cache_pair(
    input clk,reset,write,value,fill0,fill1,
    input [1:0] a0,a1,wa,
    output violation,shared_hit
);
    reg [3:0] memory;
    wire [511:0] data0,data1;
    wire hit0,hit1;
    wire [63:0] snoop={56'd0,wa,6'd0};
    always @(posedge clk) begin
        if(reset) memory<=0;
        else if(write) memory[wa]<=value;
    end
    line_cache #(2) c0(clk,reset,{56'd0,a0,6'd0},1'b0,fill0,
        {512{memory[a0]}},write,snoop,hit0,data0,,,);
    line_cache #(2) c1(clk,reset,{56'd0,a1,6'd0},1'b0,fill1,
        {512{memory[a1]}},write,snoop,hit1,data1,,,);
    assign violation=(hit0 && data0[0]!=memory[a0]) || (hit1 && data1[0]!=memory[a1]);
    assign shared_hit=hit0 && hit1 && a0==a1;
endmodule
