// One serialization point. A granted AMO read retains the bus for its write.
// Pending read addresses are latched because younger fetches may be redirected.
module fabric #(parameter N=1,L3_LINES=1024,CACHE=1,DIV=8)(
    input clk,reset,rx,
    output tx,
    input [N-1:0] valid,write,lock,
    input [N*64-1:0] address,payload,
    input [N*8-1:0] mask,
    output [N-1:0] done,error,timer_irq,software_irq,
    output [63:0] ticks,
    output [511:0] response,
    output invalidate,
    output [63:0] snoop,
    output mem_valid,mem_write,
    output [63:0] mem_addr,mem_wdata,
    output [7:0] mem_sel,
    input [511:0] mem_line,
    input mem_ready,mem_error,
    output [63:0] l3hits,l3misses
);
    localparam W=N==1 ? 1 : $clog2(N);
    reg [W-1:0] next_id,owner,choice;
    reg busy,exclusive;
    reg [63:0] saved_addr,saved_data;
    reg [7:0] saved_mask;
    reg saved_write,saved_lock;
    integer k;
    always @* begin
        choice=next_id;
        for(k=N-1;k>=0;k=k-1)
            if(valid[(32'(next_id)+k)%N]) choice=W'((32'(next_id)+k)%N);
        if(busy || exclusive) choice=owner;
    end
    wire [63:0] current=address[choice*64+:64];
    wire active=(busy || valid[choice]) && !reset;
    assign mem_addr=busy ? saved_addr : current;
    assign mem_write=busy ? saved_write : write[choice];
    assign mem_wdata=busy ? saved_data : payload[choice*64+:64];
    assign mem_sel=busy ? saved_mask : mask[choice*8+:8];
    wire atomic=busy ? saved_lock : lock[choice];
    wire mmio=mem_addr>=64'h2000000 && mem_addr<64'h80000000;
    wire [63:0] io_data;
    wire io_done,io_err;
    devices #(N,DIV) io(clk,reset,rx,tx,active && mmio,mem_write,mem_addr,
        mem_wdata,mem_sel,io_data,io_done,io_err,ticks,timer_irq,software_irq);
    wire hit,lookup_ready;
    wire [511:0] line;
    wire cached=hit && !mem_write && !mmio;
    assign mem_valid=active && !mmio && !cached && (mem_write || lookup_ready);
    wire ok=active && (mmio ? io_done : cached || (mem_valid && mem_ready && !mem_error));
    wire bad=active && (mmio ? io_err : mem_valid && mem_error);
    assign snoop=mem_addr;
    assign invalidate=ok && mem_write && !mmio;
    line_cache #(L3_LINES,CACHE) llc(clk,reset,mem_addr,ok && !mmio && !mem_write,
        mem_valid && ok && !mem_write,mem_line,invalidate,snoop,hit,line,l3hits,l3misses,lookup_ready);
    assign response=mmio ? {8{io_data}} : cached ? line : mem_line;
    wire match=valid[choice] && current==mem_addr && write[choice]==mem_write &&
               lock[choice]==atomic;
    wire [N-1:0] grant={{(N-1){1'b0}},match}<<choice;
    assign done=grant & {N{ok}};
    assign error=grant & {N{bad}};
    always @(posedge clk) begin
        if(reset) begin
            busy<=0;
            exclusive<=0;
            next_id<=0;
            owner<=0;
        end else if(active) begin
            owner<=choice;
            busy<=!(ok || bad);
            saved_addr<=mem_addr;
            saved_data<=mem_wdata;
            saved_mask<=mem_sel;
            saved_write<=mem_write;
            saved_lock<=atomic;
            if(ok || bad) begin
                next_id<=N==1 ? 0 : choice+1'b1;
                exclusive<=ok && atomic;
            end
        end
    end
endmodule
