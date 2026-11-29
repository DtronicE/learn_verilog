# FarajaGPU User Guide

This guide explains how to simulate Pong, view the generated game in a window,
inspect its waveform, and troubleshoot common Windows setup issues. No FPGA
board is required.

## Requirements

- Windows 10/11, Linux, or macOS
- Python 3 with Tk support (Python's standard Windows installer normally
  includes Tk)
- Icarus Verilog (`iverilog` and `vvp`) to regenerate the simulation output
- Git Bash or WSL to run the supplied `.sh` simulation scripts on Windows
- GTKWave to inspect the optional waveform

The GUI and PPM converter use only Python's standard library. The GUI reads
the `.ppm` images; it does not require Pillow, a web browser, or an FPGA.

## Quick start on Windows PowerShell

Open the repository folder in VS Code, choose **Terminal → New Terminal**, and
use PowerShell. From the repository root (`C:\Users\user\Desktop\drivers`),
launch the viewer:

```powershell
python .\scripts\faraja_viewer.py
```

The FarajaGPU window opens on the generated frames in `frames\`. Press
**Play** to watch the game. Use **Previous**, **Next**, or the timeline to
inspect a frame; select a speed from the menu; press **Space** to play/pause,
or the left/right arrow keys to step. **Reload** re-reads the current folder,
and **Choose folder…** opens another folder of PPM frames.

If `python` is not on PowerShell's `PATH`, invoke your Python executable
directly. For example:

```powershell
& 'C:\Python315\python.exe' .\scripts\faraja_viewer.py
```

To check that the viewer can open the current frame set and then exit:

```powershell
python .\scripts\faraja_viewer.py --smoke-test
```

It reports the number of frames it loaded. This command checks the GUI
initialization and image loading; omit `--smoke-test` to open the interactive
window.

## Regenerate the Pong frames

If a previous local run has already generated frames in the ignored `frames\`
directory, start with the viewer. Otherwise, generate the frames first. To run
the simulation on Windows, use Git Bash (not PowerShell syntax inside a Bash
terminal).
In a PowerShell terminal, this one-line command starts the installed Git Bash
and passes the local Icarus and Python executable paths:

```powershell
& 'C:\PortableGit\bin\bash.exe' -lc 'cd /c/Users/user/Desktop/drivers && IVERILOG=/c/iverilog/bin/iverilog.exe VVP=/c/iverilog/bin/vvp.exe PYTHON=/c/Python315/python.exe bash scripts/run.sh'
```

If Git Bash, Icarus Verilog, or Python is installed elsewhere, change the
corresponding executable path. The path after `cd /c/` is the Git Bash form
of the repository's Windows path. To run from an actual Git Bash terminal,
use Git Bash path syntax and environment-variable assignments:

```bash
cd /c/Users/user/Desktop/drivers
IVERILOG=/c/iverilog/bin/iverilog.exe \
VVP=/c/iverilog/bin/vvp.exe \
PYTHON=/c/Python315/python.exe \
bash scripts/run.sh
```

The run script compiles the Verilog design, simulates 120 frames, checks that
gameplay includes wall and paddle collisions and scoring, saves the waveform,
and converts the RGB stream to PPM images. On success, the simulation reports
event counts and score, followed by a message that it wrote 120 PPM frames.
After simulation completes, the open viewer can update using **Reload**.

## Output files

| Path | Purpose |
|---|---|
| `frames\frame000.ppm`, … | One playable image file per rendered frame |
| `build\frames.rgb` | Raw row-major RGB bytes captured from the simulated raster |
| `build\faraja_gpu.vvp` | Compiled Icarus Verilog simulation |
| `waveforms\faraja_gpu.vcd` | Game-level signals for GTKWave |

Build and image output directories are ignored by Git and can be recreated by
running the simulation. Each image is a portable binary P6 PPM file; other
image viewers can open it or convert it to PNG/GIF.

## Browse the waveform

Open a terminal with GTKWave on `PATH` and run:

```powershell
gtkwave .\waveforms\faraja_gpu.vcd
```

The waveform contains game state, frame tick, ball and paddle positions,
scores, collision pulses, and point events. It intentionally does not dump
every pixel/color change, so the file stays small and useful for learning.

## Troubleshooting

### The viewer says no PPM frames were found

Confirm that the repository's `frames\` folder contains files such as
`frame000.ppm`. Run the simulation workflow above, then press **Reload** in
the viewer. If your frames are elsewhere, click **Choose folder…**.

### PowerShell reports that `cd /c/...` does not exist

`/c/...` is Git Bash path syntax, not PowerShell syntax. Use the complete
PowerShell command above to start `C:\PortableGit\bin\bash.exe`, or open a
Git Bash terminal before entering Bash commands.

### PowerShell treats `IVERILOG=/c/...` as a command

`NAME=value command` sets environment variables in Bash, not PowerShell. Use
the one-line PowerShell command above, or switch the terminal to Git Bash.
In PowerShell, environment variables use `$env:NAME = 'value'`.

### Bash reports `$'\r': command not found`

The shell scripts must have LF line endings. The repository's
`.gitattributes` marks shell scripts as LF; update the checkout after fetching
the latest commit if an old copy still has incompatible line endings.

### The viewer cannot create a Tk window

Use a regular desktop Python installation that includes Tk support; avoid
headless Python builds. On Windows, run `python -m tkinter` to check that Tk is
available. On a headless Linux machine, run the viewer in a graphical desktop
session.
