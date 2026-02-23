`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 17.02.2026 23:12:47
// Design Name: 
// Module Name: sobel_stream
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


module sobel_stream #(
        parameter integer MAG_MODE = 0 )// 0: |gx|+|gy| (L1), 1: max(|gx|,|gy|) (Linf)
        (
        input  wire [7:0]  thresh, 
        input wire clk,
        input wire rst_n,
        
        input wire [71:0] window_in, // 3x3 window, row-major
        input wire valid_in,
        
        output reg [7:0] pixel_out,
        output reg valid_out 
    );
    
    // Unpack pixels (row-major)
    // p00 p01 p02
    // p10 p11 p12
    // p20 p21 p22
    
    wire [7:0] p00 = window_in[71:64];
    wire [7:0] p01 = window_in[63:56];
    wire [7:0] p02 = window_in[55:48];

    wire [7:0] p10 = window_in[47:40];
    wire [7:0] p11 = window_in[39:32];
    wire [7:0] p12 = window_in[31:24];

    wire [7:0] p20 = window_in[23:16];
    wire [7:0] p21 = window_in[15:8];
    wire [7:0] p22 = window_in[7:0];
      
    reg signed [11:0] gx_s1, gy_s1;
    reg        [11:0] ax_s1, ay_s1;
    reg               v_s1;
    
    reg [11:0] mag_s2;
    reg [7:0]  mag_sat_s2;
    reg        v_s2;
    
    // absolute value of a 12 bit number
    function automatic [11:0] abs12( input signed [11:0] v);
        begin 
            abs12 = v[11] ? ~v + 1'b1 : v;
        end
     endfunction


// Stage 1: compute gradients and abs values

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            gx_s1<= 12'b0;
            gy_s1<=12'b0;
            ax_s1<=12'b0;
            ay_s1<=12'b0;
            v_s1 <=1'b0;
            
            end else 
            begin
            
            v_s1 <= valid_in;
            if (valid_in) begin 
            
            gx_s1 <= -$signed({1'b0,p00}) + $signed({1'b0,p02}) 
                     -($signed({1'b0,p10}) <<<1) + ($signed({1'b0,p12})<<<1)
                     -$signed({1'b0,p20}) + $signed({1'b0,p22});
                     
            gy_s1 <= $signed({1'b0,p00}) +($signed({1'b0,p01})<<<1)  +$signed({1'b0,p02})
                    -$signed({1'b0,p20}) -($signed({1'b0,p21})<<<1) -$signed({1'b0,p22});
                          end 
            end
     end
     
     // Stage 2: magnitude, saturation, threshold/raw output
     always @(posedge clk or negedge rst_n) begin
      if (!rst_n) begin 
      mag_s2 <= 12'b0;
      mag_sat_s2 <= 12'b0;
      pixel_out <= 8'b0;
      valid_out <= 1'b0;
      v_s2 <= 1'b0;
      
      end else begin
          v_s2 <= v_s1;
          valid_out <= v_s2;
          
          if (v_s1) begin
                  ax_s1 <= abs12(gx_s1);
                  ay_s1 <= abs12(gy_s1);
          
                  // magnitude mode
                  if (MAG_MODE == 1)
                      mag_s2 <= (abs12(gx_s1) > abs12(gy_s1)) ? abs12(gx_s1) : abs12(gy_s1);
                  else
                      mag_s2 <= abs12(gx_s1) + abs12(gy_s1);
                      
                  //Saturated magnitude
                  if (mag_s2 > 12'd255) mag_sat_s2 <= 8'd255;
                  else mag_sat_s2 <=  mag_s2[7:0];
                  
                  // output
                  if (thresh != 8'b0)
                        pixel_out <= (mag_sat_s2 >= thresh) ? 8'hFF : 8'h00;
                            else
                                pixel_out <= mag_sat_s2;
                end 
                else begin
                    pixel_out <= 8'd0;
                     end
            end
    end
     
      
     
endmodule