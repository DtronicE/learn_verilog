# FarajaGPU Architecture

FarajaGPU is a small, simulation-first 2D graphics system. It uses Verilog
modules to generate a raster, update a Pong game, decide each pixel's color,
and export complete images without requiring an FPGA.

## Pipeline

```text
  Game FSM + scoreboard
           |
           v
  Ball and paddle state -----> collision engine
           |                         |
           +------------+------------+
                        v
              Object pixel tests
                        |
                        v
                 RGB renderer
                        |
             pixel_x / pixel_y / RGB
                        v
          Testbench frame-stream capture
                        |
                        v
              Python P6 PPM images
```

The simulation shares one pixel clock. The raster advances every clock; game
positions, paddle inputs, scores, and state advance only on `frame_tick`, once
per complete raster. That separation gives game motion a predictable frame
rate while still evaluating every visible pixel.

## Raster timing

[`rtl/vga_timing.v`](../rtl/vga_timing.v) counts horizontal pixel clocks and
vertical lines. Visible dimensions, front porches, sync widths, and back
porches are independent parameters. Defaults are 640 by 480 with totals of
800 by 525. Horizontal and vertical sync pulses are active low. Pixel
coordinates are local to the visible image; `visible_area` qualifies them.

The testbench uses the same module with 160 by 120 visible pixels and shorter
porches. This keeps the exported images useful while reducing simulation time.

## Game and object logic

- [`rtl/game_fsm.v`](../rtl/game_fsm.v) uses named binary states for reset,
  idle, serve, play, and each winner. It advances on frame boundaries.
- [`rtl/scoreboard.v`](../rtl/scoreboard.v) saturates scores at its parameter
  (10 by default) and latches winner flags.
- [`rtl/paddle.v`](../rtl/paddle.v) is a reusable rectangle membership test.
  The top level instantiates it at both player positions.
- [`rtl/ball.v`](../rtl/ball.v) stores the ball's position and signed velocity
  and also tests whether a raster pixel lies inside its rectangle.
- [`rtl/collision.v`](../rtl/collision.v) predicts the next ball position,
  clamps it to the playfield, reverses direction on walls and paddles, and
  reports a point when the ball crosses a side boundary.

The left paddle belongs to player 1. A ball exiting the right side scores for
player 1; a ball exiting the left side scores for player 2. Paddle-hit height
selects the sign of the outgoing vertical velocity.

## Rendering and top-level wiring

[`rtl/renderer.v`](../rtl/renderer.v) combines paddle, ball, center-line, and
score glyph hits into 8-bit red, green, and blue channels. It emits black
outside the visible region. Score digits use a small 3-by-5 bitmap font scaled
for the selected resolution.

[`rtl/faraja_gpu_top.v`](../rtl/faraja_gpu_top.v) connects timing, game state,
object generation, collision handling, the scoreboard, and the renderer. Its
parameters let the same design run at the standard 640-by-480 geometry or at
the compact simulation geometry.

## Simulation and frame export

[`tb/faraja_gpu_tb.v`](../tb/faraja_gpu_tb.v) drives the pixel clock and reset,
starts a game, steers both paddles with simple automatic policies, and checks
that a simulation exercises wall, paddle, and scoring events. It dumps only
game-level signals to
[`waveforms/faraja_gpu.vcd`](../waveforms/faraja_gpu.vcd), avoiding a huge
per-pixel waveform, and writes visible RGB bytes in raster order.

[`scripts/generate_frames.py`](../scripts/generate_frames.py) validates the
raw stream size and writes one binary P6 PPM file per frame. Each image starts
with a PPM header followed by exactly `width * height * 3` RGB bytes. The
converter uses only the Python standard library.

## Extension points

The raster and renderer are intentionally decoupled from Pong-specific game
state. Future games can replace the object/game modules while retaining the
timing and image-export flow. A sprite or tile-map engine can add more object
pixel-hit sources and priority rules in the renderer; a font module can
replace the compact score glyph function.
