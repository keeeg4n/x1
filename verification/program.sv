module program_test;
    reg clk=0, reset=1;
    always #5 clk=!clk;
    wire halted, timer_irq, tx;
    wire [4:0] cause;
    wire [63:0] gpio, fault_pc;
    x1_soc #(.ROM("build/program.hex")) dut(
        .tx(tx),.rx(tx),.clk(clk),.reset(reset),.halted(halted),.timer_irq(timer_irq),
        .cause(cause),.gpio(gpio),.fault_pc(fault_pc));
    integer n;
    initial begin
        repeat(3) @(negedge clk);
        reset=0;
        for(n=0;n<1000 && !halted;n++) @(negedge clk);
        if (halted !== 1 || gpio !== 1 || cause !== 3 || timer_irq !== 0)
            $fatal(1,"pc=%h cause=%d gpio=%h",fault_pc,cause,gpio);
        $display("PASS in %d clocks",n);
        $finish;
    end
endmodule
