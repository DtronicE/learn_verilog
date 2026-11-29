// Saturating player scores with latched winner flags.
`timescale 1ns/1ps

module scoreboard #(
    parameter integer SCORE_LIMIT = 10
) (
    input  wire       pixel_clk,
    input  wire       reset,
    input  wire       frame_tick,
    input  wire       player1_point,
    input  wire       player2_point,
    output reg  [7:0] player1_score,
    output reg  [7:0] player2_score,
    output reg        player1_winner,
    output reg        player2_winner
);
    // Score pulses are sampled only on frame boundaries; the counters stop
    // at the configured limit and retain the result until reset.
    always @(posedge pixel_clk) begin
        if (reset) begin
            player1_score  <= 0;
            player2_score  <= 0;
            player1_winner <= 0;
            player2_winner <= 0;
        end else if (frame_tick) begin
            if (player1_point && !player1_winner) begin
                if (player1_score < SCORE_LIMIT) begin
                    player1_score <= player1_score + 1'b1;
                    if (player1_score >= SCORE_LIMIT - 1)
                        player1_winner <= 1;
                end
            end

            if (player2_point && !player2_winner) begin
                if (player2_score < SCORE_LIMIT) begin
                    player2_score <= player2_score + 1'b1;
                    if (player2_score >= SCORE_LIMIT - 1)
                        player2_winner <= 1;
                end
            end
        end
    end
endmodule
