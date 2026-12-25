module x1_soc #(parameter DIV=8, ROM="build/boot.hex")(
    input clk, reset, rx,
    output tx, timer_irq, halted,
    output reg [63:0] gpio,
    output [4:0] cause,
    output [63:0] fault_pc, retired,
    output rvfi_valid,
    output [63:0] rvfi_pc_rdata, rvfi_rd_wdata,
    output [31:0] rvfi_insn,
    output [4:0] rvfi_rd_addr
);
    reg [63:0] rom[0:511];
    reg [63:0] ram[0:2047];
    initial $readmemh(ROM,rom);
    wire [63:0] pc, addr, wdata;
    wire [63:0] fetch = rom[pc[11:3]];
    wire [31:0] instruction = pc[2] ? fetch[63:32] : fetch[31:0];
    wire fetch_error = pc >= 4096;
    wire [7:0] sel;
    wire request, we, ready;
    reg [63:0] ticks, compare;
    assign timer_irq = ticks >= compare;
    wire code_read = addr < 4096 && !we;
    wire memory = addr[63:14] == 50'd4;
    wire uart = addr == 64'h10000000 && we && sel == 1;
    wire [7:0] received, status;
    wire rx_read = addr == 64'h10000000 && !we && sel == 1 && status[2];
    wire status_read = addr == 64'h10000001 && !we && sel == 2;
    wire timer_read = addr == 64'h10000008 && !we && &sel;
    wire pins = addr == 64'h10000010 && &sel;
    wire cmp = addr == 64'h10000018 && &sel;
    wire err = request && !(code_read || memory || uart || rx_read || status_read || timer_read || pins || cmp);
    wire ack = request && !err && (!uart || ready);
    wire [63:0] rdata = rx_read || status_read ? {48'b0,status,received} :
                        code_read ? rom[addr[11:3]] :
                        memory ? ram[addr[13:3]] :
                        timer_read ? ticks : pins ? gpio : compare;

    wire [63:0] ipte_addr, dpte_addr;
    core cpu(.fetch_wait(1'b0),.invalidate(1'b0),.snoop(64'd0),.fetch_valid(),.lock_read(),.sleeping(),.time_value(ticks),.software_irq(1'b0),.external_irq(1'b0),.ipte(64'd0),.dpte(64'd0),.ipte_err(1'b1),.dpte_err(1'b1),.*);
    uart #(.DIV(DIV)) serial(clk,reset,rx,ack && uart,ack && rx_read,
                             wdata[7:0],tx,ready,received,status);
    integer i;
    always @(posedge clk) begin
        if (reset) begin
            ticks <= 0;
            compare <= '1;
            gpio <= 0;
        end else begin
            ticks <= ticks + 1;
            if (ack && we) begin
                if (pins) gpio <= wdata;
                if (cmp) compare <= wdata;
                if (memory)
                    for (i=0;i<8;i=i+1)
                        if (sel[i]) ram[addr[13:3]][8*i+:8] <= wdata[8*i+:8];
            end
        end
    end
endmodule
