// Direct mapped clean lines. A lookup samples the set on the rising edge.
// A refill bypasses the RAM output, independent of read-during-write mode.
module line_cache #(parameter LINES=64, ENABLE=1)(
    input clk,reset,
    input [63:0] addr,
    input access,fill,
    input [511:0] incoming,
    input invalidate,
    input [63:0] snoop,
    output hit,
    output [511:0] line,
    output reg [63:0] hits,misses,
    output ready
);
    localparam B=$clog2(LINES);
    reg [LINES-1:0] valid;
    wire [B-1:0] index=addr[5+B:6], victim=snoop[5+B:6];
    reg [B-1:0] sampled, pending_set;
    reg pending, bypass;
    reg [63:6+B] pending_tag, read_tag, snoop_tag, fill_tag;
    reg [511:0] read_data, fill_data;
    (* ram_style="block" *) reg [511:0] data[0:LINES-1];
    reg [63:6+B] tag[0:LINES-1];
    wire install=ENABLE!=0 && !reset && fill &&
                 !(invalidate && snoop[63:6]==addr[63:6]);
    // Snoop uses a second synchronous tag read. A simultaneous write of
    // another tag to that same set supersedes the snoop.
    wire evict=pending && pending_tag==snoop_tag;
    assign ready=ENABLE==0 || sampled==index;
    assign hit=ENABLE!=0 && ready && valid[index] &&
               !(evict && pending_set==index) &&
               (bypass ? fill_tag : read_tag)==addr[63:6+B];
    assign line=bypass ? fill_data : read_data;

    always @(posedge clk) begin
        if(install) begin
            tag[index]<=addr[63:6+B];
            data[index]<=incoming;
            fill_tag<=addr[63:6+B];
            fill_data<=incoming;
        end else begin
            read_data<=data[index];
            read_tag<=tag[index];
        end
        if(invalidate) begin
            snoop_tag<=tag[victim];
            pending_set<=victim;
            pending_tag<=snoop[63:6+B];
        end
        sampled<=index;
        bypass<=install;
        pending<=!reset && invalidate && !(install && victim==index);
        if(reset) begin
            valid<=0;
            hits<=0;
            misses<=0;
        end else begin
            if(access && hit) hits<=hits+1;
            if(access && !hit) misses<=misses+1;
            if(evict) valid[pending_set]<=0;
            if(install) valid[index]<=1;
        end
    end
endmodule
