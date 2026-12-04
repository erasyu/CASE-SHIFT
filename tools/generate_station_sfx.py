#!/usr/bin/env python3
import math
import random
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
            struct.pack("<h", max(-32767, min(32767, int(s)))) for s in samples
        )
        w.writeframes(frames)
    print(path.name, round(len(samples) / SR, 3))


def tone(freq: float, dur: float, amp: float = 0.25, fade: float = 0.02) -> list[float]:
    n = int(SR * dur)
    samples: list[float] = []
    for i in range(n):
        t = i / SR
        env = 1.0
        if t < fade:
            env = t / fade
        if t > dur - fade:
            env = max(0.0, (dur - t) / fade)
        samples.append(amp * 32767 * env * math.sin(2 * math.pi * freq * t))
    return samples


def noise(dur: float, amp: float = 0.15) -> list[float]:
    n = int(SR * dur)
    samples: list[float] = []
    for i in range(n):
        t = i / SR
        env = 1.0
        if t < 0.01:
            env = t / 0.01
        if t > dur - 0.03:
            env = max(0.0, (dur - t) / 0.03)
        samples.append(amp * 32767 * env * (random.random() * 2 - 1))
    return samples


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    write("cut", tone(880, 0.05, 0.2) + tone(440, 0.04, 0.12) + noise(0.03, 0.08))
    write("stitch", tone(220, 0.06, 0.18) + tone(330, 0.08, 0.16) + tone(440, 0.05, 0.1))
    write("export", tone(520, 0.07, 0.18) + tone(780, 0.09, 0.14))
    write("reject", tone(160, 0.12, 0.22) + tone(120, 0.16, 0.18) + noise(0.05, 0.1))
    write("pass", tone(440, 0.08, 0.16) + tone(660, 0.1, 0.14) + tone(880, 0.12, 0.1))
    write("door", tone(190, 0.04, 0.2) + noise(0.04, 0.12) + tone(140, 0.05, 0.15))
    write("mark", tone(600, 0.04, 0.14) + tone(600, 0.04, 0.1))
    print("ok")


if __name__ == "__main__":
    main()
