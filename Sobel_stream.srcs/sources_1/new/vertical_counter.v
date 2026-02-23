`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 19.02.2026 12:15:42
// Design Name: 
// Module Name: vertical_counter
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


module vertical_counter(input enable_V_counter, input reset,
                        input clk_25MHz , output reg [9:0] V_count = 0
                        );
                        
        always @(posedge clk_25MHz or posedge reset)begin
            if (reset) begin
            V_count <= 10'd0;
            end
            else if (enable_V_counter) begin
                if (V_count == 10'd524 ) begin
                    V_count <= 10'd0;
                    end else begin
                    V_count <= V_count + 1;
                    end
            end
        end
        
endmodule
