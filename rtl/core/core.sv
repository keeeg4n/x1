module core #(parameter [63:0] RESET_PC=0, parameter PRIV=0, parameter EXT=0, parameter C=0,
              parameter SERVER=0, parameter [63:0] HART=0)(
    input fetch_wait, invalidate,
    input [63:0] snoop,
    output fetch_valid, lock_read,
    output reg sleeping,
    input clk, reset, timer_irq,
    input [63:0] time_value,
    input software_irq, external_irq,
    output [63:0] pc,
    output [63:0] ipte_addr, dpte_addr,
    input [63:0] ipte, dpte,
    input ipte_err, dpte_err,
    input [31:0] instruction,
    input fetch_error,
    output request, output we,
    output [63:0] addr,
    output [63:0] wdata,
    output [7:0] sel,
    input [63:0] rdata,
    input ack, err,
    output reg halted,
    output reg [4:0] cause,
    output reg [63:0] fault_pc, retired,
    output reg rvfi_valid,
    output reg [63:0] rvfi_pc_rdata, rvfi_rd_wdata,
    output reg [31:0] rvfi_insn,
    output reg [4:0] rvfi_rd_addr
);
    reg [63:0] vpc, ea;
    reg dpage, xpage, split, dsplit, xsplit, msplit;
    reg [15:0] low_half;
    wire [31:0] fetched = split ? {instruction[15:0],low_half} : instruction;
    reg [63:0] regs[0:31];
    reg dv, xv, mv, wv, dfault, xfault;
    reg [31:0] di, xi, mi, wi, draw, xraw, mraw;
    wire [31:0] expanded;
    wire short_insn = C!=0 && fetched[1:0]!=3;
    decompress expand(fetched[15:0],expanded);
    wire short_x = C!=0 && xraw[1:0]!=3;
    wire link_x = xi[6:0]==7'h6f || xi[6:0]==7'h67;
    wire fence_i = EXT!=0 && xi[6:0]==7'h0f && xi[14:12]==1;
    reg [63:0] dp, xp, mp, wp, xa, xb, mb, wd;
    reg [4:0] md, rd_w, exception;
    reg mload, mstore, reserved, write_phase;
    reg [63:0] reservation, original;
    reg reserved_width;
    wire server=SERVER!=0;
    wire atomic_x = EXT!=0 && xi[6:0]==7'h2f;
    wire atomic = EXT!=0 && mi[6:0]==7'h2f;
    wire lr = atomic && mi[31:27]==2;
    wire sc = atomic && mi[31:27]==3;
    wire rmw = atomic && !lr && !sc;
    assign lock_read=rmw && !write_phase;
    wire sc_failed = sc && !(reserved && reservation==addr && reserved_width==mi[12]);
    assign we = mstore && (!rmw || write_phase);
    wire [63:0] modified;
    amo operation(mi[31:27],!mi[12],original,mb,modified);
    wire [4:0] fun = xi[31:27];
    wire legal_amo = xi[14:13]==1 && (fun[1:0]==0 || fun==1 || fun==3 ||
                                        (fun==2 && xi[24:20]==0));
    wire [4:0] s = di[19:15], t = di[24:20];
    wire [4:0] xs = xi[19:15], xt = xi[24:20];
    wire [4:0] dest = xi[11:7];
    wire [63:0] a = mv && md != 0 && md == xs ? ea :
                    wv && rd_w != 0 && rd_w == xs ? wd : xa;
    wire [63:0] b = mv && md != 0 && md == xt ? ea :
                    wv && rd_w != 0 && rd_w == xt ? wd : xb;
    wire [63:0] result, target, alu_result, md_result;
    reg [63:0] bad_target;
    wire write_rd, redirect, load, store;
    wire [4:0] xcause;
    reg multiply_divide;
    wire decode_m=EXT!=0 && di[31:25]==7'd1 &&
        (di[6:0]==7'h33 || (di[6:0]==7'h3b && (di[14] || di[14:12]==0)));
    wire md_hold;
    function automatic is_fp(input [6:0] op);
`ifdef X1_FP
        is_fp=op==7'h07 || op==7'h27 || op==7'h53 || (op & 7'h73)==7'h43;
`else
        is_fp=0;
`endif
    endfunction
    wire fp_x=is_fp(xi[6:0]), fp_m=is_fp(mi[6:0]);
    wire fp_mem=fp_x && !xi[6];
    wire fp_int=fp_x && xi[6:0]==7'h53 && (fun==20 || fun==24 || fun==28);
    wire [31:0] exec_ins=fp_mem ? (xi & ~32'd4) : xi;
    wire [63:0] fp_store,fp_result;
    wire [4:0] fp_flags;
    wire [2:0] frm;
    wire fp_wait,fp_legal,fp_commit;
    assign result = fp_x && !fp_mem ? a : short_x && link_x ? xp+2 : atomic_x ? a : multiply_divide ? md_result : alu_result;
    execute alu(exec_ins,xp,a,b,alu_result,target,write_rd,redirect,load,store,xcause);
    wire system_x = xi[6:0] == 7'h73;
    wire hazard = xv && (fp_int || atomic_x || load || system_x) && dest != 0 && dv && (s == dest || t == dest);

    wire csr = mi[6:0] == 7'h73 && |mi[13:12];
    wire [1:0] mode, data_mode;
    wire [63:0] satp, status;
    wire sret = PRIV!=0 && mi==32'h10200073;
    wire mret = mi==32'h30200073 || sret;
    wire sfence = PRIV!=0 && (mi & 32'hfe007fff)==32'h12000073;
    wire protection_csr = mi[31:24]==8'h3a || mi[31:24]==8'h3b;
    wire wfi = server && mi==32'h10500073;
    wire wake;
    wire serialize = mv && (wfi || sfence || (csr && (mi[31:20]==12'h180 || protection_csr)));
    wire iready, dready, ipage, dpf, iaf, daf;
    wire iwalk, dwalk, ipmp, dpmp;
    wire [63:0] fetch_va = split ? vpc+2 : vpc;
    generate if (PRIV!=0) begin: translation
        sv39 #(.FETCH(1)) itlb(clk,reset,serialize,1'b1,fetch_va,satp,mode,
            1'b0,1'b0,status[18],status[19],iwalk,ipte_addr,ipte,ipte_err || ipmp,
            iready,ipage,iaf,pc);
        sv39 dtlb(clk,reset,serialize,mv && (mstore || mload) && exception==31,
            ea,satp,data_mode,mstore,mload,status[18],status[19],
            dwalk,dpte_addr,dpte,dpte_err || dpmp,dready,dpf,daf,addr);
    end else begin: identity
        assign pc=fetch_va;
        assign addr=ea;
        assign ipte_addr=0;
        assign dpte_addr=0;
        assign iready=1;
        assign dready=1;
        assign ipage=0;
        assign dpf=0;
        assign iaf=0;
        assign daf=0;
    end endgenerate
    wire bad_sys = (mret && !sret && mode!=3) ||
                   (sret && (mode==0 || (mode==1 && status[22]))) ||
                   (sfence && (mode==0 || (mode==1 && status[20]))) ||
                   (mi==32'h10500073 && (mode==0 || (mode==1 && status[21])));
    wire [4:0] effective = fp_m && (!fp_legal || status[14:13]==0) ? 2 : bad_sys ? 2 :
        exception==11 ? (5'd8+{3'b0,mode}) :
        (sret || sfence) && exception==2 ? 31 : exception;
    wire pending, illegal, deny_fetch, deny_data, waiting;
    wire [63:0] vector, resume_pc, csr_value;
    reg held;
    wire [4:0] fault = effective != 31 ? effective :
                       !dready ? 31 : dpf ? (mstore ? 15 : 13) : daf ? (mstore ? 7 : 5) :
                       (deny_data || (atomic && addr < 64'h80000000 && addr[63:14]!=4)) &&
                       (mstore || mload) ? (mstore ? 7 : 5) : csr && illegal ? 2 : 31;
    // Once a transfer starts it must finish before interrupt recognition.
    wire enter_irq = mv && pending && !held && !halted && fault == 31;
    wire commit = mv && !halted && !enter_irq && fault == 31 && (csr || mret);
    wire trap = mv && !halted && (fault != 31 || (request && err));
    wire [4:0] code = fault != 31 ? fault : (mstore ? 7 : 5);
    wire [63:0] tval = code == 0 ? bad_target : code == 1 || code == 12 ? mp + (msplit ? 2 : 0) :
                       code == 3 ? mp :
                       code == 2 ? {32'b0,mraw} : code >= 8 && code <= 11 ? 0 : ea;
    machine #(.HART(HART),.PRIV(PRIV),.EXT(EXT),.C(C)) csrs(clk,reset,timer_irq,time_value,software_irq,external_irq,commit,enter_irq,mi,ea,mp,
                 pc,split || short_insn || (vpc[11:0]==12'hffe || (server && vpc[5:0]==62)),addr,ipte_addr,dpte_addr,ipmp,dpmp,
                 mv && !trap && !enter_irq && !waiting && !halted,
                 PRIV != 0 && trap,code,tval,
                 mi[13:12],mstore,mload,deny_fetch,deny_data,pending,illegal,vector,resume_pc,csr_value,mode,data_mode,satp,status,wake,fp_commit,fp_flags,frm);
    assign fetch_valid=iready && !ipage && !iaf && !sleeping && !reset && !halted;
    assign request = dready && !sc_failed && !enter_irq && mv && (we || mload) && fault == 31 && !halted && !reset;
    assign waiting = (mv && fp_m && fp_wait) || !dready || (request && !err && (!ack || (rmw && !write_phase)));
    wire [5:0] shift = {addr[2:0],3'b0};
    assign wdata = (fp_m ? fp_store : rmw ? modified : mb) << shift;
    wire [7:0] mask = 8'hff >> (8 - (1 << mi[13:12]));
    assign sel = mask << addr[2:0];
    wire [63:0] raw = rdata >> shift;
    reg [63:0] data;
    always @* case (mi[14:12])
        0: data = {{56{raw[7]}},raw[7:0]};
        1: data = {{48{raw[15]}},raw[15:0]};
        2: data = {{32{raw[31]}},raw[31:0]};
        4: data = {56'b0,raw[7:0]};
        5: data = {48'b0,raw[15:0]};
        6: data = {32'b0,raw[31:0]};
        default: data = raw;
    endcase

    wire fp_issue=mv && fp_m && !enter_irq && !trap && !halted && !reset;
    assign fp_commit=fp_issue && !waiting;
`ifdef X1_FP
    fpu floating(clk,reset,fp_issue,fp_commit,mi,frm,ea,raw,fp_store,fp_result,
        fp_flags,fp_wait,fp_legal);
`else
    assign fp_store=0;
    assign fp_result=0;
    assign fp_flags=0;
    assign fp_wait=0;
    assign fp_legal=0;
`endif

    generate if (EXT!=0) begin: arithmetic
        wire busy,ready;
        wire kill=trap || enter_irq || (mv && mret) || serialize;
        wire active=xv && multiply_divide;
        assign md_hold=active && !ready;
        muldiv md_unit(clk,reset,kill,active && !waiting && !busy,
            active && !waiting,a,b,xi[14:12],xi[3],busy,ready,md_result);
    end else begin: no_arithmetic
        assign md_result=0;
        assign md_hold=0;
    end endgenerate

    integer i;
    always @(posedge clk) begin
        rvfi_valid <= 0;
        if (reset) begin
            sleeping <= 0;
            held <= 0;
            reserved <= 0;
            write_phase <= 0;
            vpc <= RESET_PC;
            split <= 0;
            dv <= 0;
            xv <= 0;
            mv <= 0;
            wv <= 0;
            halted <= 0;
            retired <= 0;
            cause <= 31;
            fault_pc <= 0;
            for (i=0;i<32;i=i+1) regs[i] <= 0;
        end else if (!halted) begin
            held <= waiting;
            if (sleeping && wake) sleeping<=0;
            if (trap || enter_irq || (mv && sc && !waiting) || (ack && request && we) ||
                (server && invalidate && ((reserved && reservation[63:6]==snoop[63:6]) ||
                 (request && lr && addr[63:6]==snoop[63:6]))))
                reserved <= 0;
            else if (ack && request && lr) begin
                reserved <= 1;
                reservation <= addr;
                reserved_width <= mi[12];
            end
            if (trap || !waiting) write_phase <= 0;
            else if (ack && request && rmw) begin
                original <= data;
                write_phase <= 1;
            end
            if (wv) begin
                if (rd_w != 0) regs[rd_w] <= wd;
                retired <= retired + 1;
                rvfi_valid <= 1;
                rvfi_pc_rdata <= wp;
                rvfi_insn <= wi;
                rvfi_rd_addr <= rd_w;
                rvfi_rd_wdata <= rd_w == 0 ? 0 : wd;
            end
            wv <= 0;
            if (trap && PRIV == 0) begin
                halted <= 1;
                fault_pc <= mp;
                cause <= code;
            end else if (trap || enter_irq || (mv && mret) || serialize) begin
                if(wfi && !trap && !enter_irq && !wake) sleeping<=1;
                vpc <= trap || enter_irq ? vector : serialize ? mp+4 : resume_pc;
                split <= 0;
                dv <= 0;
                xv <= 0;
                mv <= 0;
                wv <= !enter_irq && !trap;
                wp <= mp;
                wi <= mraw;
                rd_w <= serialize ? md : 0;
                wd <= csr_value;
            end else if (waiting) begin
                // Preserve operands forwarded by the draining WB stage.
                xa <= a;
                xb <= b;
            end else begin
                wv <= mv;
                wp <= mp;
                wi <= mraw;
                rd_w <= md;
                wd <= fp_m ? fp_result : sc ? {63'b0,sc_failed} : rmw ? original :
                      mload ? data : csr ? csr_value : ea;

                if (md_hold) begin
                    // Drain the older MEM slot once. EX operands were latched at issue.
                    mv <= 0;
                end else begin
                    mv <= xv;
                    mp <= xp;
                    mi <= xi;
                    mraw <= xraw;
                    ea <= result;
                    msplit <= xsplit;
                    bad_target <= target;
                    mb <= b;
                    md <= (fp_x ? fp_int : write_rd) ? dest : 0;
                    mload <= load || (atomic_x && fun!=3);
                    mstore <= store || (atomic_x && fun!=2);
                    exception <= xpage ? 12 : xfault ? 1 :
                        atomic_x ? (!legal_amo ? 2 : (|a[1:0] || (xi[12] && a[2])) ?
                                     (fun==2 ? 4 : 6) : 31) :
                        (fp_x && !fp_mem) || multiply_divide || fence_i || (C!=0 && xcause==0 && !target[0]) ? 31 : xcause;

                    if (xv && (redirect || fence_i)) begin
                        split <= 0;
                        vpc <= fence_i ? xp+4 : target;
                        dv <= 0;
                        xv <= 0;
                    end else if (hazard) begin
                        xv <= 0;
                    end else begin
                        xv <= dv;
                        xi <= di;
                        multiply_divide <= decode_m;
                        xraw <= draw;
                        xp <= dp;
                        xfault <= dfault;
                        xa <= wv && rd_w != 0 && rd_w == s ? wd : regs[s];
                        xb <= wv && rd_w != 0 && rd_w == t ? wd : regs[t];
                        xpage <= dpage;
                        xsplit <= dsplit;
                        dv <= 0;
                        if (iready && !sleeping && !(server && fetch_wait && !ipage && !iaf)) begin
                            if (!split && (vpc[11:0]==12'hffe || (server && vpc[5:0]==62)) && !short_insn &&
                                !ipage && !iaf && !fetch_error && !deny_fetch) begin
                                low_half <= instruction[15:0];
                                split <= 1;
                            end else begin
                                split <= 0;
                                dv <= 1;
                                di <= short_insn ? expanded : fetched;
                                draw <= short_insn ? {16'b0,fetched[15:0]} : fetched;
                                dp <= vpc;
                                dsplit <= split;
                                dpage <= ipage;
                                dfault <= fetch_error || iaf || deny_fetch;
                                vpc <= vpc + (short_insn ? 2 : 4);
                            end
                        end
                    end
                end
            end
        end
    end
endmodule
