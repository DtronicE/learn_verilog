// Small raster renderer: object hit signals are combined into 24-bit RGB.
`timescale 1ns/1ps

module renderer #(
    parameter integer SCREEN_WIDTH  = 640,
    parameter integer SCREEN_HEIGHT = 480,
    parameter integer FONT_SCALE    = 4
) (
    input  wire [10:0] pixel_x,
    input  wire [10:0] pixel_y,
    input  wire        visible_area,
    input  wire        left_paddle_pixel,
    input  wire        right_paddle_pixel,
    input  wire        ball_pixel,
    input  wire [7:0]  player1_score,
    input  wire [7:0]  player2_score,
    output reg  [7:0]  red,
    output reg  [7:0]  green,
    output reg  [7:0]  blue
);
    localparam integer SCORE_Y = 8;
    localparam integer LEFT_TENS_X  = SCREEN_WIDTH / 2 - 28;
    localparam integer LEFT_ONES_X  = SCREEN_WIDTH / 2 - 12;
    localparam integer RIGHT_TENS_X = SCREEN_WIDTH / 2 + 12;
    localparam integer RIGHT_ONES_X = SCREEN_WIDTH / 2 + 28;

    reg [14:0] glyph;
    reg [3:0]  glyph_digit;
    integer    glyph_x;
    integer    glyph_y;
    reg        glyph_selected;
    reg        score_pixel;

    // Five rows of three pixels form compact, readable score digits.
    function [14:0] digit_bitmap;
        input [3:0] digit;
        begin
            case (digit)
                4'd0: digit_bitmap = 15'b111_101_101_101_111;
                4'd1: digit_bitmap = 15'b010_110_010_010_111;
                4'd2: digit_bitmap = 15'b111_001_111_100_111;
                4'd3: digit_bitmap = 15'b111_001_111_001_111;
                4'd4: digit_bitmap = 15'b101_101_111_001_001;
                4'd5: digit_bitmap = 15'b111_100_111_001_111;
                4'd6: digit_bitmap = 15'b111_100_111_101_111;
                4'd7: digit_bitmap = 15'b111_001_001_001_001;
                4'd8: digit_bitmap = 15'b111_101_111_101_111;
                4'd9: digit_bitmap = 15'b111_101_111_001_111;
                default: digit_bitmap = 15'b000_000_000_000_000;
            endcase
        end
    endfunction

    // Select the score digit underneath this pixel and expand each bitmap
    // cell by FONT_SCALE so the same renderer works at multiple resolutions.
    always @* begin
        glyph_digit = 0;
        glyph_x = 0;
        glyph_y = 0;
        glyph_selected = 0;

        if ((pixel_y >= SCORE_Y)
                && (pixel_y < SCORE_Y + 5 * FONT_SCALE)) begin
            glyph_y = (pixel_y - SCORE_Y) / FONT_SCALE;

            if ((pixel_x >= LEFT_TENS_X)
                    && (pixel_x < LEFT_TENS_X + 3 * FONT_SCALE)) begin
                glyph_digit = player1_score / 10;
                glyph_x = (pixel_x - LEFT_TENS_X) / FONT_SCALE;
                glyph_selected = 1;
            end else if ((pixel_x >= LEFT_ONES_X)
                    && (pixel_x < LEFT_ONES_X + 3 * FONT_SCALE)) begin
                glyph_digit = player1_score % 10;
                glyph_x = (pixel_x - LEFT_ONES_X) / FONT_SCALE;
                glyph_selected = 1;
            end else if ((pixel_x >= RIGHT_TENS_X)
                    && (pixel_x < RIGHT_TENS_X + 3 * FONT_SCALE)) begin
                glyph_digit = player2_score / 10;
                glyph_x = (pixel_x - RIGHT_TENS_X) / FONT_SCALE;
                glyph_selected = 1;
            end else if ((pixel_x >= RIGHT_ONES_X)
                    && (pixel_x < RIGHT_ONES_X + 3 * FONT_SCALE)) begin
                glyph_digit = player2_score % 10;
                glyph_x = (pixel_x - RIGHT_ONES_X) / FONT_SCALE;
                glyph_selected = 1;
            end
        end

        glyph = digit_bitmap(glyph_digit);
        score_pixel = 0;
        if (glyph_selected)
            score_pixel = glyph[14 - (glyph_y * 3) - glyph_x];
    end

    // The black background is the default. White game objects and UI marks
    // are layered above it, with paddles/ball taking priority over decoration.
    always @* begin
        red   = 0;
        green = 0;
        blue  = 0;
        if (visible_area) begin
            if (left_paddle_pixel || right_paddle_pixel || ball_pixel
                    || score_pixel
                    || ((pixel_x >= SCREEN_WIDTH / 2 - 1)
                        && (pixel_x < SCREEN_WIDTH / 2 + 1)
                        && (pixel_y >= 28)
                        && (pixel_y < SCREEN_HEIGHT - 16)
                        && ((pixel_y % 16) < 8))) begin
                red   = 8'hFF;
                green = 8'hFF;
                blue  = 8'hFF;
            end
        end
    end
endmodule
