// Predictive collision and point detection for the ball's next frame position.
`timescale 1ns/1ps

module collision #(
    parameter integer SCREEN_WIDTH  = 640,
    parameter integer SCREEN_HEIGHT = 480,
    parameter integer BALL_SIZE     = 8,
    parameter integer LEFT_PADDLE_X = 20,
    parameter integer RIGHT_PADDLE_X = 612,
    parameter integer PADDLE_WIDTH  = 8,
    parameter integer PADDLE_HEIGHT = 48
) (
    input  wire [10:0]       ball_x,
    input  wire [10:0]       ball_y,
    input  wire signed [3:0] velocity_x,
    input  wire signed [3:0] velocity_y,
    input  wire [10:0]       left_paddle_y,
    input  wire [10:0]       right_paddle_y,
    output reg  [10:0]       resolved_x,
    output reg  [10:0]       resolved_y,
    output reg  signed [3:0] velocity_x_next,
    output reg  signed [3:0] velocity_y_next,
    output reg               wall_collision,
    output reg               paddle_collision,
    output reg               player1_point,
    output reg               player2_point
);
    reg signed [31:0] proposed_x;
    reg signed [31:0] proposed_y;
    reg                left_paddle_hit;
    reg                right_paddle_hit;

    // Work in signed integers so a negative velocity cannot wrap an unsigned
    // pixel coordinate around to the far edge of the display.
    always @* begin
        proposed_x = $signed({1'b0, ball_x}) + velocity_x;
        proposed_y = $signed({1'b0, ball_y}) + velocity_y;

        // Default to the current trajectory unless a collision changes it.
        velocity_x_next = velocity_x;
        velocity_y_next = velocity_y;
        wall_collision = 0;
        paddle_collision = 0;
        player1_point = 0;
        player2_point = 0;
        left_paddle_hit = 0;
        right_paddle_hit = 0;

        // Clamp the proposed rectangle to the playfield. A scoring event
        // resets the ball separately, so clamping also keeps intermediate
        // coordinates valid at the edge.
        if (proposed_x < 0)
            resolved_x = 0;
        else if (proposed_x > SCREEN_WIDTH - BALL_SIZE)
            resolved_x = SCREEN_WIDTH - BALL_SIZE;
        else
            resolved_x = proposed_x[10:0];

        if (proposed_y < 0)
            resolved_y = 0;
        else if (proposed_y > SCREEN_HEIGHT - BALL_SIZE)
            resolved_y = SCREEN_HEIGHT - BALL_SIZE;
        else
            resolved_y = proposed_y[10:0];

        // A ball touching or passing a horizontal boundary reverses vertical
        // velocity and remains inside the visible play area.
        if ((velocity_y < 0) && (proposed_y < 0)) begin
            wall_collision = 1;
            velocity_y_next = -velocity_y;
            resolved_y = 0;
        end else if ((velocity_y > 0)
                  && (proposed_y + BALL_SIZE >= SCREEN_HEIGHT)) begin
            wall_collision = 1;
            velocity_y_next = -velocity_y;
            resolved_y = SCREEN_HEIGHT - BALL_SIZE;
        end

        // Paddle hits require the ball to cross the paddle's inner face while
        // overlapping it vertically; merely touching the paddle is not enough.
        left_paddle_hit = (velocity_x < 0)
                       && (ball_x >= LEFT_PADDLE_X + PADDLE_WIDTH)
                       && (proposed_x <= LEFT_PADDLE_X + PADDLE_WIDTH)
                       && (proposed_x + BALL_SIZE > LEFT_PADDLE_X)
                       && (proposed_y < left_paddle_y + PADDLE_HEIGHT)
                       && (proposed_y + BALL_SIZE > left_paddle_y);

        right_paddle_hit = (velocity_x > 0)
                        && (ball_x + BALL_SIZE <= RIGHT_PADDLE_X)
                        && (proposed_x + BALL_SIZE >= RIGHT_PADDLE_X)
                        && (proposed_x < RIGHT_PADDLE_X + PADDLE_WIDTH)
                        && (proposed_y < right_paddle_y + PADDLE_HEIGHT)
                        && (proposed_y + BALL_SIZE > right_paddle_y);

        if (left_paddle_hit) begin
            paddle_collision = 1;
            velocity_x_next = -velocity_x;
            resolved_x = LEFT_PADDLE_X + PADDLE_WIDTH;
            if ((proposed_y + BALL_SIZE / 2)
                    < (left_paddle_y + PADDLE_HEIGHT / 2))
                velocity_y_next = -((velocity_y < 0) ? -velocity_y : velocity_y);
            else
                velocity_y_next = (velocity_y < 0) ? -velocity_y : velocity_y;
        end else if (right_paddle_hit) begin
            paddle_collision = 1;
            velocity_x_next = -velocity_x;
            resolved_x = RIGHT_PADDLE_X - BALL_SIZE;
            if ((proposed_y + BALL_SIZE / 2)
                    < (right_paddle_y + PADDLE_HEIGHT / 2))
                velocity_y_next = -((velocity_y < 0) ? -velocity_y : velocity_y);
            else
                velocity_y_next = (velocity_y < 0) ? -velocity_y : velocity_y;
        end

        // Passing either vertical edge awards a point to the opponent.
        if (proposed_x < 0)
            player2_point = 1;
        else if (proposed_x + BALL_SIZE > SCREEN_WIDTH)
            player1_point = 1;
    end
endmodule
