// Pixel-membership test for a vertically positioned rectangular paddle.
// Instantiate twice with different X_POSITION values for the two players.
`timescale 1ns/1ps

module paddle #(
    parameter integer X_POSITION   = 20,
    parameter integer WIDTH        = 8,
    parameter integer HEIGHT       = 48
) (
    input  wire [10:0] pixel_x,
    input  wire [10:0] pixel_y,
    input  wire        visible_area,
    input  wire [10:0] paddle_y,
    output wire        pixel_hit
);
    // The top edge is supplied by game logic so a single module can draw
    // either a moving left paddle or a moving right paddle.
    assign pixel_hit = visible_area
                    && (pixel_x >= X_POSITION)
                    && (pixel_x < X_POSITION + WIDTH)
                    && (pixel_y >= paddle_y)
                    && (pixel_y < paddle_y + HEIGHT);
endmodule
