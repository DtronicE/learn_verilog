#!/usr/bin/env bash
set -eu

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="${ROOT_DIR}/build"
IVERILOG="${IVERILOG:-iverilog}"

cd "${ROOT_DIR}"
mkdir -p "${BUILD_DIR}" "${ROOT_DIR}/waveforms" "${ROOT_DIR}/frames"

if ! command -v "${IVERILOG}" >/dev/null 2>&1; then
    echo "Icarus Verilog compiler not found: ${IVERILOG}" >&2
    echo "Add it to PATH or set IVERILOG to its executable path." >&2
    exit 1
fi

"${IVERILOG}" -g2012 -Wall -s faraja_gpu_tb \
    -o "${BUILD_DIR}/faraja_gpu.vvp" \
    rtl/vga_timing.v \
    rtl/paddle.v \
    rtl/ball.v \
    rtl/collision.v \
    rtl/game_fsm.v \
    rtl/scoreboard.v \
    rtl/renderer.v \
    rtl/faraja_gpu_top.v \
    tb/faraja_gpu_tb.v

echo "Built ${BUILD_DIR}/faraja_gpu.vvp"
