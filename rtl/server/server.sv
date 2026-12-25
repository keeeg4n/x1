module server #(parameter N=1,CACHE=1,I_LINES=64,D_LINES=64,L2_LINES=256,L3_LINES=1024)(
    input clk,reset,rx,
    output tx,mem_valid,mem_write,
    output [63:0] mem_addr,mem_wdata,
    output [7:0] mem_sel,
    input [511:0] mem_line,
    input mem_ready,mem_error,
    output [N*64-1:0] ipte_addr,dpte_addr,
    input [N*64-1:0] ipte,dpte,
    input [N-1:0] ipte_err,dpte_err,
    output [N*64-1:0] retired,ih,im,dh,dm,lh,lm,stalls,
    output [N-1:0] sleeping,
    output [63:0] l3hits,l3misses
);
    wire [N-1:0] valid,write,lock,done,error,timer_irq,software_irq;
    wire [N*64-1:0] address,payload;
    wire [N*8-1:0] mask;
    wire [63:0] ticks,snoop;
    wire [511:0] response;
    wire invalidate;
    fabric #(N,L3_LINES,CACHE) bus(.*);
    genvar i;
    generate for(i=0;i<N;i=i+1) begin: harts
        tile #(64'(i),I_LINES,D_LINES,L2_LINES,CACHE) hart(
            clk,reset,timer_irq[i],software_irq[i],ticks,
            ipte_addr[i*64+:64],dpte_addr[i*64+:64],ipte[i*64+:64],dpte[i*64+:64],
            ipte_err[i],dpte_err[i],valid[i],write[i],lock[i],address[i*64+:64],
            payload[i*64+:64],mask[i*8+:8],done[i],error[i],response,invalidate,snoop,
            retired[i*64+:64],ih[i*64+:64],im[i*64+:64],dh[i*64+:64],dm[i*64+:64],
            lh[i*64+:64],lm[i*64+:64],stalls[i*64+:64],sleeping[i]);
    end endgenerate
endmodule
