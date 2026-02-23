`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 17.02.2026 12:35:59
// Design Name: 
// Module Name: window3x3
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


module window3x3 #(parameter integer W = 640 , 
                    parameter integer H=480)
           (input wire clk,
            input wire rst_n,
            input wire [7:0] pixel_in,
            input wire valid_in,    // assert only during active pixels (no blanking)      
            output reg [71:0] window_out,
            output reg window_valid          
    );
    
    // Row/col counters for validity (raster scan)
    
    localparam integer CW = $clog2(W);  //number of column width bits
    localparam integer RH = $clog2(H);  //number of row height bits
    
    reg [CW-1:0] col;
    reg [RH-1:0] row;
    
    // Vertical taps from linebuffers2
    wire [7:0] y1;  //previous row
    wire [7:0] y2;  //two rows back
    
    linebuffers2 #(.W(W)) u_lb(
            .clk(clk),
            .rst_n(rst_n),
            .pixel_in(pixel_in),
            .valid_in(valid_in), 
            .pix_y1(y1),
            .pix_y2(y2) 
            );
            
    // Horizontal shift regs for three rows:
    // top row stream   = y2
    // middle row stream= y1
    // bottom row stream= pixel_in
    // Each keeps [x-2, x-1, x]
    
    reg [7:0] r0_0, r0_1, r0_2;
    reg [7:0] r1_0, r1_1, r1_2;
    reg [7:0] r2_0, r2_1, r2_2;
    
    //Valid delay to align with window out packing
    reg v_d;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin 
        col <= {CW{1'b0}};
        row <= {RH{1'b0}};
        
        r0_0 <= 0; r0_1 <= 0; r0_2 <= 0;
        r1_0 <= 0; r1_1 <= 0; r1_2 <= 0;
        r2_0 <= 0; r2_1 <= 0; r2_2 <= 0;
        
        window_out      <= 72'b0;
        window_valid    <= 1'b0;
        v_d             <= 1'b0;
        
        end else begin
        window_valid    <= 1'b0;
        
            if (valid_in) begin
                // shift hosrizontal windows
                r0_0 <= r0_1; r0_1 <= r0_2; r0_2 <= y2;         //y-2 row
                r1_0 <= r1_1; r1_1 <= r1_2; r1_2 <= y1;         //y-1 row
                r2_0 <= r2_1; r2_1 <= r2_2; r2_2 <= pixel_in;   //current row    
                    
                //pack window (row major)
                window_out <= {
                        r0_0 , r0_1 , r0_2 ,
                        r1_0 , r1_1 , r1_2 ,
                        r2_0 , r2_1 , r2_2      };   
                        
                 // update raster counters
                 if (col == W-1) begin
                    col <= {CW{1'b0}};
                    
                    if (row == H-1) 
                        row <= {RH{1'b0}};
                    else 
                        row <= row + 1'b1;
                 end else begin
                    col <= col+ 1'b1;  
                 end 
         
                // validity:
                // Need at least 2 rows and 2 cols already shifted in.
                // Also suppress borders: valid only when center corresponds to interior pixels.
                //
                // Because linebuffers2 has an internal 1-cycle tap pipeline,
                // window_out is effectively aligned after warm-up. A robust rule:
                // window valid when row>=2 and col>=2 and not on last row/col.
                
                 v_d <= (row >= 2) && (col >= 2) && (row < H-1) && (col < W-1);
                 
                 window_valid <= v_d;
             end else begin 
             v_d <= 1'b0;
             end
         end
       end
endmodule
