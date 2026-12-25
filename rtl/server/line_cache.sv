// Direct mapped, clean-only lines. All writes reach the serialization point.
// A broadcast invalidation has priority over a simultaneous refill.
module line_cache #(parameter LINES=64, ENABLE=1)(
    input clk,reset,
    input [63:0] addr,
    input access,fill,
    input [511:0] incoming,
    input invalidate,
    input [63:0] snoop,
    output hit,
    output [511:0] line,
    output reg [63:0] hits,misses
);
    localparam B=$clog2(LINES);
    reg [LINES-1:0] valid;
    reg [63:6+B] tag[0:LINES-1];
    reg [511:0] data[0:LINES-1];
    wire [B-1:0] index=addr[5+B:6], victim=snoop[5+B:6];
    wire evict=invalidate && valid[victim] && tag[victim]==snoop[63:6+B];
    assign hit=ENABLE!=0 && valid[index] && tag[index]==addr[63:6+B];
    assign line=data[index];
    always @(posedge clk) begin
        if(reset) begin
            valid<=0;
            hits<=0;
            misses<=0;
        end else begin
            if(access && hit) hits<=hits+1;
            if(access && !hit) misses<=misses+1;
            if(evict) valid[victim]<=0;
            if(ENABLE!=0 && fill && !(invalidate && snoop[63:6]==addr[63:6])) begin
                valid[index]<=1;
                tag[index]<=addr[63:6+B];
                data[index]<=incoming;
            end
        end
    end
endmodule
