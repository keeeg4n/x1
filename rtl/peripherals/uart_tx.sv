module uart_tx #(parameter DIV=8)(
    input clk, reset, send, input [7:0] data,
    output tx, ready
);
    reg [9:0] frame;
    reg [3:0] left;
    reg [31:0] count;
    assign ready = left == 0;
    assign tx = frame[0];
    always @(posedge clk) begin
        if (reset) begin
            frame <= '1;
            left <= 0;
            count <= 0;
        end else if (ready) begin
            if (send) begin
                frame <= {1'b1,data,1'b0};
                count <= DIV-1;
                left <= 10;
            end
        end else if (count == 0) begin
            frame <= {1'b1,frame[9:1]};
            left <= left - 1;
            count <= DIV-1;
        end else count <= count - 1;
    end
endmodule
