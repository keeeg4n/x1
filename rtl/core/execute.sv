module execute(
    input [31:0] ins,
    input [63:0] pc, a, b,
    output reg [63:0] result, target,
    output reg write_rd, redirect, load, store,
    output reg [4:0] cause
);
    localparam OK = 31;
    wire [6:0] op = ins[6:0];
    wire [2:0] f = ins[14:12];
    wire [63:0] imm = {{52{ins[31]}},ins[31:20]};
    wire [63:0] upper = {{32{ins[31]}},ins[31:12],12'b0};
    wire [63:0] offset = {{52{ins[31]}},ins[31:25],ins[11:7]};
    wire [63:0] branch = {{51{ins[31]}},ins[31],ins[7],ins[30:25],ins[11:8],1'b0};
    wire [63:0] jump = {{43{ins[31]}},ins[31],ins[19:12],ins[20],ins[30:21],1'b0};
    wire [63:0] y = op[5] ? b : imm;
    wire word_op = op[3];
    wire [5:0] amount = {y[5] & !word_op,y[4:0]};
    wire [63:0] right_input = !word_op ? a :
        {{32{ins[30] & a[31]}},a[31:0]};
    wire [2:0] align_mask = (3'd1 << f[1:0]) - 1'b1;

    always @* begin
        result = 0;
        target = 0;
        write_rd = 1;
        redirect = 0;
        load = 0;
        store = 0;
        cause = OK;
        case (op)
            7'h37: result = upper;
            7'h17: result = pc + upper;
            7'h6f,7'h67: begin
                result = pc + 4;
                redirect = 1;
                target = op[3] ? pc + jump : (a + imm) & ~64'd1;
                if (!op[3] && f != 0) cause = 2;
            end
            7'h63: begin
                write_rd = 0;
                target = pc + branch;
                case (f)
                    0: redirect = a == b;
                    1: redirect = a != b;
                    4: redirect = $signed(a) < $signed(b);
                    5: redirect = $signed(a) >= $signed(b);
                    6: redirect = a < b;
                    7: redirect = a >= b;
                    default: cause = 2;
                endcase
            end
            7'h13,7'h33,7'h1b,7'h3b: begin
                if (op[5] && ins[31:25] != 0 &&
                    !(ins[31:25] == 7'h20 && (f == 0 || f == 5))) cause = 2;
                if (word_op && f != 0 && f != 1 && f != 5) cause = 2;
                if (!op[5] && (f == 1 || f == 5) &&
                    (ins[31] || |ins[29:26] || (word_op && ins[25]) ||
                     (f == 1 && ins[30]))) cause = 2;
                case (f)
                    0: result = op[5] && ins[30] ? a - b : a + y;
                    1: result = a << amount;
                    2: result = {63'b0,$signed(a) < $signed(y)};
                    3: result = {63'b0,a < y};
                    4: result = a ^ y;
                    5: if (ins[30]) result = $signed(right_input) >>> amount;
                       else result = right_input >> amount;
                    6: result = a | y;
                    7: result = a & y;
                endcase
                if (word_op) result = {{32{result[31]}},result[31:0]};
            end
            7'h03,7'h23: begin
                store = op[5];
                load = !store;
                write_rd = load;
                result = a + (store ? offset : imm);
                if (f == 7 || (store && f[2])) cause = 2;
                else if (|(result[2:0] & align_mask)) cause = store ? 6 : 4;
            end
            7'h0f: begin
                write_rd = 0;
                if (f != 0) cause = 2;
            end
            7'h73: if (f[1:0] != 0) result = a;
            else case (ins)
                32'h10500073: write_rd = 0;
                32'h30200073: write_rd = 0;
                32'h00000073: cause = 11;
                32'h00100073: cause = 3;
                default: cause = 2;
            endcase
            default: cause = 2;
        endcase
        if (redirect && |target[1:0] && cause == OK) cause = 0;
    end
endmodule
