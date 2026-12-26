// One outstanding EX operation. Hold the response until EX advances.
module muldiv(input clk,reset,flush,issue,take,
              input [63:0] a,b, input [2:0] op, input word_op,
              output busy,ready, output [63:0] result);
    localparam [2:0] IDLE=0, PREP=1, DIVIDE=2, SIGN=3, SUM=4, DONE=5;
    reg [2:0] state,fn;
    reg word_mode,negative;
    reg [63:0] x,y,q,r,divisor,raw;
    reg [6:0] left;
    assign busy=state!=IDLE;
    assign ready=state==DONE;
    assign result=word_mode ? {{32{raw[31]}},raw[31:0]} : raw;

    wire sx=!fn[0] && (word_mode ? x[31] : x[63]);
    wire sy=!fn[0] && (word_mode ? y[31] : y[63]);
    wire [63:0] dividend=word_mode ? {{32{sx}},x[31:0]} : x;
    wire [63:0] denominator=word_mode ? {{32{sy}},y[31:0]} : y;
    wire [63:0] magnitude=sx ? -dividend : dividend;
    wire [64:0] difference={r,q[63]}-{1'b0,divisor};
    wire [63:0] selected=fn[1] ? r : q;

    // Registered partial products. Low limbs are always unsigned.
    wire signed [32:0] xl={1'b0,x[31:0]}, yl={1'b0,y[31:0]};
    wire signed [32:0] xh={fn!=3'd3 && x[63],x[63:32]};
    wire signed [32:0] yh={fn==3'd1 && y[63],y[63:32]};
    reg signed [65:0] xy,yx;
    reg [63:0] lo,hi;
    wire signed [66:0] cross_sum={xy[65],xy}+{yx[65],yx};
    wire [127:0] product={hi,lo}+{{29{cross_sum[66]}},cross_sum,32'b0};

    always @(posedge clk) begin
        case(state)
            IDLE: if(issue) begin
                x<=a;
                y<=b;
                fn<=op;
                word_mode<=word_op;
                state<=PREP;
            end
            PREP: if(!fn[2]) begin
                lo<=xl*yl;
                hi<=xh*yh;
                xy<=xl*yh;
                yx<=xh*yl;
                state<=SUM;
            end else if(denominator==0) begin
                raw<=fn[1] ? dividend : 64'hffffffffffffffff;
                state<=DONE;
            end else begin
                negative<=fn[1] ? sx : sx^sy;
                divisor<=sy ? -denominator : denominator;
                q<=word_mode ? {magnitude[31:0],32'b0} : magnitude;
                r<=0;
                left<=word_mode ? 7'd32 : 7'd64;
                state<=DIVIDE;
            end
            DIVIDE: begin
                r<=difference[64] ? {r[62:0],q[63]} : difference[63:0];
                q<={q[62:0],!difference[64]};
                left<=left-7'd1;
                if(left==1) state<=SIGN;
            end
            SIGN: begin
                raw<=negative ? -selected : selected;
                state<=DONE;
            end
            SUM: begin
                raw<=fn==0 ? product[63:0] : product[127:64];
                state<=DONE;
            end
            DONE: if(take) state<=IDLE;
            default: state<=IDLE;
        endcase
        // Kill only the transaction. Data registers have no architectural
        // effect outside DONE and need no high-fanout flush mux.
        if(reset || flush) state<=IDLE;
    end
endmodule
