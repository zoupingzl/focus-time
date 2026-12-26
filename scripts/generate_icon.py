#!/usr/bin/env python3
"""Generate the 1024x1024 app icon using only the Python standard library.

The repository is pushed as text-only, so the binary PNG is generated
at build time (locally or in CI) instead of being committed.
"""
import math
import struct
import zlib
from pathlib import Path

S = 1024
CX = CY = S // 2
R = 380
BG = (255, 248, 240)
SECTOR = (255, 107, 74)
DARK = (50, 42, 38)


def pixel(x: int, y: int):
    dx, dy = x - CX, y - CY
    dist = math.hypot(dx, dy)
    # Angle clockwise from 12 o'clock, 0..360
    angle = (math.degrees(math.atan2(dx, -dy)) + 360) % 360

    # Minute ticks
    tick = angle / 6
    nearest = round(tick)
    if abs(tick - nearest) * 6 < (1.6 if nearest % 5 == 0 else 0.9):
        inner = R + 28
        outer = R + (62 if nearest % 5 == 0 else 44)
        if inner <= dist <= outer:
            return DARK

    # Hand pointing at 25 minutes (150 degrees)
    hand_angle = 150
    diff = abs((angle - hand_angle + 180) % 360 - 180)
    if dist < R - 30 and diff < 2.2:
        return DARK
    if dist < 34:
        return DARK

    # Sector for 25 minutes
    if dist <= R and angle <= 150:
        return SECTOR
    return BG


def write_png(path: Path) -> None:
    raw = bytearray()
    for y in range(S):
        raw.append(0)  # filter: none
        for x in range(S):
            raw.extend(pixel(x, y))

    def chunk(tag: bytes, data: bytes) -> bytes:
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", S, S, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 6))
    png += chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


if __name__ == "__main__":
    out = Path(__file__).resolve().parent.parent / (
        "FocusRing/Assets.xcassets/AppIcon.appiconset/icon-1024.png"
    )
    write_png(out)
    print(f"icon written to {out}")
