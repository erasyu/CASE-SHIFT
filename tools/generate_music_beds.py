#!/usr/bin/env python3
"""Soft institutional music beds — short seamless loops for CASE / SHIFT."""
import math
import struct
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets" / "night" / "audio"
SR = 22050


def write(name: str, samples: list[float]) -> None:
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = b"".join(
            struct.pack("<h", max(-32767, min(32767, int(s * 32767)))) for s in samples
        )
        w.writeframes(frames)
    print(path.name, round(len(samples) / SR, 2), "s")


def bed(seconds: float, roots: list[float], breath: float, shimmer: float) -> list[float]:
    n = int(SR * seconds)
    out: list[float] = []
    for i in range(n):
        t = i / SR
        # Equal power fade at loop ends
        edge = min(t, seconds - t, 0.6) / 0.6
        env = min(1.0, edge)
        s = 0.0
        for k, f in enumerate(roots):
            s += (0.12 / (1 + k * 0.35)) * math.sin(2 * math.pi * f * t + k)
            s += (0.04 / (1 + k)) * math.sin(2 * math.pi * (f * 1.5) * t)
        s += breath * 0.03 * math.sin(2 * math.pi * 0.08 * t)
        s += shimmer * 0.02 * math.sin(2 * math.pi * 660 * t) * math.sin(2 * math.pi * 0.15 * t)
        out.append(s * env * 0.55)
    return out


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    # Night courtyard — cold fifths
    write("music_night", bed(12.0, [110.0, 164.81, 220.0], 1.0, 0.4))
    # Duty floor — slightly warmer minor
    write("music_duty", bed(12.0, [123.47, 155.56, 185.0], 0.7, 0.2))
    # Dawn ending — rising soft major
    write("music_dawn", bed(14.0, [130.81, 196.0, 261.63], 0.5, 0.6))
    print("ok")


if __name__ == "__main__":
    main()
