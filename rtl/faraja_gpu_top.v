// Top-level educational 2D GPU: raster timing, game simulation, and RGB output.
`timescale 1ns/1ps

module faraja_gpu_top #(
    parameter integer H_VISIBLE       = 640,
    parameter integer H_FRONT_PORCH   = 16,
    parameter integer H_SYNC_WIDTH    = 96,
    parameter integer H_BACK_PORCH    = 48,
    parameter integer V_VISIBLE       = 480,
    parameter integer V_FRONT_PORCH   = 10,
    parameter integer V_SYNC_WIDTH    = 2,
    parameter integer V_BACK_PORCH    = 33,
    parameter integer PADDLE_X_MARGIN = 20,
    parameter integer PADDLE_WIDTH    = 8,
    parameter integer PADDLE_HEIGHT   = 48,
    parameter integer PADDLE_SPEED    = 8,
    parameter integer BALL_SIZE       = 8,
    parameter integer BALL_SPEED_X    = 4,
    parameter integer BALL_SPEED_Y    = 2,
    parameter integer SERVE_FRAMES    = 30,
    parameter integer SCORE_LIMIT     = 10
) (
    input  wire        pixel_clk,
    input  wire        reset,
    input  wire        start,
    input  wire        player1_up,
    input  wire        player1_down,
    input  wire        player2_up,
    input  wire        player2_down,
    output wire [10:0] pixel_x,
    output wire [10:0] pixel_y,
    output wire        visible_area,
    output wire        hsync,
    output wire        vsync,
    output wire        frame_tick,
    output wire [7:0]  red,
    output wire [7:0]  green,
    output wire [7:0]  blue,
    output wire [2:0]  game_state,
    output wire [7:0]  player1_score,
    output wire [7:0]  player2_score,
    output wire [10:0] ball_x,
    output wire [10:0] ball_y,
    output wire [10:0] player1_paddle_y,
    output wire [10:0] player2_paddle_y,
    output wire        wall_collision,
    output wire        paddle_collision,
    output wire        score_event
);
    localparam integer LEFT_PADDLE_X = PADDLE_X_MARGIN;
    localparam integer RIGHT_PADDLE_X =
        H_VISIBLE - PADDLE_X_MARGIN - PADDLE_WIDTH;
    localparam integer INITIAL_PADDLE_Y =
        (V_VISIBLE - PADDLE_HEIGHT) / 2;

    reg [10:0] left_paddle_y;
    reg [10:0] right_paddle_y;
    wire        game_active;
    wire        left_paddle_pixel;
    wire        right_paddle_pixel;
    wire        ball_pixel;
    wire        player1_point;
    wire        player2_point;
    wire        player1_winner;
    wire        player2_winner;
    wire [10:0] resolved_x;
    wire [10:0] resolved_y;
    wire signed [3:0] velocity_x;
    wire signed [3:0] velocity_y;
    wire signed [3:0] velocity_x_next;
    wire signed [3:0] velocity_y_next;

    assign player1_paddle_y = left_paddle_y;
    assign player2_paddle_y = right_paddle_y;
    assign score_event = player1_point || player2_point;

    // The video timing block defines the raster shared by every renderer
    // primitive and the once-per-frame game update pulse.
    vga_timing #(
        .H_VISIBLE(H_VISIBLE),
        .H_FRONT_PORCH(H_FRONT_PORCH),
        .H_SYNC_WIDTH(H_SYNC_WIDTH),
        .H_BACK_PORCH(H_BACK_PORCH),
        .V_VISIBLE(V_VISIBLE),
        .V_FRONT_PORCH(V_FRONT_PORCH),
        .V_SYNC_WIDTH(V_SYNC_WIDTH),
        .V_BACK_PORCH(V_BACK_PORCH)
    ) timing (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .visible_area(visible_area),
        .hsync(hsync),
        .vsync(vsync),
        .frame_tick(frame_tick)
    );

    // The binary FSM gates movement during idle and serve delays and latches
    // the terminal winner state after the scoreboard reaches its limit.
    game_fsm #(
        .SERVE_FRAMES(SERVE_FRAMES)
    ) game_control (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .frame_tick(frame_tick),
        .start(start),
        .point_scored(score_event),
        .player1_winner(player1_winner),
        .player2_winner(player2_winner),
        .state(game_state),
        .game_active(game_active)
    );

    // Paddle positions are frame-stepped, bounded by the visible playfield,
    // and independently controlled so the testbench or a future input block
    // can provide different player policies.
    always @(posedge pixel_clk) begin
        if (reset) begin
            left_paddle_y  <= INITIAL_PADDLE_Y;
            right_paddle_y <= INITIAL_PADDLE_Y;
        end else if (frame_tick && game_active) begin
            if (player1_up && !player1_down) begin
                if (left_paddle_y <= PADDLE_SPEED)
                    left_paddle_y <= 0;
                else
                    left_paddle_y <= left_paddle_y - PADDLE_SPEED;
            end else if (player1_down && !player1_up) begin
                if (left_paddle_y + PADDLE_SPEED
                        >= V_VISIBLE - PADDLE_HEIGHT)
                    left_paddle_y <= V_VISIBLE - PADDLE_HEIGHT;
                else
                    left_paddle_y <= left_paddle_y + PADDLE_SPEED;
            end

            if (player2_up && !player2_down) begin
                if (right_paddle_y <= PADDLE_SPEED)
                    right_paddle_y <= 0;
                else
                    right_paddle_y <= right_paddle_y - PADDLE_SPEED;
            end else if (player2_down && !player2_up) begin
                if (right_paddle_y + PADDLE_SPEED
                        >= V_VISIBLE - PADDLE_HEIGHT)
                    right_paddle_y <= V_VISIBLE - PADDLE_HEIGHT;
                else
                    right_paddle_y <= right_paddle_y + PADDLE_SPEED;
            end
        end
    end

    // Object generators answer the renderer's per-pixel membership queries.
    paddle #(
        .X_POSITION(LEFT_PADDLE_X),
        .WIDTH(PADDLE_WIDTH),
        .HEIGHT(PADDLE_HEIGHT)
    ) left_paddle (
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .visible_area(visible_area),
        .paddle_y(left_paddle_y),
        .pixel_hit(left_paddle_pixel)
    );

    paddle #(
        .X_POSITION(RIGHT_PADDLE_X),
        .WIDTH(PADDLE_WIDTH),
        .HEIGHT(PADDLE_HEIGHT)
    ) right_paddle (
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .visible_area(visible_area),
        .paddle_y(right_paddle_y),
        .pixel_hit(right_paddle_pixel)
    );

    // Collision prediction runs alongside rendering and supplies corrected
    // state values that the ball samples at the next frame boundary.
    collision #(
        .SCREEN_WIDTH(H_VISIBLE),
        .SCREEN_HEIGHT(V_VISIBLE),
        .BALL_SIZE(BALL_SIZE),
        .LEFT_PADDLE_X(LEFT_PADDLE_X),
        .RIGHT_PADDLE_X(RIGHT_PADDLE_X),
        .PADDLE_WIDTH(PADDLE_WIDTH),
        .PADDLE_HEIGHT(PADDLE_HEIGHT)
    ) collision_engine (
        .ball_x(ball_x),
        .ball_y(ball_y),
        .velocity_x(velocity_x),
        .velocity_y(velocity_y),
        .left_paddle_y(left_paddle_y),
        .right_paddle_y(right_paddle_y),
        .resolved_x(resolved_x),
        .resolved_y(resolved_y),
        .velocity_x_next(velocity_x_next),
        .velocity_y_next(velocity_y_next),
        .wall_collision(wall_collision),
        .paddle_collision(paddle_collision),
        .player1_point(player1_point),
        .player2_point(player2_point)
    );

    ball #(
        .SCREEN_WIDTH(H_VISIBLE),
        .SCREEN_HEIGHT(V_VISIBLE),
        .SIZE(BALL_SIZE),
        .INITIAL_VX(BALL_SPEED_X),
        .INITIAL_VY(BALL_SPEED_Y)
    ) game_ball (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .update(frame_tick),
        .move_enable(game_active),
        .point_scored(score_event),
        .resolved_x(resolved_x),
        .resolved_y(resolved_y),
        .velocity_x_next(velocity_x_next),
        .velocity_y_next(velocity_y_next),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .visible_area(visible_area),
        .ball_x(ball_x),
        .ball_y(ball_y),
        .velocity_x(velocity_x),
        .velocity_y(velocity_y),
        .pixel_hit(ball_pixel)
    );

    // Points flow to both the scoreboard and the game controller; the same
    // event resets the ball for its next serve.
    scoreboard #(
        .SCORE_LIMIT(SCORE_LIMIT)
    ) game_score (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .frame_tick(frame_tick),
        .player1_point(player1_point),
        .player2_point(player2_point),
        .player1_score(player1_score),
        .player2_score(player2_score),
        .player1_winner(player1_winner),
        .player2_winner(player2_winner)
    );

    // The renderer is the final pipeline stage and emits black during blanking.
    renderer #(
        .SCREEN_WIDTH(H_VISIBLE),
        .SCREEN_HEIGHT(V_VISIBLE)
    ) pixel_renderer (
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .visible_area(visible_area),
        .left_paddle_pixel(left_paddle_pixel),
        .right_paddle_pixel(right_paddle_pixel),
        .ball_pixel(ball_pixel),
        .player1_score(player1_score),
        .player2_score(player2_score),
        .red(red),
        .green(green),
        .blue(blue)
    );
endmodule
