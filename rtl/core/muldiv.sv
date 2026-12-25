// Combinational reference datapath. Magnitudes avoid signed overflow in DIV.
module muldiv(input [63:0] a,b, input [2:0] op, input word_op,
              output [63:0] result);
    wire signed [64:0] x = {op!=3 && a[63],a};
    wire signed [64:0] y = {op==1 && b[63],b};
    wire signed [129:0] product = x*y;
    wire neg_a = !op[0] && (word_op ? a[31] : a[63]);
    wire neg_b = !op[0] && (word_op ? b[31] : b[63]);
    wire [63:0] dividend = word_op ? {{32{neg_a}},a[31:0]} : a;
    wire [63:0] divisor = word_op ? {{32{neg_b}},b[31:0]} : b;
    wire [63:0] lhs = neg_a ? -dividend : dividend;
    wire [63:0] rhs = neg_b ? -divisor : divisor;
    wire [63:0] quotient = lhs / rhs;
    wire [63:0] remainder = lhs % rhs;
    reg [63:0] raw;
    always @* case (op)
        0: raw = product[63:0];
        1,2,3: raw = product[127:64];
        4,5: raw = rhs==0 ? '1 : neg_a!=neg_b ? -quotient : quotient;
        default: raw = rhs==0 ? dividend : neg_a ? -remainder : remainder;
    endcase
    assign result = word_op ? {{32{raw[31]}},raw[31:0]} : raw;
endmodule
