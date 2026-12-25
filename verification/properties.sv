module properties(input [31:0] ins, input [63:0] pc,a,b, output violation);
    wire [63:0] result,target;
    wire write_rd,redirect,load,store;
    wire [4:0] cause;
    execute dut(.*);
    wire word_result = ins[6:0] == 7'h1b || ins[6:0] == 7'h3b;
    wire [2:0] mask = ins[13:12] == 3 ? 7 : ins[13:12] == 2 ? 3 :
                      ins[13:12] == 1 ? 1 : 0;
    assign violation = cause == 31 && (
        (load && store) || (store && write_rd) || (load && !write_rd) ||
        ((load || store) && |(mask & result[2:0])) ||
        (redirect && |target[1:0]) ||
        (word_result && result[63:32] != {32{result[31]}}) ||
        (ins[6:0] == 7'h67 && result != pc + 4));
endmodule
