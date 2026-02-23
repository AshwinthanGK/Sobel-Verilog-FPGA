`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 19.02.2026 12:15:42
// Design Name: 
// Module Name: horizontal_counter
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module horizontal_counter( input clk_25MHz, input reset,
        output reg [9:0] H_count = 0 , 
        output reg enable_V_counter = 0
    );
    always @(posedge clk_25MHz or posedge reset) begin
        if (reset) begin
            H_count <= 10'd0; 
            enable_V_counter <= 1'b0; end
        else if (H_count == 10'd799) begin
            H_count <= 10'd0; 
            enable_V_counter <= 1'b1;
        end else begin
            H_count <= H_count + 1;
            enable_V_counter <= 1'b0;
            end
    end
endmodule
