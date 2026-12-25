module amo(input [4:0] op, input word_op, input [63:0] old, operand,
           output reg [63:0] result);
    wire [63:0] y = word_op ? {{32{operand[31]}},operand[31:0]} : operand;
    // Both word arguments are sign extended, preserving unsigned order too.
    always @* case (op)
        0: result = old + y;
        4: result = old ^ y;
        8: result = old | y;
        12: result = old & y;
        16: result = $signed(old) < $signed(y) ? old : y;
        20: result = $signed(old) > $signed(y) ? old : y;
        24: result = old < y ? old : y;
        28: result = old > y ? old : y;
        default: result = y;
    endcase
endmodule
