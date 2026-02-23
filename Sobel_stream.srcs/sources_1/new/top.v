`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 19.02.2026 23:27:38
// Design Name: 
// Module Name: top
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

module top_basys3_sobel_img #(
    parameter integer IMG_W  = 320,
    parameter integer IMG_H  = 240
)(
    input  wire        CLK100MHZ,
    input  wire        btnC,        // reset (active high)
    input wire     [15:0]   sw,
    output wire        Hsync,
    output wire        Vsync,
    output wire [3:0]  vgaRed,
    output wire [3:0]  vgaGreen,
    output wire [3:0]  vgaBlue
);

    wire reset = btnC;

    // ------------------------------------------------------------
    // 25 MHz clock
    // ------------------------------------------------------------
    wire clk_25MHz;
    clk_25MHz u_clk25 (
        .clk_100MHz(CLK100MHZ),
        .reset    (reset),
        .clk_25MHz(clk_25MHz)
    );

    // ------------------------------------------------------------
    // H/V counters
    // ------------------------------------------------------------
    wire [9:0] H_count;
    wire [9:0] V_count;
    wire       enable_V_counter;

    horizontal_counter u_h (
        .clk_25MHz        (clk_25MHz),
        .reset            (reset),
        .H_count          (H_count),
        .enable_V_counter (enable_V_counter)
    );

    vertical_counter u_v (
        .clk_25MHz        (clk_25MHz),
        .reset            (reset),
        .enable_V_counter (enable_V_counter),
        .V_count          (V_count)
    );

    // ------------------------------------------------------------
    // VGA timing signals
    // ------------------------------------------------------------
    wire active_video = (H_count < 10'd640) && (V_count < 10'd480);

    // HSYNC low: 656..751
    assign Hsync = ~((H_count >= 10'd656) && (H_count < 10'd752));
    // VSYNC low: 490..491
    assign Vsync = ~((V_count >= 10'd490) && (V_count < 10'd492));

    // ------------------------------------------------------------
    // Map VGA (640x480) to ROM image (IMG_W x IMG_H) by replication
    // For IMG_W=160, IMG_H=120: divide h/v by 4
    // ------------------------------------------------------------
    wire [8:0] src_x = H_count[9:1];   // /2
    wire [8:0] src_y = V_count[9:1];   // /2

    // address = src_y*IMG_W + src_x
    wire [$clog2(IMG_W*IMG_H)-1:0] img_addr = src_y * IMG_W + src_x;

    // ------------------------------------------------------------
    // ROM read: RGB565
    // NOTE: output is registered => 1-cycle latency
    // ------------------------------------------------------------
    wire [15:0] rgb565;
    img_rom_rgb565 #(.IMG_W(IMG_W), .IMG_H(IMG_H)) u_rom (
        .clk  (clk_25MHz),
        .addr (img_addr),
        .rgb565(rgb565)
    );

    // ------------------------------------------------------------
    // RGB565 -> RGB888 (rough expand) -> Grayscale (luma)
    // gray = (77R + 150G + 29B) >> 8
    // ------------------------------------------------------------
    wire [7:0] r8 = {rgb565[15:11], 3'b000};
    wire [7:0] g8 = {rgb565[10:5],  2'b00};
    wire [7:0] b8 = {rgb565[4:0],   3'b000};

    // sw[1:0] mode
// 00 = original RGB
// 01 = grayscale
// 10 = Sobel
// 11 = overlay edges on RGB

    wire [3:0] r4 = r8[7:4];
    wire [3:0] g4 = g8[7:4];
    wire [3:0] b4 = b8[7:4];

    
    
    

    reg [3:0] R_out, G_out, B_out;

    wire [15:0] y_sum = (r8 * 8'd77) + (g8 * 8'd150) + (b8 * 8'd29);
    wire [7:0]  gray  = y_sum[15:8];
    wire [7:0] pixel_in  = gray;
    wire [3:0] gray4 = gray[7:4];

    // ------------------------------------------------------------
    // IMPORTANT: BRAM adds 1 cycle latency, so delay active_video
    // to keep valid aligned with gray pixel stream.
    // ------------------------------------------------------------
    reg active_d;
    always @(posedge clk_25MHz or posedge reset) begin
        if (reset) active_d <= 1'b0;
        else       active_d <= active_video;
    end


    wire       valid_in  = active_d;   // aligned to ROM output

    // ------------------------------------------------------------
    // Window generator -> Sobel stream
    // ------------------------------------------------------------
    wire [71:0] window_out;
    wire        window_valid;

    window3x3 #(.W(640), .H(480)) u_win (
        .clk         (clk_25MHz),
        .rst_n       (~reset),
        .pixel_in    (pixel_in),
        .valid_in    (valid_in),
        .window_out  (window_out),
        .window_valid(window_valid)
    );

    wire [7:0] sobel_pix;
    wire       sobel_valid;
    wire [7:0] thresh_dyn = sw[8:1];
    wire [3:0] sobel4 = sobel_pix[7:4];

    sobel_stream #( .MAG_MODE(0)) u_sobel (
        .clk      (clk_25MHz),
        .rst_n    (~reset),
        .window_in(window_out),
        .valid_in (window_valid),
        .pixel_out(sobel_pix),
        .valid_out(sobel_valid),
        .thresh(thresh_dyn)
    );

    // ------------------------------------------------------------
    // Drive VGA RGB (grayscale replicated to RGB444)
    // Use sobel_valid to blank pipeline warm-up/borders.
    // Also blank outside active region.
    // ------------------------------------------------------------
//    wire [7:0] gray_out = (active_d && sobel_valid) ? sobel_pix : 8'd0;
//    wire [3:0] rgb4     = gray_out[7:4];
// Mode select:
// sw[0] = 0 → original grayscale
// sw[0] = 1 → Sobel output

//wire [7:0] pixel_selected   =  sw[0] ? sobel_pix : gray;

//// Only drive during active video and when pipeline valid
//wire [7:0] gray_out = (active_d && sobel_valid) ? pixel_selected : 8'd0;

//wire [3:0] rgb4 = gray_out[7:4];


always @(*) begin
    case (sw[10:9])
        2'b00: begin // RGB
            R_out = r4;
            G_out = g4;
            B_out = b4;
        end

        2'b01: begin // Grayscale
            R_out = gray4;
            G_out = gray4;
            B_out = gray4;
        end

        2'b10: begin // Sobel
            R_out = sobel4;
            G_out = sobel4;
            B_out = sobel4;
        end

        2'b11: begin // Overlay edges on RGB
            if (sobel_valid && (sobel_pix != 0)) begin
                R_out = 4'hF;
                G_out = 4'h0;
                B_out = 4'h0;
            end else begin
                R_out = r4;
                G_out = g4;
                B_out = b4;
            end
        end
    endcase
end
            //    assign vgaRed   = rgb4;
            //    assign vgaGreen = rgb4;
            //    assign vgaBlue  = rgb4;
            
            assign vgaRed   = active_d ? R_out : 4'd0;
            assign vgaGreen = active_d ? G_out : 4'd0;
            assign vgaBlue  = active_d ? B_out : 4'd0;
            
            //assign vgaRed   = active_video ? 4'hF : 4'h0;
            //assign vgaGreen = 4'h0;
            //assign vgaBlue  = 4'h0;
            
endmodule

