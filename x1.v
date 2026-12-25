// x1: synchronous reset, shared host-loaded instruction store.
// Hold rst high during loading. Data memory is private and uninitialized.
module x1(input clk,input rst,input we,input [7:0] addr,input [31:0] data,
 output [7:0] done,output [7:0] fault,output [255:0] results,
 output [255:0] cycles,output [255:0] retired);
 reg [31:0] rom[0:255];
 always @(posedge clk) if(rst && we) rom[addr]<=data;
 genvar n;
 generate for(n=0;n<8;n=n+1) begin: cores
   wire [31:0] pc;
   wire [7:0] idx=pc[9:2];
   cpu #(.ID(n),.WIDE(n<4)) u(clk,rst,rom[idx],rom[idx+8'd1],pc,
     done[n],fault[n],results[n*32+:32],cycles[n*32+:32],retired[n*32+:32]);
 end endgenerate
endmodule

module cpu #(parameter ID=0, WIDE=0)(
 input clk,input rst,input [31:0] ins,input [31:0] second,
 output reg [31:0] pc,output reg done,output reg fault,
 output [31:0] result,output reg [31:0] cycles,output reg [31:0] retired);
 reg [31:0] r[0:31],mem[0:255];
 assign result=r[10];
 wire [6:0] op=ins[6:0];
 wire [4:0] d=ins[11:7],s=ins[19:15],t=ins[24:20];
 wire [2:0] f=ins[14:12];
 wire [31:0] a=r[s],b=r[t];
 wire [31:0] imm={{20{ins[31]}},ins[31:20]};
 wire [31:0] off={{20{ins[31]}},ins[31:25],ins[11:7]};
 wire [31:0] br={{19{ins[31]}},ins[31],ins[7],ins[30:25],ins[11:8],1'b0};
 wire [31:0] jump={{11{ins[31]}},ins[31],ins[19:12],ins[20],ins[30:21],1'b0};
 wire [31:0] ea=a+((op==7'h23)?off:imm);
 wire [4:0] sh={ea[1:0],3'b000};
 wire [31:0] ld=mem[ea[9:2]]>>sh;
 wire [31:0] y=(op==7'h13)?imm:b;
 // Second slot accepts only ADD/ADDI after ADD/ADDI. No forwarding.
 function isadd;
   input [31:0] w;
   begin isadd=(w[14:12]==0) && (w[6:0]==7'h13 ||
       (w[6:0]==7'h33 && w[31:25]==0)); end
 endfunction
 wire [4:0] sd=second[11:7],ss=second[19:15],st=second[24:20];
 wire pair=WIDE && pc<1020 && isadd(ins) && isadd(second) &&
   (d==0 || (d!=sd && d!=ss && (second[6:0]==7'h13 || d!=st)));
 wire [31:0] sum2=r[ss]+((second[6:0]==7'h13)?
   {{20{second[31]}},second[31:20]}:r[st]);
 reg [31:0] val,npc,mask;
 reg wr,bad,take,stop;
 always @* begin
   val=0; npc=pc+4; mask=0; wr=0; bad=0; take=0; stop=0;
   case(op)
     7'h37: begin wr=1; val={ins[31:12],12'b0}; end
     7'h17: begin wr=1; val=pc+{ins[31:12],12'b0}; end
     7'h6f: begin wr=1; val=pc+4; npc=pc+jump; end
     7'h67: begin wr=1; val=pc+4; npc=(a+imm)&32'hfffffffe; bad=f!=0; end
     7'h63: begin
       case(f)
         0: take=a==b;
         1: take=a!=b;
         4: take=$signed(a)<$signed(b);
         5: take=$signed(a)>=$signed(b);
         6: take=a<b;
         7: take=a>=b;
         default: bad=1;
       endcase
       if(take) npc=pc+br;
     end
     7'h13,7'h33: begin
       wr=1;
       if(op==7'h33 && ins[31:25]!=0 &&
          !(ins[31:25]==7'h20 && (f==0 || f==5))) bad=1;
       case(f)
         0: val=(op==7'h33 && ins[30])?a-b:a+y;
         1: begin val=a<<y[4:0]; if(ins[31:25]!=0) bad=1; end
         2: val=$signed(a)<$signed(y);
         3: val=a<y;
         4: val=a^y;
         5: begin
           if(ins[30]) val=$signed(a)>>>y[4:0]; else val=a>>y[4:0];
           if(ins[31:25]!=0 && ins[31:25]!=7'h20) bad=1;
         end
         6: val=a|y;
         7: val=a&y;
       endcase
     end
     7'h03: begin
       wr=1; bad=ea>=1024;
       case(f)
         0: val={{24{ld[7]}},ld[7:0]};
         1: begin val={{16{ld[15]}},ld[15:0]}; if(ea[0]) bad=1; end
         2: begin val=ld; if(ea[1:0]!=0) bad=1; end
         4: val=ld[7:0];
         5: begin val=ld[15:0]; if(ea[0]) bad=1; end
         default: bad=1;
       endcase
     end
     7'h23: begin
       bad=ea>=1024;
       case(f)
         0: mask=32'hff<<sh;
         1: begin mask=32'hffff<<sh; if(ea[0]) bad=1; end
         2: begin mask=32'hffffffff; if(ea[1:0]!=0) bad=1; end
         default: bad=1;
       endcase
     end
     7'h0f: bad=f!=0; // FENCE: no outstanding requests
     7'h73: if(ins==32'h00100073) stop=1; else bad=1;
     default: bad=1;
   endcase
 end
 integer k;
 always @(posedge clk) begin
   if(rst) begin
     pc<=0; done<=0; fault<=0; cycles<=0; retired<=0;
     for(k=0;k<32;k=k+1) r[k]<=(k==10)?ID:0;
   end else if(!done) begin
     cycles<=cycles+1;
     if(pc>=1024 || pc[1:0]!=0 || bad || npc[1:0]!=0) begin
       done<=1; fault<=1;
     end else if(stop) done<=1;
     else begin
       retired<=retired+(pair?2:1);
       pc<=pair?pc+8:npc;
       if(wr && d!=0) r[d]<=val;
       if(pair && sd!=0) r[sd]<=sum2;
       if(mask!=0) mem[ea[9:2]]<=(mem[ea[9:2]] & ~mask) | ((b<<sh)&mask);
     end
   end
 end
endmodule
