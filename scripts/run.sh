#!/usr/bin/env bash
set -eu

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="${ROOT_DIR}/build"
RAW_FRAMES="${BUILD_DIR}/frames.rgb"
VVP="${VVP:-vvp}"

bash "${ROOT_DIR}/scripts/build.sh"
cd "${ROOT_DIR}"

if ! command -v "${VVP}" >/dev/null 2>&1; then
    echo "Icarus Verilog runtime not found: ${VVP}" >&2
    echo "Add it to PATH or set VVP to its executable path." >&2
    exit 1
fi

"${VVP}" "${BUILD_DIR}/faraja_gpu.vvp" "+FRAME_FILE=${RAW_FRAMES}"

if [ -n "${PYTHON:-}" ]; then
    PYTHON_CMD="${PYTHON}"
elif command -v python >/dev/null 2>&1 \
        && python --version >/dev/null 2>&1; then
    PYTHON_CMD=python
elif command -v python3 >/dev/null 2>&1 \
        && python3 --version >/dev/null 2>&1; then
    PYTHON_CMD=python3
else
    echo "Python 3 is required to convert the RGB stream into PPM frames." >&2
    echo "Add it to PATH or set PYTHON to its executable path." >&2
    exit 1
fi

"${PYTHON_CMD}" "${ROOT_DIR}/scripts/generate_frames.py" \
    --input "${RAW_FRAMES}" \
    --width 160 \
    --height 120 \
    --output-dir "${ROOT_DIR}/frames"
