# Faeli-GPU

Faeli-GPU is a miniature, educational 2D graphics processor written in
Verilog. Its first demo is a Pong game rendered completely in hardware-style
RTL and simulated without an FPGA.

The project is designed to run with Icarus Verilog, Verilator, GTKWave, and
Python 3. Icarus Verilog drives the included end-to-end simulation and image
export; Verilator can be used for additional linting, and GTKWave can inspect
the generated game-level waveform.

## Why Faeli-GPU exists

The project makes graphics and game logic concrete at the level of counters,
state machines, rectangles, collisions, and pixel colors. It is intentionally
small enough to study module by module while still demonstrating a complete
raster-to-image pipeline.

## Simplified graphics pipeline

```text
Game logic -> object state -> collision checks -> pixel renderer
                                                |
                                                v
                                  RGB raster -> frame buffer stream
                                                |
                                                v
                                         PPM images
```

This is a teaching model, not a commercial GPU: the renderer evaluates the
current pixel against game objects, while the testbench captures the RGB
stream as complete frames.

## Build and run

Requirements: Icarus Verilog (`iverilog` and `vvp`) and Python 3. The shell
scripts can be run from Git Bash, WSL, or another Bash environment. Ensure
Icarus Verilog and Python 3 are on that environment's `PATH`.

```sh
bash scripts/build.sh
bash scripts/run.sh
```

`build.sh` compiles the complete design and testbench. `run.sh` runs the
simulation, writes `waveforms/faraja_gpu.vcd` and `build/frames.rgb`, then
converts the raw stream into `frames/frame000.ppm`, `frames/frame001.ppm`,
and subsequent images.

If a tool is installed outside `PATH`, provide its executable path when
running the script. For example, from Git Bash on Windows:

```sh
IVERILOG=/c/iverilog/bin/iverilog.exe \
VVP=/c/iverilog/bin/vvp.exe \
PYTHON=/c/Python315/python.exe \
bash scripts/run.sh
```

For manual compile/run:

```sh
mkdir -p build waveforms frames
iverilog -g2012 -Wall -s faraja_gpu_tb -o build/faraja_gpu.vvp \
  rtl/vga_timing.v rtl/paddle.v rtl/ball.v rtl/collision.v \
  rtl/game_fsm.v rtl/scoreboard.v rtl/renderer.v \
  rtl/faraja_gpu_top.v tb/faraja_gpu_tb.v
vvp build/faraja_gpu.vvp +FRAME_FILE=build/frames.rgb
python3 scripts/generate_frames.py \
  --input build/frames.rgb --width 160 --height 120 --output-dir frames
```

Open the waveform with:

```sh
gtkwave waveforms/faraja_gpu.vcd
```

Optional Verilator lint:

```sh
verilator --lint-only --timing -Wall \
  rtl/vga_timing.v rtl/paddle.v rtl/ball.v rtl/collision.v \
  rtl/game_fsm.v rtl/scoreboard.v rtl/renderer.v rtl/faraja_gpu_top.v
```

The default top-level raster parameters are 640 by 480. The testbench uses a
smaller parameterized raster to make full-game simulation faster; the emitted
PPM dimensions match that simulation raster.

## See the game (desktop GUI)

After running the simulation, launch the built-in Python frame viewer from
PowerShell:

```powershell
python .\scripts\faraja_viewer.py
```

The window plays the generated images with play/pause, frame stepping,
timeline seeking, adjustable speed, and frame-folder selection. It uses
Python's standard-library Tk GUI and does not need extra packages. Use
**Reload** after generating a new set of frames. See the
[Windows and desktop user guide](docs/user-guide.md) for exact PowerShell
simulation commands, setup notes, and troubleshooting.

Check that the GUI can load all current PPMs without leaving the window open:

```powershell
python .\scripts\faraja_viewer.py --smoke-test
```

## Module guide

| File | Responsibility |
|---|---|
| [`rtl/vga_timing.v`](rtl/vga_timing.v) | Parameterized pixel coordinates, blanking, sync, and frame tick |
| [`rtl/paddle.v`](rtl/paddle.v) | Reusable paddle rectangle pixel test |
| [`rtl/ball.v`](rtl/ball.v) | Ball position, velocity, and pixel test |
| [`rtl/collision.v`](rtl/collision.v) | Wall/paddle collision response and point events |
| [`rtl/game_fsm.v`](rtl/game_fsm.v) | Reset, idle, serve, play, and winner states |
| [`rtl/scoreboard.v`](rtl/scoreboard.v) | Saturating scores and winner detection |
| [`rtl/renderer.v`](rtl/renderer.v) | RGB composition, center line, and score glyphs |
| [`rtl/faraja_gpu_top.v`](rtl/faraja_gpu_top.v) | Complete hardware module integration |
| [`tb/faraja_gpu_tb.v`](tb/faraja_gpu_tb.v) | Automated gameplay, assertions, VCD, and raw RGB capture |

More detail is in [`docs/architecture.md`](docs/architecture.md).

## Learning outcomes

- Raster timing, visible-area qualification, and frame boundaries
- Combinational rendering and reusable RTL modules
- Finite-state machines and frame-stepped game state
- Signed velocity, collision prediction, and score events
- Testbench-driven simulation, waveform inspection, and PPM export
- Parameterized designs that scale from a fast simulation to 640-by-480 timing

## Roadmap

1. Faeli-GPU V1: Pong and the reusable raster pipeline
2. V2: Snake
3. V3: Tetris
4. V4: Sprite engine
5. V5: Tile-map engine
6. V6: Hardware font renderer
7. V7: Simple 2D console
8. V8: Tiny retro game system

## Verilog learning examples

The original standalone examples remain available at the repository root.
Suggested order: `and_gate.v`, `02_operators.v`, `03_always_comb.v`,
`04_conditional.v`, `05_case.v`, `06_flip_flop.v`, `07_counter.v`,
`08_shift_register.v`, `09_fsm.v`, `10_parameters_generate.v`, and
`11_testbench.v`.
