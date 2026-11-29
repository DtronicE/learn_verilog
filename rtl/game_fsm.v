// Frame-stepped game controller with explicit binary state encoding.
`timescale 1ns/1ps

module game_fsm #(
    parameter integer SERVE_FRAMES = 30
) (
    input  wire       pixel_clk,
    input  wire       reset,
    input  wire       frame_tick,
    input  wire       start,
    input  wire       point_scored,
    input  wire       player1_winner,
    input  wire       player2_winner,
    output reg  [2:0] state,
    output wire       game_active
);
    // Binary encoding keeps the educational state register compact while
    // naming every state explicitly for waveform inspection.
    localparam [2:0] RESET     = 3'd0;
    localparam [2:0] IDLE      = 3'd1;
    localparam [2:0] SERVE     = 3'd2;
    localparam [2:0] PLAYING   = 3'd3;
    localparam [2:0] PLAYER1_WIN = 3'd4;
    localparam [2:0] PLAYER2_WIN = 3'd5;

    reg [15:0] serve_count;

    assign game_active = (state == PLAYING);

    // Game state advances once per rendered frame, not once per pixel clock.
    always @(posedge pixel_clk) begin
        if (reset) begin
            state <= RESET;
            serve_count <= 0;
        end else if (frame_tick) begin
            case (state)
                RESET: begin
                    state <= IDLE;
                    serve_count <= 0;
                end
                IDLE: begin
                    if (start) begin
                        state <= SERVE;
                        serve_count <= 0;
                    end
                end
                SERVE: begin
                    if ((SERVE_FRAMES <= 1)
                            || (serve_count >= SERVE_FRAMES - 1)) begin
                        state <= PLAYING;
                        serve_count <= 0;
                    end else begin
                        serve_count <= serve_count + 1'b1;
                    end
                end
                PLAYING: begin
                    // A win takes precedence over an ordinary point so a
                    // score-limit event cannot be hidden by the serve state.
                    if (player1_winner) begin
                        state <= PLAYER1_WIN;
                    end else if (player2_winner) begin
                        state <= PLAYER2_WIN;
                    end else if (point_scored) begin
                        state <= SERVE;
                        serve_count <= 0;
                    end
                end
                PLAYER1_WIN: state <= PLAYER1_WIN;
                PLAYER2_WIN: state <= PLAYER2_WIN;
                default: begin
                    state <= RESET;
                    serve_count <= 0;
                end
            endcase
        end
    end
endmodule
