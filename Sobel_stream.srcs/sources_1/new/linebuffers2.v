`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: UoP/FoE
// Engineer: Ashwinthan GK
// 
// Create Date: 17.02.2026 10:56:31
// Design Name: Line buffer for sobel pipeline
// Module Name: linebuffers2
// Project Name: Sobel stream
// Target Devices: Artix 7 FPGA
// Tool Versions: 
// Description: 
// 
// Dependencies: 
//////////////////////////////////////////////////////////////////////////////////


module linebuffers2 #(parameter W=640)(
            input wire clk,
            input wire rst_n,
            input wire [7:0] pixel_in,
            input wire valid_in,
            
            output reg [7:0] pix_y1,
            output reg [7:0] pix_y2  );
            
         // Address needs to count 0..W-1
            localparam integer AW = $clog2(W);
            
         // Tell vivado to prefer BRAM
            (* ram_style = "block" *) reg [7:0] line1 [0:W-1];  //line1[x] = pixel at column x of previous row.
            (* ram_style = "block" *) reg [7:0] line2 [0:W-1];  //line2[x] = pixel at column x of row before previous one.
            
            reg [AW-1 : 0] addr;
            
            reg [7:0] tap1;
            reg [7:0] tap2;
            
            always @ (posedge clk or negedge rst_n)
                if (!rst_n) begin
                
                addr <= {AW{1'b0}};
                pix_y1 <= 8'b0;
                pix_y2 <= 8'b0;
                tap1 <= 8'b0;
                tap2 <= 8'b0;
                
                end else if (valid_in) begin
                
                // Read old data at this column (same x position)
                tap1 <= line1[addr];
                tap2 <= line2[addr];
                
                //expose taps
                pix_y1 <= tap1;
                pix_y2 <= tap2;
                
                // Shift rows: line2 gets previous-row pixel, line1 gets current pixel
                line2[addr] <= tap1;
                line1[addr] <= pixel_in;
                
                //advance column
                if (addr == W-1)addr <= {AW{1'b0}};
                else addr <= addr + 1'b1;
                end
                            
            
endmodule
