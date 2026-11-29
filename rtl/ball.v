// Ball state plus a pixel-membership test for the rendered ball rectangle.
`timescale 1ns/1ps

module ball #(
    parameter integer SCREEN_WIDTH = 640,
    parameter integer SCREEN_HEIGHT = 480,
    parameter integer SIZE          = 8,
    parameter integer INITIAL_VX    = 4,
    parameter integer INITIAL_VY    = 2
) (
    input  wire               pixel_clk,
    input  wire               reset,
    input  wire               update,
    input  wire               move_enable,
    input  wire               point_scored,
    input  wire [10:0]        resolved_x,
    input  wire [10:0]        resolved_y,
    input  wire signed [3:0]  velocity_x_next,
    input  wire signed [3:0]  velocity_y_next,
    input  wire [10:0]        pixel_x,
    input  wire [10:0]        pixel_y,
    input  wire               visible_area,
    output reg  [10:0]        ball_x,
    output reg  [10:0]        ball_y,
    output reg  signed [3:0]  velocity_x,
    output reg  signed [3:0]  velocity_y,
    output wire               pixel_hit
);
    // The renderer uses the same rectangular geometry that collision logic
    // uses, keeping the visible ball and its collision bounds aligned.
    assign pixel_hit = visible_area
                    && (pixel_x >= ball_x)
                    && (pixel_x < ball_x + SIZE)
                    && (pixel_y >= ball_y)
                    && (pixel_y < ball_y + SIZE);

    // Positions change only at frame boundaries. Collision logic supplies
    // both the resolved position and velocity for the next game update.
    always @(posedge pixel_clk) begin
        if (reset) begin
            ball_x    <= (SCREEN_WIDTH - SIZE) / 2;
            ball_y    <= (SCREEN_HEIGHT - SIZE) / 2;
            velocity_x <= INITIAL_VX;
            velocity_y <= INITIAL_VY;
        end else if (update && point_scored) begin
            // A point starts the next serve from the center with the default
            // launch direction; the FSM holds the ball until play resumes.
            ball_x     <= (SCREEN_WIDTH - SIZE) / 2;
            ball_y     <= (SCREEN_HEIGHT - SIZE) / 2;
            velocity_x <= INITIAL_VX;
            velocity_y <= INITIAL_VY;
        end else if (update && move_enable) begin
            ball_x     <= resolved_x;
            ball_y     <= resolved_y;
            velocity_x <= velocity_x_next;
            velocity_y <= velocity_y_next;
        end
    end
endmodule
