#!/usr/bin/env python3
"""Convert a raw row-major RGB stream into one binary PPM per frame."""

import argparse
from pathlib import Path


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Convert simulation RGB bytes into P6 PPM frame images."
    )
    parser.add_argument("--input", type=Path, required=True, help="raw RGB file")
    parser.add_argument("--width", type=int, required=True, help="frame width")
    parser.add_argument("--height", type=int, required=True, help="frame height")
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=Path("frames"),
        help="directory for generated PPM images (default: frames)",
    )
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    if args.width <= 0 or args.height <= 0:
        raise SystemExit("frame width and height must be positive")
    if not args.input.is_file():
        raise SystemExit(f"raw RGB input does not exist: {args.input}")

    frame_bytes = args.width * args.height * 3
    raw_bytes = args.input.read_bytes()
    if len(raw_bytes) == 0:
        raise SystemExit(f"raw RGB input is empty: {args.input}")
    if len(raw_bytes) % frame_bytes:
        raise SystemExit(
            f"raw RGB input contains {len(raw_bytes)} bytes, not a whole "
            f"number of {frame_bytes}-byte frames"
        )

    args.output_dir.mkdir(parents=True, exist_ok=True)
    frame_count = len(raw_bytes) // frame_bytes
    header = f"P6\n{args.width} {args.height}\n255\n".encode("ascii")
    for frame_index in range(frame_count):
        start = frame_index * frame_bytes
        frame = raw_bytes[start : start + frame_bytes]
        output_path = args.output_dir / f"frame{frame_index:03d}.ppm"
        output_path.write_bytes(header + frame)

    print(f"Wrote {frame_count} PPM frames to {args.output_dir}")


if __name__ == "__main__":
    main()
