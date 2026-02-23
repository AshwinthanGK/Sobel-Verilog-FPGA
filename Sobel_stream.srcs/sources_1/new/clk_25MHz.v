`timescale 1ns/1ps
module clk_25MHz(
    input  wire clk_100MHz,
    input  wire reset,
    output wire clk_25MHz
);
    reg [1:0] count;

    always @(posedge clk_100MHz or posedge reset) begin
        if (reset)
            count <= 2'b00;
        else
            count <= count + 2'b01;
    end

    assign clk_25MHz = count[1];   // 100MHz / 4 = 25MHz (50% duty)
endmodule