// One blocking walker per port. PTE read is combinational while walk is high.
// A/D management uses software faults (Svade). Cache final 4 KiB translations
// even for superpages, so a single tag format suffices.
module sv39 #(parameter FETCH=0)(
    input clk, reset, flush, valid,
    input [63:0] va, satp,
    input [1:0] mode,
    input store, load, sum, mxr,
    output walk,
    output [63:0] pte_addr,
    input [63:0] pte,
    input pte_error,
    output ready, page_fault, access_fault,
    output [63:0] pa
);
    reg [7:0] present;
    reg [39:0] tags[0:7];
    reg [35:0] pages[0:7];
    reg [7:0] flags[0:7];
    wire [2:0] slot = va[14:12];
    wire [42:0] tag = {satp[59:44],va[38:12]};
    wire hit = present[slot] && tags[slot]==tag[42:3]; // slot already selects VPN[2:0]
    wire translate = valid && mode!=3 && satp[63:60]==8;
    wire canonical = va[63:39]=={25{va[38]}};
    reg [1:0] depth;
    reg [35:0] table_ppn;
    reg [42:0] walking;
    wire [1:0] level = depth!=0 && tag==walking ? depth : 0;
    wire [8:0] vpn = level==0 ? va[38:30] : level==1 ? va[29:21] : va[20:12];
    assign walk = translate && canonical && !hit;
    assign pte_addr = {16'b0,level==0 ? satp[35:0] : table_ppn,vpn,3'b0};
    wire leaf = pte[1] || pte[3];
    wire invalid = !pte[0] || (pte[2] && !pte[1]) || |pte[63:54] ||
        (!leaf && (level==2 || pte[7] || pte[6] || pte[4])) ||
        (leaf && ((level==0 && |pte[27:10]) || (level==1 && |pte[18:10])));
    wire [35:0] ppn = level==0 ? {pte[45:28],va[29:12]} :
                      level==1 ? {pte[45:19],va[20:12]} : pte[45:10];
    wire [7:0] f = hit ? flags[slot] : pte[7:0];
    wire denied = !f[6] || (mode==0 && !f[4]) ||
        (mode==1 && f[4] && (FETCH!=0 || !sum)) ||
        (FETCH!=0 && !f[3]) || (store && (!f[7] || !f[2])) ||
        (load && !f[1] && !(mxr && f[3]));
    assign access_fault = walk && (pte_error || (!invalid && |pte[53:46]));
    assign page_fault = translate && !access_fault &&
        (!canonical || (!hit && invalid) || ((hit || leaf) && denied));
    assign ready = !walk || access_fault || invalid || leaf;
    assign pa = translate ? {16'b0,hit ? pages[slot] : ppn,va[11:0]} : va;

    always @(posedge clk) begin
        if(reset || flush) begin
            present <= 0;
            depth <= 0;
        end else if (walk && !ready) begin
            walking <= tag;
            table_ppn <= pte[45:10];
            depth <= level + 1;
        end else begin
            depth <= 0;
            if(walk && !access_fault && !page_fault) begin
                present[slot] <= 1;
                tags[slot] <= tag[42:3];
                flags[slot] <= pte[7:0];
                pages[slot] <= ppn;
            end
        end
    end
endmodule
