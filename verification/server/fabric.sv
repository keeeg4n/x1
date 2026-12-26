// Two independent masters. Exercise redirects during an outstanding fill,
// fairness, error termination, locked operations and LLC coherence.
module fabric_test;
    reg clk=0,reset=1,rx=1;
    always #5 clk=!clk;
    reg [1:0] valid=0,write=0,lock=0;
    reg [127:0] address=0,payload=0;
    reg [15:0] mask='1;
    reg [511:0] mem_line=0;
    reg mem_ready=0,mem_error=0;
    wire [1:0] done,error,timer_irq,software_irq;
    wire [63:0] ticks,snoop,mem_addr,mem_wdata,l3hits,l3misses;
    wire [7:0] mem_sel;
    wire [511:0] response;
    wire tx,invalidate,mem_valid,mem_write;
    fabric #(.N(2),.L3_LINES(4)) dut(.*);
    localparam [63:0] A='h80000000, B=A+64, C=A+128;
    integer i;
    task lookup;
        begin
            #1;
            if(done!==0 || error!==0 || mem_valid!==0)
                $fatal(1,"completion before synchronous set read");
            @(negedge clk);
        end
    endtask
    initial begin
        repeat(2) @(negedge clk);
        reset=0; valid=3; address={B,A};
        @(negedge clk);
        address={B,C};
        repeat(4) begin
            #1;
            if(!mem_valid || mem_addr!==A || done!==0) $fatal(1,"grant changed");
            @(negedge clk);
        end
        mem_line=42; mem_ready=1;
        #1; if(done!==0) $fatal(1,"stale response");
        @(negedge clk); mem_error=1;
        lookup();
        #1; if(error!==2 || done!==0 || mem_addr!==B) $fatal(1,"bus error");
        @(negedge clk); mem_error=0; mem_ready=0;
        address={B,A}; lock=1;
        lookup();
        #1; if(done!==1 || response!==42 || mem_valid) $fatal(1,"LLC read");
        @(negedge clk); lock=0; write=1; payload=37;
        repeat(3) begin
            #1;
            if(mem_addr!==A || !mem_write || !mem_valid || invalidate) $fatal(1,"lock");
            @(negedge clk);
        end
        mem_ready=1;
        #1; if(!invalidate || snoop!==A || done!==1) $fatal(1,"broadcast");
        @(negedge clk); write=0;
        lookup();
        #1; if(mem_addr!==B || !mem_valid || done!==2) $fatal(1,"fairness");
        @(negedge clk); mem_line=37;
        lookup();
        #1; if(!mem_valid || response!==37 || done!==1) $fatal(1,"stale line");
        @(negedge clk);
        for(i=0;i<100;i=i+1) begin
            lookup();
            #1; if(done!==(i%2==0 ? 2 : 1) || mem_valid) $fatal(1,"round robin");
            @(negedge clk);
        end
        if(l3hits!==101 || l3misses!==3) $fatal(1,"cache event counts");
        $display("PASS stalled arbitration, redirect, error, lock and LLC");
        $finish;
    end
endmodule
