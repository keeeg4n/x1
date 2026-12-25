// Machine and supervisor CSRs. Side effects are serialized at the MEM boundary.
module machine #(parameter PRIV=0, parameter EXT=0, parameter C=0, parameter [63:0] HART=0)(
    input clk, reset, timer_irq, input [63:0] time_value,
    input software_irq, external_irq, commit, enter_irq,
    input [31:0] ins,
    input [63:0] operand, epc,
    input [63:0] fetch_pa, input halfword, input [63:0] data_pa, ipte_addr, dpte_addr,
    output ipmp, dpmp,
    input retire, trap,
    input [4:0] code,
    input [63:0] tval,
    input [1:0] size,
    input store, load,
    output deny_fetch, deny_data,
    output pending, illegal,
    output [63:0] vector, resume_pc,
    output reg [63:0] value,
    output reg [1:0] mode,
    output [1:0] data_mode,
    output reg [63:0] satp, status, output wake,
    input fp_commit, input [4:0] fp_flags, output [2:0] frm
);
`ifdef X1_FP
    localparam FP=1;
`else
    localparam FP=0;
`endif
    localparam [63:0] FS=FP!=0 ? 64'h6000 : 0;
    localparam [63:0] S_MASK=64'hc0122|FS, M_MASK=64'h7e19aa|FS;
    reg [7:0] fcsr;
    assign frm=fcsr[7:5];
    wire [63:0] sd={&status[14:13],63'd0};
    reg [63:0] cycles, retired, mcause, scratch, mtval, mtvec, mepc;
    reg [63:0] scause, sscratch, stval, stvec, sepc;
    reg [63:0] mie, mideleg, medeleg, mip_sw;
    reg [2:0] inhibit, mcounteren, scounteren;
    wire [11:0] index = ins[31:20];
    wire [63:0] arg = ins[14] ? {59'b0,ins[19:15]} : operand;
    wire modify = ins[13:12] == 1 || ins[19:15] != 0;
    wire [63:0] updated = ins[13:12] == 1 ? arg :
                          ins[13:12] == 2 ? value | arg : value & ~arg;
    wire selected;
    wire [63:0] pmp_value;
    assign data_mode = mode==3 && status[17] ? status[12:11] : mode;
    wire csr_write = commit && modify && ins[13:12]!=0;
    generate if (PRIV != 0) begin: protection
        pmp bank(clk,reset,csr_write,index,updated,fetch_pa,data_pa,halfword,size,
                 ipte_addr,dpte_addr,ipmp,dpmp,
                 mode==3,data_mode==3,store,load,selected,pmp_value,deny_fetch,deny_data);
    end else begin: bare
        assign ipmp=0;
        assign dpmp=0;
        assign selected=0;
        assign pmp_value=0;
        assign deny_fetch=0;
        assign deny_data=0;
    end endgenerate
    wire [63:0] mip = mip_sw | {52'b0,external_irq,3'b0,timer_irq,3'b0,software_irq,3'b0};
    wire [63:0] active = mip & mie;
    wire [63:0] m_irq = (mode!=3 || status[3]) ? active & ~mideleg : 0;
    wire [63:0] s_irq = (mode==0 || (mode==1 && status[1])) ? active & mideleg : 0;
    wire [63:0] irq = |m_irq ? m_irq : s_irq;
    wire [4:0] irq_id = irq[11] ? 11 : irq[3] ? 3 : irq[7] ? 7 :
                        irq[9] ? 9 : irq[1] ? 1 : 5;
    assign pending = |irq;
    assign wake = |active;
    wire delegated = mode!=3 && (enter_irq ? !(|m_irq) : medeleg[{1'b0,code}]);
    wire [63:0] base = delegated ? stvec : mtvec;
    assign vector = {base[63:2],2'b0} + (enter_irq && base[0] ? {57'b0,irq_id,2'b0} : 0);
    wire [63:0] reason = enter_irq ? {1'b1,58'b0,irq_id} : {59'b0,code};
    wire [63:0] masked_pc = {updated[63:2],(C!=0) && updated[1],1'b0};
    wire sret = ins == 32'h10200073;
    assign resume_pc = sret ? sepc : mepc;
    // Counter slots exist but implement no optional performance events.
    wire zero_hpm = (index >= 12'hb03 && index <= 12'hb1f) ||
                    (index >= 12'h323 && index <= 12'h33f);
    reg unknown;
    wire [2:0] enable = mcounteren & (mode==0 ? scounteren : 3'b111);
    assign illegal = unknown || (modify && &index[11:10]) || index[9:8]>mode ||
        (mode!=3 && index[11:4]==8'hc0 && !(|(enable & (3'b1 << index[1:0])))) ||
        (mode==1 && index==12'h180 && status[20]);
    always @* begin
        unknown = 0;
        case (index)
            1,2,3: begin
                unknown=FP==0 || status[14:13]==0;
                value=index==1 ? {59'd0,fcsr[4:0]} : index==2 ? {61'd0,frm} : {56'd0,fcsr};
            end
            12'h10a,12'h30a: value = 0;
            12'h100: value = sd | (status & S_MASK) | 64'h200000000;
            12'h104: value = mie & mideleg;
            12'h105: value = stvec;
            12'h106: value = {61'b0,scounteren};
            12'h140: value = sscratch;
            12'h141: value = sepc;
            12'h142: value = scause;
            12'h143: value = stval;
            12'h144: value = mip & mideleg;
            12'h180: value = satp;
            12'h300: value = sd | status | (PRIV!=0 ? 64'ha00000000 : 0);
            12'h301: value = (EXT!=0 ? 64'h8000000000001101 : 64'h8000000000000100)
                          | (FP!=0 ? 64'h28 : 0) | (C!=0 ? 64'd4 : 0) | (PRIV!=0 ? 64'h140000 : 0);
            12'h302: value = medeleg;
            12'h303: value = mideleg;
            12'h304: value = mie;
            12'h305: value = mtvec;
            12'h306: value = {61'b0,mcounteren};
            12'h320: value = {61'b0,inhibit};
            12'h340: value = scratch;
            12'h341: value = mepc;
            12'h342: value = mcause;
            12'h343: value = mtval;
            12'h344: value = mip;
            12'hc01: value = time_value;
            12'hb00,12'hc00: value = cycles;
            12'hb02,12'hc02: value = retired;
            12'hf11,12'hf12,12'hf13,12'hf15: value = 0;
            12'hf14: value = HART;
            default: begin unknown = !selected && !zero_hpm; value = pmp_value; end
        endcase
    end
    always @(posedge clk) begin
        if (reset) begin
            fcsr <= 0;
            mode <= 3;
            status <= 64'h1800;
            mie <= 0;
            mip_sw <= 0;
            mideleg <= 0;
            medeleg <= 0;
            cycles <= 0;
            mtvec <= 0;
            mtval <= 0;
            retired <= 0;
            inhibit <= 0;
            mepc <= 0;
            scratch <= 0;
            mcause <= 0;
            sepc <= 0;
            sscratch <= 0;
            scause <= 0;
            stvec <= 0;
            stval <= 0;
            satp <= 0;
            scounteren <= 0;
            mcounteren <= 0;
        end else begin
            if(fp_commit) begin
                status[14:13]<=3;
                fcsr[4:0]<=fcsr[4:0] | fp_flags;
            end
            if (!inhibit[0]) cycles <= cycles + 1;
            if (retire && !inhibit[2]) retired <= retired + 1;
            if (enter_irq || trap) begin
                if (delegated) begin
                    sepc <= epc;
                    scause <= reason;
                    stval <= enter_irq ? 0 : tval;
                    status[8] <= mode[0];
                    status[5] <= status[1];
                    status[1] <= 0;
                    mode <= 1;
                end else begin
                    mepc <= epc;
                    mcause <= reason;
                    mtval <= enter_irq ? 0 : tval;
                    status[12:11] <= mode;
                    status[7] <= status[3];
                    status[3] <= 0;
                    mode <= 3;
                end
            end else if (commit && ins == 32'h30200073) begin
                mode <= status[12:11];
                if(status[12:11]!=3) status[17] <= 0;
                status[12:11] <= PRIV!=0 ? 0 : 3;
                status[3] <= status[7];
                status[7] <= 1;
            end else if (commit && sret) begin
                mode <= {1'b0,status[8]};
                status[8] <= 0;
                status[17] <= 0;
                status[1] <= status[5];
                status[5] <= 1;
            end else if (csr_write) begin
                case (index)
                    1: begin fcsr[4:0]<=updated[4:0]; status[14:13]<=3; end
                    2: begin fcsr[7:5]<=updated[2:0]; status[14:13]<=3; end
                    3: begin fcsr<=updated[7:0]; status[14:13]<=3; end
                    12'h100: status <= (status & ~S_MASK) | (updated & S_MASK);
                    12'h104: mie <= (mie & ~mideleg) | (updated & mideleg);
                    12'h105: stvec <= {updated[63:2],1'b0,updated[0]};
                    12'h106: scounteren <= updated[2:0];
                    12'h140: sscratch <= updated;
                    12'h141: sepc <= masked_pc;
                    12'h142: scause <= updated;
                    12'h143: stval <= updated;
                    12'h144: if(mideleg[1]) mip_sw[1] <= updated[1];
                    12'h180: if(updated[63:60]==0 || updated[63:60]==8)
                        satp <= {updated[63:44],8'b0,updated[35:0]};
                    12'h300: begin
                        status <= updated & M_MASK;
                        if(PRIV==0 || updated[12:11]==2) status[12:11] <= 3;
                    end
                    12'h302: medeleg <= updated & 64'hb3ff;
                    12'h303: mideleg <= updated & 64'h222;
                    12'h304: mie <= updated & 64'haaa;
                    12'h305: mtvec <= {updated[63:2],1'b0,updated[0]};
                    12'h306: mcounteren <= updated[2:0];
                    12'h320: inhibit <= updated[2:0] & 3'b101;
                    12'h343: mtval <= updated;
                    12'h344: mip_sw <= updated & 64'h222;
                    12'hb00: cycles <= updated;
                    12'hb02: retired <= updated;
                    12'h340: scratch <= updated;
                    12'h341: mepc <= masked_pc;
                    12'h342: mcause <= updated;
                    default: ;
                endcase
            end
        end
    end
endmodule
