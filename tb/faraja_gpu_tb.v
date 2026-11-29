`timescale 1ns/1ps

// End-to-end simulation: run a compact raster quickly, steer both paddles,
// record selected game signals, and export every visible RGB pixel.
module faraja_gpu_tb;
    localparam integer SCREEN_WIDTH = 160;
    localparam integer SCREEN_HEIGHT = 120;
    localparam integer PADDLE_WIDTH = 4;
    localparam integer PADDLE_HEIGHT = 24;
    localparam integer BALL_SIZE = 4;
    localparam integer NUM_FRAMES = 120;
    localparam integer FRAME_CLOCKS = (SCREEN_WIDTH + 8 + 4 + 8)
                                    * (SCREEN_HEIGHT + 4 + 2 + 4);

    reg pixel_clk;
    reg reset;
    reg start;
    reg player1_up;
    reg player1_down;
    reg player2_up;
    reg player2_down;

    wire [10:0] pixel_x;
    wire [10:0] pixel_y;
    wire visible_area;
    wire hsync;
    wire vsync;
    wire frame_tick;
    wire [7:0] red;
    wire [7:0] green;
    wire [7:0] blue;
    wire [2:0] game_state;
    wire [7:0] player1_score;
    wire [7:0] player2_score;
    wire [10:0] ball_x;
    wire [10:0] ball_y;
    wire [10:0] player1_paddle_y;
    wire [10:0] player2_paddle_y;
    wire wall_collision;
    wire paddle_collision;
    wire score_event;

    integer frame_file;
    integer completed_frames;
    integer pixel_count;
    integer wall_hit_count;
    integer paddle_hit_count;
    integer score_count;
    integer controller_frame;
    integer player2_target_center;
    reg [1023:0] frame_path;

    // Short blanking intervals keep this behavioral simulation quick while
    // preserving the same visible image dimensions as the exported frames.
    faraja_gpu_top #(
        .H_VISIBLE(SCREEN_WIDTH),
        .H_FRONT_PORCH(8),
        .H_SYNC_WIDTH(4),
        .H_BACK_PORCH(8),
        .V_VISIBLE(SCREEN_HEIGHT),
        .V_FRONT_PORCH(4),
        .V_SYNC_WIDTH(2),
        .V_BACK_PORCH(4),
        .PADDLE_X_MARGIN(12),
        .PADDLE_WIDTH(PADDLE_WIDTH),
        .PADDLE_HEIGHT(PADDLE_HEIGHT),
        .PADDLE_SPEED(4),
        .BALL_SIZE(BALL_SIZE),
        .BALL_SPEED_X(4),
        .BALL_SPEED_Y(2),
        .SERVE_FRAMES(2),
        .SCORE_LIMIT(3)
    ) dut (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .start(start),
        .player1_up(player1_up),
        .player1_down(player1_down),
        .player2_up(player2_up),
        .player2_down(player2_down),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .visible_area(visible_area),
        .hsync(hsync),
        .vsync(vsync),
        .frame_tick(frame_tick),
        .red(red),
        .green(green),
        .blue(blue),
        .game_state(game_state),
        .player1_score(player1_score),
        .player2_score(player2_score),
        .ball_x(ball_x),
        .ball_y(ball_y),
        .player1_paddle_y(player1_paddle_y),
        .player2_paddle_y(player2_paddle_y),
        .wall_collision(wall_collision),
        .paddle_collision(paddle_collision),
        .score_event(score_event)
    );

    // A ten-nanosecond pixel period is convenient for GTKWave timestamps.
    initial begin
        pixel_clk = 0;
        forever #5 pixel_clk = ~pixel_clk;
    end

    // Drive the first paddle to track the ball center. The second player
    // tracks an offset target, exercising automatic movement and missed hits.
    always @(negedge pixel_clk) begin
        if (reset) begin
            player1_up = 0;
            player1_down = 0;
            player2_up = 0;
            player2_down = 0;
        end else if (frame_tick && (game_state == 3'd3)) begin
            controller_frame = controller_frame + 1;

            if ((ball_y + BALL_SIZE / 2)
                    < (player1_paddle_y + PADDLE_HEIGHT / 2)) begin
                player1_up = 1;
                player1_down = 0;
            end else if ((ball_y + BALL_SIZE / 2)
                    > (player1_paddle_y + PADDLE_HEIGHT / 2)) begin
                player1_up = 0;
                player1_down = 1;
            end else begin
                player1_up = 0;
                player1_down = 0;
            end

            // Let the first serve reach both paddles, then intentionally
            // shift player 2's target to demonstrate scoring on a later rally.
            if (controller_frame < 24)
                player2_target_center = ball_y + BALL_SIZE / 2;
            else
                player2_target_center = ball_y + BALL_SIZE / 2 + 48;
            if (player2_target_center > SCREEN_HEIGHT - PADDLE_HEIGHT / 2)
                player2_target_center = SCREEN_HEIGHT - PADDLE_HEIGHT / 2;
            if (player2_target_center < PADDLE_HEIGHT / 2)
                player2_target_center = PADDLE_HEIGHT / 2;

            if (player2_target_center
                    < (player2_paddle_y + PADDLE_HEIGHT / 2)) begin
                player2_up = 1;
                player2_down = 0;
            end else if (player2_target_center
                    > (player2_paddle_y + PADDLE_HEIGHT / 2)) begin
                player2_up = 0;
                player2_down = 1;
            end else begin
                player2_up = 0;
                player2_down = 0;
            end
        end else begin
            player1_up = 0;
            player1_down = 0;
            player2_up = 0;
            player2_down = 0;
        end
    end

    // Count only frame-boundary events and serialize visible pixels in raster
    // order. One byte per color channel makes the Python converter simple.
    always @(posedge pixel_clk) begin
        if (!reset && frame_tick) begin
            if (wall_collision)
                wall_hit_count = wall_hit_count + 1;
            if (paddle_collision)
                paddle_hit_count = paddle_hit_count + 1;
            if (score_event)
                score_count = score_count + 1;
        end

        if (!reset && visible_area) begin
            if ((^ {red, green, blue}) === 1'bx)
                $fatal(1, "Renderer produced an unknown RGB value");

            $fwrite(frame_file, "%c%c%c", red, green, blue);
            pixel_count = pixel_count + 1;

            if ((pixel_x == SCREEN_WIDTH - 1)
                    && (pixel_y == SCREEN_HEIGHT - 1)) begin
                completed_frames = completed_frames + 1;
                if (completed_frames == NUM_FRAMES) begin
                    $fclose(frame_file);
                    $display("Captured %0d frames (%0d visible pixels).",
                             completed_frames, pixel_count);
                    $display("Collisions: %0d wall, %0d paddle, %0d points.",
                             wall_hit_count, paddle_hit_count, score_count);
                    $display("Final score: %0d-%0d.",
                             player1_score, player2_score);

                    if (pixel_count != NUM_FRAMES
                            * SCREEN_WIDTH * SCREEN_HEIGHT)
                        $fatal(1, "Unexpected number of exported pixels");
                    if (wall_hit_count == 0)
                        $fatal(1, "Simulation did not exercise a wall collision");
                    if (paddle_hit_count == 0)
                        $fatal(1, "Simulation did not exercise a paddle collision");
                    if (score_count == 0)
                        $fatal(1, "Simulation did not exercise a scoring event");
                    if ((player1_score == 0) || (player2_score != 0))
                        $fatal(1, "Expected the missed right-side shots to score for player 1");
                    $finish;
                end
            end
        end
    end

    initial begin
        reset = 1;
        start = 0;
        player1_up = 0;
        player1_down = 0;
        player2_up = 0;
        player2_down = 0;
        completed_frames = 0;
        pixel_count = 0;
        wall_hit_count = 0;
        paddle_hit_count = 0;
        score_count = 0;
        controller_frame = 0;
        player2_target_center = 0;

        if (!$value$plusargs("FRAME_FILE=%s", frame_path))
            frame_path = "frames.rgb";
        frame_file = $fopen(frame_path, "wb");
        if (frame_file == 0)
            $fatal(1, "Could not open raw frame output: %0s", frame_path);

        // Keep waveforms useful by recording state changes rather than every
        // pixel/color transition in the multi-million-clock simulation.
        $dumpfile("waveforms/faraja_gpu.vcd");
        $dumpvars(0, reset, start, frame_tick, game_state,
                  player1_score, player2_score, ball_x, ball_y,
                  player1_paddle_y, player2_paddle_y, wall_collision,
                  paddle_collision, score_event);

        repeat (8) @(posedge pixel_clk);
        @(negedge pixel_clk);
        reset = 0;
        // The FSM samples start only at a frame boundary. Hold it until the
        // next frame tick, with a full-frame pulse to avoid delta-cycle races.
        wait (game_state == 3'd1);
        start = 1;
        repeat (FRAME_CLOCKS + 2) @(posedge pixel_clk);
        @(negedge pixel_clk);
        start = 0;
    end
endmodule
