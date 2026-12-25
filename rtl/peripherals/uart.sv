// Four entries, no fall-through. A simultaneous pop frees space for push.
module byte_fifo(
    input clk, reset, push, pop,
    input [7:0] in_byte,
    output [7:0] out_byte,
    output full, valid
);
    reg [7:0] buffer[0:3];
    reg [2:0] head, tail;
    assign full = head == (tail ^ 3'b100);
    assign valid = head != tail;
    assign out_byte = buffer[head[1:0]];
    always @(posedge clk) begin
        if (reset) begin
            head <= 0;
            tail <= 0;
        end else begin
            if (pop && valid) head <= head + 1;
            if (push && (!full || pop)) begin
                buffer[tail[1:0]] <= in_byte;
                tail <= tail + 1;
            end
        end
    end
endmodule

// DIV is clocks per bit, minimum 4. Sticky RX errors clear at reset.
module uart #(parameter DIV=8)(
    input clk, reset, rx, send, read_rx,
    input [7:0] data,
    output tx, ready,
    output [7:0] received, status
);
    wire tx_full, queued, idle;
    wire [7:0] next_byte;
    byte_fifo txq(clk,reset,send,idle,data,next_byte,tx_full,queued);
    uart_tx #(.DIV(DIV)) transmitter(clk,reset,queued,next_byte,tx,idle);
    assign ready = !tx_full;

    reg sync, sample, overrun, framing;
    reg [3:0] phase;
    reg [31:0] count;
    reg [7:0] shift;
    wire rx_full, available;
    wire stop_bit = phase == 10 && count == 0;
    byte_fifo rxq(clk,reset,stop_bit && sample,read_rx,shift,received,rx_full,available);
    assign status = {3'b0,framing,overrun,available,ready,idle && !queued};
    always @(posedge clk) begin
        if (reset) begin
            sync <= 1;
            sample <= 1;
            phase <= 0;
            count <= 0;
            overrun <= 0;
            framing <= 0;
        end else begin
            sync <= rx;
            sample <= sync;
            if (phase == 0) begin
                if (!sample) begin
                    count <= DIV/2-1;
                    phase <= 1;
                end
            end else if (count != 0) count <= count - 1;
            else begin
                count <= DIV-1;
                phase <= phase + 1;
                if (phase == 1) begin
                    if (sample) phase <= 0;
                end else if (phase == 10) begin
                    phase <= 0;
                    if (!sample) framing <= 1;
                    else if (rx_full && !read_rx) overrun <= 1;
                end else shift <= {sample,shift[7:1]};
            end
        end
    end
endmodule
