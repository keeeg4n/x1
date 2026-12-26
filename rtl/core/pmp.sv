// 16 regions, 48-bit physical addresses, four-byte granularity.
module pmp(
    input clk, reset, write,
    input [11:0] index,
    input [63:0] updated, pc, address,
    input halfword,
    input [1:0] size,
    input [63:0] ipte_addr, dpte_addr,
    output ipmp, dpmp,
    input machine_fetch, machine_data, store, load,
    output selected,
    output reg [63:0] value,
    output deny_fetch, deny_data
);
    reg [7:0] cfg[0:15];
    reg [45:0] region[0:15];
    wire addr_reg = index[11:4] == 8'h3b;
    wire config_reg = index == 12'h3a0 || index == 12'h3a2;
    assign selected = addr_reg || config_reg;
    integer j;
    always @* begin
        value = 0;
        if (addr_reg) value = {18'b0,region[index[3:0]]};
        if (config_reg)
            for (j=0;j<8;j=j+1) value[8*j+:8] = cfg[{index[1],j[2:0]}];
    end
    wire [127:0] cfg_bits;
    wire [735:0] addr_bits;
    genvar g;
    generate for (g=0;g<16;g=g+1) begin: entry
        assign cfg_bits[8*g+:8]=cfg[g];
        assign addr_bits[46*g+:46]=region[g];
        wire freeze;
        if (g==15) assign freeze = 0;
        else assign freeze = cfg[g+1][7] && cfg[g+1][4:3]==1;
        wire [7:0] field = updated[8*(g%8)+:8];
        always @(posedge clk) begin
            if (reset) begin
                cfg[g] <= 0;
                region[g] <= 0;
            end else if (write && !cfg[g][7]) begin
                if (addr_reg && index[3:0]==g && !freeze) region[g]<=updated[45:0];
                if (config_reg && index[1]==(g>=8))
                    cfg[g] <= {field[7],2'b0,field[4:2],field[1]&field[0],field[0]};
            end
        end
    end endgenerate

    function automatic denied(input [63:0] first, input [2:0] span,
                              input privileged, input [2:0] permissions,
                              input [127:0] rules, input [735:0] bounds);
        integer i;
        reg [63:0] last,lo,hi,mask,base,previous;
        reg [15:0] match_bits, rejects, winner;
        begin
            last = first + {61'b0,span};

            previous = 0;
            for (i=15;i>=0;i=i-1) begin
                base = {16'b0,bounds[46*i+:46],2'b0};
                if (i>0) previous = {16'b0,bounds[46*(i-1)+:46],2'b0};
                else previous = 0;
                mask = (base ^ (base + 4)) | 3;
                case (rules[8*i+3+:2])
                    1: begin lo=previous; hi=base; end
                    2: begin lo=base; hi=base+4; end
                    3: begin lo=base & ~mask; hi=(base | mask)+1; end
                    default: begin lo=0; hi=0; end
                endcase
                // Lower numbered regions override any later match.
                match_bits[i] = lo<hi && first<hi && last>=lo;
                rejects[i] = first<lo || last>=hi ||
                        ((!privileged || rules[8*i+7]) && (permissions & ~rules[8*i+:3])!=0);
            end
            // Select the lowest matching rule in parallel with permissions.
            winner = match_bits & (~match_bits + 16'd1);
            denied = (|(winner & rejects)) || (!privileged && !(|match_bits));
            if (|first[63:48] || |last[63:48]) denied=1;
        end
    endfunction
    assign ipmp = denied(ipte_addr,7,0,3'b001,cfg_bits,addr_bits);
    assign dpmp = denied(dpte_addr,7,0,3'b001,cfg_bits,addr_bits);
    assign deny_fetch = denied(pc,halfword ? 3'd1 : 3'd3, machine_fetch,3'b100,cfg_bits,addr_bits);
    assign deny_data = denied(address,(3'd1<<size)-1'b1,machine_data,{1'b0,store,load},cfg_bits,addr_bits);
endmodule
