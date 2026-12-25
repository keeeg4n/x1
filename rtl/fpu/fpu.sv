`ifdef X1_FP
module fpu(
    input clk,reset,issue,retire,
    input [31:0] ins,
    input [2:0] frm,
    input [63:0] source,load_value,
    output [63:0] store_value,integer_result,
    output [4:0] flags,
    output wait_fp,
    output reg legal
);
    reg [63:0] regs[0:31];
    wire [63:0] x=regs[ins[19:15]],y=regs[ins[24:20]],z=regs[ins[31:27]];
    assign store_value=y;
    function automatic [31:0] unbox(input [63:0] a);
        unbox=(&a[63:32]) ? a[31:0] : 32'h7fc00000;
    endfunction
    wire [4:0] op=ins[31:27],rs2=ins[24:20];
    wire [2:0] f=ins[14:12],rm=f==7 ? frm : f;
    wire dbl=ins[25];
    wire mem=ins[6:0]==7'h07 || ins[6:0]==7'h27;
    wire arith=ins[6:0]==7'h53;
    wire integer_dest=arith && (op==20 || op==24 || op==28);
    always @* begin
        legal=!ins[26] && rm<=4;
        if(mem) legal=f==2 || f==3;
        else if(arith) case(op)
            0,1,2,3: legal=!ins[26] && rm<=4;
            4,20: legal=!ins[26] && f<=2;
            5: legal=!ins[26] && f<=1;
            8: legal=!ins[26] && rm<=4 && rs2=={4'd0,!dbl};
            11: legal=!ins[26] && rm<=4 && rs2==0;
            24,26: legal=!ins[26] && rm<=4 && rs2<=3;
            28: legal=!ins[26] && rs2==0 && f<=1;
            30: legal=!ins[26] && rs2==0 && f==0;
            default: legal=0;
        endcase
    end
    wire slow=arith && (op==3 || op==11);
    wire sd,dd;
    assign wait_fp=slow && !(dbl ? dd : sd);
    wire [31:0] single_value,narrow;
    wire [63:0] double_value,si,di,wide;
    wire [4:0] sf,df,nf,wf;
    fp_lane #(8,24) sp(clk,reset,issue && slow && !dbl,ins,rm,unbox(x),unbox(y),unbox(z),
        source,single_value,si,sf,sd);
    fp_lane #(11,53) dp(clk,reset,issue && slow && dbl,ins,rm,x,y,z,
        source,double_value,di,df,dd);
    wire [32:0] rs,ns;
    wire [64:0] rd,wd;
    fNToRecFN #(8,24) sr(unbox(x),rs);
    fNToRecFN #(11,53) dr(x,rd);
    recFNToRecFN #(8,24,11,53) widen(1'b1,rs,rm,wd,wf);
    recFNToRecFN #(11,53,8,24) narrow_op(1'b1,rd,rm,ns,nf);
    recFNToFN #(8,24) sn(ns,narrow);
    recFNToFN #(11,53) dw(wd,wide);
    wire convert=arith && op==8;
    assign flags=mem ? 0 : convert ? (dbl ? wf : nf) : dbl ? df : sf;
    assign integer_result=op==28 && f==0 ? (dbl ? x : {{32{x[31]}},x[31:0]}) : dbl ? di : si;
    wire [63:0] result=mem ? (f==3 ? load_value : {32'hffffffff,load_value[31:0]}) :
        dbl ? (convert ? wide : double_value) : {32'hffffffff,convert ? narrow : single_value};
    always @(posedge clk)
        if(retire && !integer_dest && ins[6:0]!=7'h27) regs[ins[11:7]]<=result;
endmodule
`endif
