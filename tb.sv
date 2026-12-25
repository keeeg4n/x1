module tb;
 reg clk=0,rst=1,we=0;
 reg [7:0] addr;
 reg [31:0] data,program_mem[0:13];
 wire [7:0] done,fault;
 wire [255:0] results,cycles,retired;
 x1 dut(clk,rst,we,addr,data,done,fault,results,cycles,retired);
 always #5 clk=~clk;
 integer i;
 task run;
   input integer len;
   input [7:0] faults;
   integer j;
   begin
     for(j=0;j<len;j=j+1) begin
       @(negedge clk); rst=1; we=1; addr=j; data=program_mem[j];
     end
     @(negedge clk); we=0;rst=0;
     for(j=0;j<700 && done!==8'hff;j=j+1) @(negedge clk);
     if(done!==8'hff || fault!==faults) $fatal(1,"timeout or unexpected fault");
   end
 endtask
 initial begin
   $readmemh("demo.hex",program_mem);
   run(14,0);
   for(i=0;i<8;i=i+1) begin
     if(results[i*32+:32]!==1000+i || retired[i*32+:32]!==607 ||
       cycles[i*32+:32]!==(i<4?406:608)) $fatal(1,"demo core %d",i);
   end
   program_mem[0]=32'h00100513; // a0=1
   program_mem[1]=32'h00250513; // a0+=2, must serialize
   program_mem[2]=32'h00100073;
   run(3,0);
   if(results!=={8{32'd3}} || cycles!=={8{32'd3}}) $fatal(1,"dependency");
   program_mem[0]=32'h00202503; // misaligned LW
   run(1,255);
   program_mem[0]=32'hffffffff;
   run(1,255);
   $display("PASS"); $finish;
 end
endmodule
