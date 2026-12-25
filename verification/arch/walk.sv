module walk_test;
    reg clk=0,reset=1,flush=0,valid=1,store=0,load=1,sum=0,mxr=0,pte_error=0;
    reg [63:0] va=64'h40403123,satp=64'h8000000000000001,pte;
    reg [1:0] mode=1;
    wire walk,ready,page_fault,access_fault;
    wire [63:0] pa,pte_addr;
    sv39 dut(.*);
    always #5 clk=!clk;
    task check(input bit ok);
        if(!ok) $fatal(1,"walker va=%h pte=%h pa=%h",va,pte,pa);
    endtask
    initial begin
        @(negedge clk);
        reset=0;
        pte='h801;
        #1; check(walk && !ready && pte_addr=='h1008);
        @(negedge clk); pte='hc01;
        #1; check(walk && !ready && pte_addr=='h2010);
        @(negedge clk); pte='h1043;
        #1; check(ready && !page_fault && pa=='h4123 && pte_addr=='h3018);
        @(negedge clk); pte=0;
        #1; check(!walk && ready && pa=='h4123);
        store=1; #1; check(page_fault);
        store=0; mode=0; #1; check(page_fault);
        mode=1; flush=1;
        @(negedge clk); flush=0;
        #1; check(walk && page_fault);
        pte='h443; #1; check(page_fault);
        pte='h20000059; #1; check(page_fault);
        sum=1; mxr=1; #1; check(!page_fault && pa=='h80403123);
        pte_error=1; #1; check(access_fault && !page_fault);
        va=64'h8000000000; #1; check(page_fault && !walk);
        mode=3; #1; check(!page_fault && pa==va);
        $display("PASS Sv39 walk, TLB, permissions and faults");
        $finish;
    end
endmodule
