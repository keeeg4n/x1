// RV64C integer quadrants. Reserved and unsupported floating encodings
// expand to zero so the regular illegal instruction path handles them.
module decompress(input [15:0] c, output reg [31:0] ins);
    wire [4:0] rd=c[11:7], rs=c[6:2];
    wire [4:0] p={2'b01,c[9:7]}, q={2'b01,c[4:2]};
    wire [11:0] imm={{7{c[12]}},c[6:2]};
    wire [11:0] lw={5'b0,c[5],c[12:10],c[6],2'b0};
    wire [11:0] ld={4'b0,c[6:5],c[12:10],3'b0};
    wire [12:0] br={{5{c[12]}},c[6:5],c[2],c[11:10],c[4:3],1'b0};
    wire [20:0] j={{10{c[12]}},c[8],c[10:9],c[6],c[7],c[2],c[11],c[5:3],1'b0};
    wire [11:0] sp4={2'b0,c[10:7],c[12:11],c[5],c[6],2'b0};
    wire [11:0] sp16={{3{c[12]}},c[4:3],c[5],c[2],c[6],4'b0};
    function automatic [31:0] st(input [11:0] offset,input [4:0] src,base,input dbl);
        st={offset[11:5],src,base,2'b01,dbl,offset[4:0],7'h23};
    endfunction
    always @* begin
        ins=0;
        case ({c[1:0],c[15:13]})
`ifdef X1_FP
            5'b00001: ins={ld,p,3'd3,q,7'h07};
            5'b00101: ins=st(ld,q,p,1) | 4;
            5'b10001: ins={3'b0,c[4:2],c[12],c[6:5],3'b0,5'd2,3'd3,rd,7'h07};
            5'b10101: ins=st({3'b0,c[9:7],c[12:10],3'b0},rs,2,1) | 4;
`endif
            5'b00000: if (sp4!=0) ins={sp4,5'd2,3'd0,q,7'h13};
            5'b00010: ins={lw,p,3'd2,q,7'h03};
            5'b00011: ins={ld,p,3'd3,q,7'h03};
            5'b00110: ins=st(lw,q,p,0);
            5'b00111: ins=st(ld,q,p,1);
            5'b01000: ins={imm,rd,3'd0,rd,7'h13};
            5'b01001: if(rd!=0) ins={imm,rd,3'd0,rd,7'h1b};
            5'b01010: ins={imm,5'd0,3'd0,rd,7'h13};
            5'b01011: if(imm!=0) begin
                if(rd==2) ins={sp16,rd,3'd0,rd,7'h13};
                else ins={{8{c[12]}},imm,rd,7'h37};
            end
            5'b01100: case(c[11:10])
                0,1: ins={1'b0,c[10],4'b0,c[12],rs,p,3'd5,p,7'h13};
                2: ins={imm,p,3'd7,p,7'h13};
                3: case ({c[12],c[6:5]})
                    0: ins={7'h20,q,p,3'd0,p,7'h33};
                    1: ins={7'h00,q,p,3'd4,p,7'h33};
                    2: ins={7'h00,q,p,3'd6,p,7'h33};
                    3: ins={7'h00,q,p,3'd7,p,7'h33};
                    4: ins={7'h20,q,p,3'd0,p,7'h3b};
                    5: ins={7'h00,q,p,3'd0,p,7'h3b};
                    default: ins=0;
                endcase
            endcase
            5'b01101: ins={j[20],j[10:1],j[11],j[19:12],5'b0,7'h6f};
            5'b01110,5'b01111:
                ins={br[12],br[10:5],5'd0,p,2'd0,c[13],br[4:1],br[11],7'h63};
            5'b10000: ins={6'b0,c[12],rs,rd,3'd1,rd,7'h13};
            5'b10010: if(rd!=0) ins={4'b0,c[3:2],c[12],c[6:4],2'b0,5'd2,3'd2,rd,7'h03};
            5'b10011: if(rd!=0) ins={3'b0,c[4:2],c[12],c[6:5],3'b0,5'd2,3'd3,rd,7'h03};
            5'b10100: begin
                if(rs!=0) ins={7'b0,rs,c[12]?rd:5'd0,3'd0,rd,7'h33};
                else if(rd!=0) ins={12'b0,rd,3'd0,4'b0,c[12],7'h67};
                else if(c[12]) ins=32'h00100073;
            end
            5'b10110: ins=st({4'b0,c[8:7],c[12:9],2'b0},rs,2,0);
            5'b10111: ins=st({3'b0,c[9:7],c[12:10],3'b0},rs,2,1);
            default: ins=0;
        endcase
    end
endmodule
