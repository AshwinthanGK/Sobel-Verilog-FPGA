`timescale 1ns / 1ps

module img_rom_rgb565 #(
    parameter integer IMG_W = 320,
    parameter integer IMG_H = 240
)(
    input  wire clk,
    input  wire [$clog2(IMG_W*IMG_H)-1:0] addr,
    output reg  [15:0] rgb565
);
    (* rom_style = "block" *) reg [15:0] mem [0:IMG_W*IMG_H-1];

    initial begin
        $readmemh("img_rgb565.mem", mem);
    end

    always @(posedge clk) begin
        rgb565 <= mem[addr];
    end
endmodule

