module region_test;
    wire halfword=0;
    reg clk=0,reset=1,write=0,machine_fetch=0,machine_data=0,store=1,load=0;
    reg [11:0] index=0;
    reg [63:0] updated=0,pc='h1000,address='h1000,ipte_addr='h1010,dpte_addr='h1008;
    reg [1:0] size=2;
    wire selected,deny_fetch,deny_data,ipmp,dpmp;
    wire [63:0] value;
    pmp dut(.*);
    always #5 clk=!clk;
    task put(input [11:0] id, input [63:0] val);
        index=id;
        updated=val;
        write=1;
        @(negedge clk);
        write=0;
    endtask
    initial begin
        @(negedge clk);
        reset=0;
        if({deny_fetch,deny_data}!==2'b11) $fatal(1,"default deny");
        put('h3b0,'h400);
        put('h3b1,'h402);
        put('h3b2,'h404);
        put('h3a0,'h890f11); // NA4 read, TOR RWX, locked TOR read
        #1;
        if({deny_fetch,deny_data,ipmp,dpmp}!==4'b1110) $fatal(1,"priority and PTE access %b%b%b%b",deny_fetch,deny_data,ipmp,dpmp);
        load=1; store=0; #1;
        if(deny_data!==0) $fatal(1,"NA4 read");
        size=3; #1;
        if(deny_data!==1) $fatal(1,"partial range");
        machine_data=1; #1;
        if(deny_data!==1) $fatal(1,"partial M range");
        size=2; address='h1004; pc='h1004; store=1; #1;
        if({deny_fetch,deny_data}!==0) $fatal(1,"TOR");
        address='h1008; #1;
        if(deny_data!==1) $fatal(1,"locked TOR write");
        put('h3b1,0);
        #1; if(value!=='h402) $fatal(1,"locked lower bound");
        $display("PASS PMP matching, priority, default policy and lock");
        $finish;
    end
endmodule
