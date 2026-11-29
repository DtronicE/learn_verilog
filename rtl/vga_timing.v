// Parameterized raster timing for a conventional active-low VGA-style display.
// The default parameters describe conventional 640x480 VGA raster geometry.
`timescale 1ns/1ps

module vga_timing #(
    parameter integer H_VISIBLE      = 640,
    parameter integer H_FRONT_PORCH  = 16,
    parameter integer H_SYNC_WIDTH   = 96,
    parameter integer H_BACK_PORCH   = 48,
    parameter integer V_VISIBLE      = 480,
    parameter integer V_FRONT_PORCH  = 10,
    parameter integer V_SYNC_WIDTH   = 2,
    parameter integer V_BACK_PORCH   = 33
) (
    input  wire        pixel_clk,
    input  wire        reset,
    output reg  [10:0] pixel_x,
    output reg  [10:0] pixel_y,
    output reg         visible_area,
    output reg         hsync,
    output reg         vsync,
    output wire        frame_tick
);
    // Eleven bits cover the default totals (800 clocks by 525 lines).
    localparam integer H_TOTAL = H_VISIBLE + H_FRONT_PORCH
                               + H_SYNC_WIDTH + H_BACK_PORCH;
    localparam integer V_TOTAL = V_VISIBLE + V_FRONT_PORCH
                               + V_SYNC_WIDTH + V_BACK_PORCH;
    localparam integer H_SYNC_START = H_VISIBLE + H_FRONT_PORCH;
    localparam integer H_SYNC_END   = H_SYNC_START + H_SYNC_WIDTH;
    localparam integer V_SYNC_START = V_VISIBLE + V_FRONT_PORCH;
    localparam integer V_SYNC_END   = V_SYNC_START + V_SYNC_WIDTH;

    reg [10:0] horizontal_count;
    reg [10:0] vertical_count;

    // This pulse marks the first pixel-clock of each complete raster.
    assign frame_tick = (horizontal_count == 0) && (vertical_count == 0);

    // Advance the horizontal counter every pixel clock and the vertical
    // counter only when a complete line has elapsed.
    always @(posedge pixel_clk) begin
        if (reset) begin
            horizontal_count <= 0;
            vertical_count   <= 0;
        end else if (horizontal_count == H_TOTAL - 1) begin
            horizontal_count <= 0;
            if (vertical_count == V_TOTAL - 1)
                vertical_count <= 0;
            else
                vertical_count <= vertical_count + 1'b1;
        end else begin
            horizontal_count <= horizontal_count + 1'b1;
        end
    end

    // Coordinates are local to the visible image. During blanking they are
    // zero and must be ignored; visible_area is the validity qualifier.
    always @* begin
        visible_area = (horizontal_count < H_VISIBLE)
                    && (vertical_count < V_VISIBLE);
        pixel_x = 0;
        pixel_y = 0;
        if (horizontal_count < H_VISIBLE)
            pixel_x = horizontal_count;
        if (vertical_count < V_VISIBLE)
            pixel_y = vertical_count;

        // VGA sync pulses are active low and occur after the front porches.
        hsync = !((horizontal_count >= H_SYNC_START)
               && (horizontal_count < H_SYNC_END));
        vsync = !((vertical_count >= V_SYNC_START)
               && (vertical_count < V_SYNC_END));
    end
endmodule
