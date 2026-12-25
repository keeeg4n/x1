// RV64 CLINT and polling 8250 subset. All side effects require an accepted beat.
module devices #(parameter HARTS=1, DIV=8)(
    input clk, reset, rx,
    output tx,
    input valid, we,
    input [63:0] addr, wdata,
    input [7:0] sel,
    output reg [63:0] rdata,
    output ready, error,
    output reg [63:0] ticks,
    output [HARTS-1:0] timer_irq, software_irq
);
    localparam [63:0] MSIP='h2000000, CMP='h2004000, TIME='h200bff8, UART='h10000000;
    wire [63:0] word_addr={addr[63:3],3'b0};
    wire serial=word_addr==UART;
    wire time_sel=word_addr==TIME;
    wire ipi=addr>=MSIP && addr<MSIP+4*HARTS;
    wire cmp=addr>=CMP && addr<CMP+8*HARTS;
    wire [2:0] port=addr[2:0];
    wire [5:0] shift={port,3'b0};
    wire [7:0] data=wdata[shift+:8];
    reg [7:0] ier,lcr,mcr,scratch,dll,dlh;
    wire [7:0] received,status;
    wire space;
    wire fifo=serial && port==0 && !lcr[7];
    assign error=valid && (!(serial || time_sel || ipi || cmp) ||
        (serial && sel!=(8'b1<<port)));
    assign ready=valid && !error && !(fifo && we && !space);
    wire write=ready && we;
    uart #(.DIV(DIV)) console(clk,reset,rx,write && fifo,
        ready && !we && fifo,data,tx,space,received,status);
    reg [7:0] byte_read;
    always @* case(port)
        0: byte_read=lcr[7] ? dll : (status[2] ? received : 0);
        1: byte_read=lcr[7] ? dlh : ier;
        2: byte_read=status[2] && ier[0] ? 8'hc4 : 8'hc1;
        3: byte_read=lcr;
        4: byte_read=mcr;
        5: byte_read={1'b0,status[0],space,3'b0,status[3],status[2]};
        6: byte_read=8'hb0;
        7: byte_read=scratch;
    endcase
    reg [63:0] compare[0:HARTS-1];
    reg [HARTS-1:0] msip;
    assign software_irq=msip;
    genvar h;
    generate for(h=0;h<HARTS;h=h+1) begin: timers
        assign timer_irq[h]=ticks>=compare[h];
        integer j;
        always @(posedge clk) begin
            if(reset) begin
                compare[h]<='1;
                msip[h]<=0;
            end else if(write) begin
                if(word_addr==MSIP+(h/2)*8 && sel[(h%2)*4])
                    msip[h]<=wdata[(h%2)*32];
                if(word_addr==CMP+h*8)
                    for(j=0;j<8;j=j+1) if(sel[j]) compare[h][8*j+:8]<=wdata[8*j+:8];
            end
        end
    end endgenerate
    integer i;
    always @* begin
        rdata=0;
        if(time_sel) rdata=ticks;
        if(serial) rdata[shift+:8]=byte_read;
        for(i=0;i<HARTS;i=i+1) begin
            if(word_addr==CMP+8*i) rdata=compare[i];
            if(word_addr==MSIP+(64'(i)/2)*8) rdata[(i%2)*32]=msip[i];
        end
    end
    integer k;
    always @(posedge clk) begin
        if(reset) begin
            ticks<=0;
            ier<=0; lcr<=0; mcr<=0; scratch<=0; dll<=1; dlh<=0;
        end else begin
            if(write && time_sel) begin
                for(k=0;k<8;k=k+1) if(sel[k]) ticks[8*k+:8]<=wdata[8*k+:8];
            end else ticks<=ticks+1;
            if(write && serial) case(port)
                0: if(lcr[7]) dll<=data;
                1: if(lcr[7]) dlh<=data; else ier<=data;
                3: lcr<=data;
                4: mcr<=data;
                7: scratch<=data;
                default: ;
            endcase
        end
    end
endmodule
