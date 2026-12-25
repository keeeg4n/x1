module faults;
    reg clk=0,reset=1;
    always #5 clk=!clk;
    wire halted;
    wire [4:0] cause;
    wire [63:0] fault_pc, retired, gpio;
    x1_soc dut(.rx(1'b1),.clk(clk),.reset(reset),.halted(halted),.cause(cause),
               .fault_pc(fault_pc),.retired(retired),.gpio(gpio));
    task check(input [31:0] inst,input [4:0] expected);
        begin
            reset=1;
            repeat(2) @(negedge clk);
            // Older LUI must retire. Younger GPIO store must never commit.
            dut.rom[0]={inst,32'h100000b7};
            dut.rom[1]={32'h00100073,32'h0010b823};
            reset=0;
            repeat(16) @(negedge clk);
            if (halted !== 1 || fault_pc !== 4 || retired !== 1 ||
                cause !== expected || gpio !== 0 || dut.cpu.regs[1] !== 64'h10000000)
                $fatal(1,"inst=%h cause=%d pc=%h",inst,cause,fault_pc);
        end
    endtask
    initial begin
        check(32'hffffffff,2);
        check(32'h0200109b,2); // SLLIW shamt 32
        check(32'h00000073,11);
        check(32'h002000ef,0);
        check(32'h00203083,4);
        check(32'h001030a3,6);
        check(32'h0000b083,5); // invalid 64-bit UART read
        check(32'h00103023,7); // write ROM
        check(32'hfff020f3,2);
        check(32'hc00090f3,2);
        $display("PASS precise faults and repeated reset");
        $finish;
    end
endmodule
