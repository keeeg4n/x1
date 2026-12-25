`ifdef X1_FP
// HardFloat Release 1, RISC-V specialization. W includes the sign bit.
module fp_lane #(parameter E=8,P=24,W=E+P)(
    input clk,reset,start,
    input [31:0] ins,
    input [2:0] rm,
    input [W-1:0] x,y,z,
    input [63:0] integer_in,
    output reg [W-1:0] result,
    output reg [63:0] integer_out,
    output reg [4:0] flags,
    output done
);
    wire [4:0] op=ins[31:27];
    wire [2:0] f=ins[14:12];
    wire [W:0] a,b,c,sum,product,fused,quotient,converted;
    wire [4:0] af,mf,ff,df,cf,iflags;
    fNToRecFN #(E,P) ra(x,a), rb(y,b), rc(z,c);
    addRecFN #(E,P) add(1'b1,op[0],a,b,rm,sum,af);
    mulRecFN #(E,P) mul(1'b1,a,b,rm,product,mf);
    mulAddRecFN #(E,P) fma(1'b1,ins[3:2],a,b,c,rm,fused,ff);
    wire ready;
    divSqrtRecFN_small #(E,P) div(!reset,clk,1'b1,ready,start && ready && !done,
        op==11,a,b,rm,done,,quotient,df);
    wire lt,eq,gt,unordered;
    compareRecFN #(E,P) cmp(a,b,f!=2,lt,eq,gt,unordered,cf);
    wire [63:0] source=ins[21] ? integer_in : {{32{!ins[20] && integer_in[31]}},integer_in[31:0]};
    iNToRecFN #(64,E,P) fromint(1'b1,!ins[20],source,rm,converted,iflags);
    wire [63:0] long_value;
    wire [31:0] word_value;
    wire [2:0] lf,wf;
    recFNToIN #(E,P,64) tolong(1'b1,a,rm,!ins[20],long_value,lf);
    recFNToIN #(E,P,32) toword(1'b1,a,rm,!ins[20],word_value,wf);
    wire [2:0] exceptions=ins[21] ? lf : wf;
    wire [W-1:0] add_out,mul_out,fma_out,div_out,from_out;
    recFNToFN #(E,P) u0(sum,add_out), u1(product,mul_out), u2(fused,fma_out),
        u3(quotient,div_out), u4(converted,from_out);
    wire neg=x[W-1], sign_y=y[W-1];
    wire special=&x[W-2:P-1], tiny=!(|x[W-2:P-1]), fraction=|x[P-2:0];
    wire nan=special && fraction, inf=special && !fraction;
    wire normal=!special && !tiny, sub=tiny && fraction, zero=tiny && !fraction;
    wire nan_y=(&y[W-2:P-1]) && (|y[P-2:0]);
    wire [9:0] classes={nan && x[P-2],nan && !x[P-2],inf && !neg,normal && !neg,
        sub && !neg,zero && !neg,zero && neg,sub && neg,normal && neg,inf && neg};
    localparam [W-1:0] QNAN={1'b0,{E{1'b1}},1'b1,{(P-2){1'b0}}};
    wire inf_y=(&y[W-2:P-1]) && !nan_y;
    wire zero_y=!(|y[W-2:0]);
    wire snan=nan && !x[P-2], snan_y=nan_y && !y[P-2];
    // The iterative divider leaves its remainder uninitialized on a first
    // special-case operation. Select IEEE encodings independently of that path.
    wire invalid_div=(zero && zero_y) || (inf && inf_y);
    always @* begin
        result=0;
        integer_out=0;
        flags=0;
        if(ins[6:0]!=7'h53) begin result=fma_out; flags=ff; end
        else case(op)
            0,1: begin result=add_out; flags=af; end
            2: begin result=mul_out; flags=mf; end
            3: begin
                if(nan || nan_y || invalid_div) begin
                    result=QNAN;
                    flags[4]=snan || snan_y || invalid_div;
                end else if(inf || zero_y) begin
                    result={neg^sign_y,{E{1'b1}},{(P-1){1'b0}}};
                    flags[3]=!inf && zero_y;
                end else if(zero || inf_y) result={neg^sign_y,{(W-1){1'b0}}};
                else begin result=div_out; flags=df; end
            end
            11: begin
                if(nan || (neg && !zero)) begin
                    result=QNAN;
                    flags[4]=snan || (!nan && neg && !zero);
                end else if(zero || inf) result=x;
                else begin result=div_out; flags=df; end
            end
            4: result={f==0 ? sign_y : f==1 ? !sign_y : neg^sign_y,x[W-2:0]};
            5: begin
                result=nan ? (nan_y ? QNAN : y) : nan_y ? x :
                    (f[0] ? gt || (eq && !neg) : lt || (eq && neg)) ? x : y;
                flags[4]=snan || snan_y;
            end
            20: begin integer_out[0]=f==2 ? eq : f==1 ? lt : lt || eq; flags=cf; end
            24: begin
                integer_out=ins[21] ? long_value : {{32{word_value[31]}},word_value};
                flags={|exceptions[2:1],3'b0,exceptions[0]};
            end
            26: begin result=from_out; flags=iflags; end
            28: integer_out={54'd0,classes};
            30: result=integer_in[W-1:0];
            default: ;
        endcase
    end
endmodule
`endif
