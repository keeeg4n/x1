module boot;
    reg clk=0, reset=1;
    always #5 clk = !clk;
    wire tx, timer_irq, halted, rvfi_valid;
    wire [63:0] gpio, retired, fault_pc, rvfi_pc_rdata, rvfi_rd_wdata;
    wire [4:0] cause, rvfi_rd_addr;
    wire [31:0] rvfi_insn;
    x1_soc soc(.rx(1'b1),.*);
    integer fd, i, cycles=0, commits=0, stores=0;
    reg [7:0] ch;
    initial begin
        fd = $fopen("build/uart.txt","w");
        repeat(3) @(negedge clk);
        reset = 0;
        while (!halted && cycles<50000) begin
            @(negedge clk);
            cycles++;
            if (rvfi_valid) begin
                if (!commits && rvfi_pc_rdata !== 0) $fatal(1,"reset PC");
                if (rvfi_insn[6:0] == 7'h23) stores++;
                commits++;
            end
        end
        $fclose(fd);
        $display("cycles=%0d instructions=%0d stores=%0d",cycles,retired,stores);
        if (halted !== 1 || cause !== 3 || gpio !== 81 || timer_irq !== 1 ||
            retired !== commits || commits < 100 || stores < 32 ||
            soc.ram[15] !== 64'hdeadbeef01234568 || soc.cpu.regs[0] !== 0)
            $fatal(1,"boot failed pc=%h cause=%d gpio=%h",fault_pc,cause,gpio);
        $finish;
    end
    initial forever begin
        @(negedge tx);
        repeat(4) @(posedge clk);
        if (tx !== 0) $fatal(1,"start");
        for (i=0;i<8;i++) begin
            repeat(8) @(posedge clk);
            ch[i]=tx;
        end
        repeat(8) @(posedge clk);
        if (tx !== 1) $fatal(1,"stop");
        $fwrite(fd,"%c",ch);
        $write("%c",ch);
    end
endmodule
