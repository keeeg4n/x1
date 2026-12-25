module run #(parameter PRIV=0, AW=16, C=1);
    reg clk=0, reset=1;
    always #5 clk=!clk;
    wire [63:0] pc,addr,wdata,rvfi_pc_rdata,rvfi_rd_wdata,fault_pc,retired;
    wire [31:0] rvfi_insn;
    wire [7:0] sel;
    wire [4:0] rvfi_rd_addr,cause;
    wire request,we,rvfi_valid,halted;
    localparam WORDS=1<<(AW-3);
    reg [63:0] mem[0:WORDS-1];
    wire [127:0] window={mem[pc[AW-1:3]+1'b1],mem[pc[AW-1:3]]};
    wire [31:0] instruction=window[pc[2:1]*16+:32];
    wire fetch_error=pc[63:AW]!=(64'h80000000>>AW);
    wire [63:0] rdata=mem[addr[AW-1:3]];
    wire err=request && addr[63:AW]!=(64'h80000000>>AW);
    wire ack=request && !err;
    wire timer_irq=$test$plusargs("pending");
    wire software_irq=timer_irq, external_irq=timer_irq;
    wire [63:0] time_value=0;
    wire [63:0] ipte_addr, dpte_addr;
    wire [63:0] ipte=mem[ipte_addr[AW-1:3]], dpte=mem[dpte_addr[AW-1:3]];
    wire ipte_err=ipte_addr[63:AW]!=(64'h80000000>>AW), dpte_err=dpte_addr[63:AW]!=(64'h80000000>>AW);
    core #(.C(C),.EXT(1),.PRIV(PRIV),.RESET_PC(64'h80000000)) cpu(.fetch_wait(1'b0),.invalidate(1'b0),.snoop(64'd0),.fetch_valid(),.lock_read(),.sleeping(),.*);
    integer i,first,last,n;
`ifdef X1_FP
    always @(posedge clk)
        if(cpu.fp_commit && !cpu.floating.integer_dest && cpu.mi[6:0]!=7'h27)
            $display("freg %h %d %h",cpu.mp,cpu.mi[11:7],cpu.floating.result);
`endif
    always @(posedge clk) if (ack && we)
        for(i=0;i<8;i++) if(sel[i]) mem[addr[AW-1:3]][8*i+:8]<=wdata[8*i+:8];
    initial begin
`ifdef X1_FP
        $readmemh("build/fp/image.hex",mem);
`else
        if(PRIV) $readmemh("build/priv/image.hex",mem);
        else $readmemh("build/arch/image.hex",mem);
`endif
        repeat(3) @(negedge clk);
        reset=0;
        repeat(100000) begin
            @(negedge clk);
            if(rvfi_valid) $display("%h %h %d %h",rvfi_pc_rdata,rvfi_insn,rvfi_rd_addr,rvfi_rd_wdata);
            if(PRIV && mem[WORDS-2]!==0) begin
                if(mem[WORDS-2]!==1) $fatal(1,"failure %h",mem[WORDS-2]);
                $display("PASS privileged program");
                $finish;
            end
            if(halted) begin
                if(cause!==3 || mem[WORDS-2]!==1)
                    $fatal(1,"pc=%h cause=%d tohost=%h",fault_pc,cause,mem[WORDS-2]);
                if ($value$plusargs("first=%d",first) && $value$plusargs("last=%d",last))
                    for(n=first;n<last;n=n+2) $display("sig %h%h",mem[n+1],mem[n]);
                $finish;
            end
        end
        $fatal(1,"timeout pc=%h",pc);
    end
endmodule
