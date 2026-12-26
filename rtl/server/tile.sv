// A hart, two private L1s, and a unified private L2. D misses take priority.
module tile #(parameter [63:0] ID=0, parameter I_LINES=64,D_LINES=64,L2_LINES=256,CACHE=1)(
    input clk,reset,timer_irq,software_irq,
    input [63:0] ticks,
    output [63:0] ipte_addr,dpte_addr,
    input [63:0] ipte,dpte,
    input ipte_err,dpte_err,
    output valid,write,lock,
    output [63:0] address,payload,
    output [7:0] mask,
    input done,error,
    input [511:0] response,
    input invalidate,
    input [63:0] snoop,
    output [63:0] retired,ih,im,dh,dm,lh,lm,
    output reg [63:0] stalls,
    output sleeping
);
    wire [63:0] pc,addr;
    wire request,we,fetch_valid,lock_read;
    wire i_hit,d_hit,l_hit,i_ready,d_ready,l_ready;
    wire [511:0] i_line,d_line,l_line;
    wire ram=addr>=64'h80000000;
    wire data_hit=request && ram && !we && d_hit && !lock_read;
    wire data=request && !data_hit;
    wire io_pc=pc>=64'h2000000 && pc<64'h80000000;
    wire instruction_miss=fetch_valid && !io_pc && i_ready && !i_hit;
    assign address=data ? addr : pc;
    assign write=data && we;
    assign lock=data && lock_read;
    wire probe=data ? (d_ready || !ram || we || lock_read) : instruction_miss;
    wire cacheable=!data || ram;
    wire local_hit=probe && cacheable && !write && !lock && l_hit;
    assign valid=probe && !local_hit && (l_ready || !cacheable || write || lock);
    wire complete=local_hit || (valid && done);
    wire failed=valid && error;
    wire [511:0] returned=local_hit ? l_line : response;
    wire i_refill=!data && complete;
    wire d_refill=data && complete && !write && ram;
    wire accepted_fetch=fetch_valid && (i_hit || i_refill);
    wire [511:0] ins_block=i_hit ? i_line : returned;
    wire [511:0] load_block=data_hit ? d_line : returned;
    // The final halfword is paired with the next line by core's split path.
    wire [527:0] aligned={16'b0,ins_block};
    wire [31:0] ins=aligned[{1'b0,pc[5:1],4'b0}+:32];
    wire [63:0] value=load_block[{addr[5:3],6'b0}+:64];
    wire ack=data_hit || (data && complete);
    wire fetch_wait=!io_pc && !i_hit && !i_refill && !(!data && failed);
    always @(posedge clk)
        if(reset) stalls<=0;
        else if((fetch_valid && fetch_wait) || (request && !ack)) stalls<=stalls+1;

    line_cache #(I_LINES,CACHE) ic(clk,reset,pc,accepted_fetch,i_refill,
        returned,invalidate,snoop,i_hit,i_line,ih,im,i_ready);
    line_cache #(D_LINES,CACHE) dc(clk,reset,addr,ack && !we && ram,d_refill,
        returned,invalidate,snoop,d_hit,d_line,dh,dm,d_ready);
    line_cache #(L2_LINES,CACHE) l2(clk,reset,address,complete && cacheable && !write,
        valid && done && cacheable && !write,response,invalidate,snoop,l_hit,l_line,lh,lm,l_ready);

    core #(.RESET_PC(64'h1000),.PRIV(1),.EXT(1),.C(1),.SERVER(1),.HART(ID)) cpu(
        .clk(clk),.reset(reset),.timer_irq(timer_irq),.time_value(ticks),
        .software_irq(software_irq),.external_irq(1'b0),.pc(pc),
        .ipte_addr(ipte_addr),.dpte_addr(dpte_addr),.ipte(ipte),.dpte(dpte),
        .ipte_err(ipte_err),.dpte_err(dpte_err),.instruction(ins),
        .fetch_error(io_pc || (!data && failed)),.fetch_wait(fetch_wait),.fetch_valid(fetch_valid),
        .invalidate(invalidate),.snoop(snoop),.lock_read(lock_read),.sleeping(sleeping),
        .request(request),.we(we),.addr(addr),.wdata(payload),.sel(mask),.rdata(value),
        .ack(ack),.err(data && failed),.retired(retired),.halted(),.cause(),.fault_pc(),
        .rvfi_valid(),.rvfi_pc_rdata(),.rvfi_rd_wdata(),.rvfi_insn(),.rvfi_rd_addr());
endmodule
