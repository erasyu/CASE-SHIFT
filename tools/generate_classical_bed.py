#!/usr/bin/env python3
"""Calm classical-style piano + string pad loop (public-domain synthesis, not a recording)."""
from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets" / "night" / "audio"
SR = 22050
SECONDS = 36.0

# A minor nocturne-ish: Am – F – C – Em
CHORDS = [
    [220.00, 261.63, 329.63],  # A3 C4 E4
    [174.61, 220.00, 261.63],  # F3 A3 C4
    [130.81, 164.81, 196.00],  # C3 E3 G3
    [164.81, 196.00, 246.94],  # E3 G3 B3
]
MELODY = [659.25, 587.33, 523.25, 493.88, 440.00, 523.25, 587.33, 659.25]


def env_edge(t: float, total: float, fade: float = 1.2) -> float:
    return min(1.0, t / fade, (total - t) / fade, 1.0)


def soft_piano(freq: float, t: float, local: float) -> float:
    # Soft hammer: quick attack, long decay within note window
    a = min(1.0, local / 0.02)
    d = math.exp(-local * 1.6)
    partials = (
        math.sin(2 * math.pi * freq * t)
        + 0.35 * math.sin(2 * math.pi * freq * 2 * t)
        + 0.12 * math.sin(2 * math.pi * freq * 3 * t)
    )
    return partials * a * d * 0.22


def pad(freqs: list[float], t: float) -> float:
    s = 0.0
    for i, f in enumerate(freqs):
        s += (0.045 / (1 + i * 0.4)) * math.sin(2 * math.pi * f * t + i * 0.3)
        s += (0.02 / (1 + i)) * math.sin(2 * math.pi * (f * 0.5) * t)
    return s * (0.75 + 0.25 * math.sin(2 * math.pi * 0.05 * t))


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    n = int(SR * SECONDS)
    chord_len = SECONDS / len(CHORDS)
    note_len = chord_len / len(MELODY)
    samples: list[float] = []
    for i in range(n):
        t = i / SR
        ci = min(len(CHORDS) - 1, int(t / chord_len))
        local_chord = t - ci * chord_len
        ni = min(len(MELODY) - 1, int(local_chord / note_len))
        local_note = local_chord - ni * note_len
        s = pad(CHORDS[ci], t)
        s += soft_piano(MELODY[ni], t, local_note)
        # quiet fifth above every other phrase
        if ci % 2 == 0:
            s += soft_piano(MELODY[ni] * 0.5, t, local_note) * 0.35
        s *= env_edge(t, SECONDS) * 0.7
        samples.append(max(-1.0, min(1.0, s)))
    path = OUT / "music_classical.wav"
    with wave.open(str(path), "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(
            b"".join(struct.pack("<h", int(s * 32767)) for s in samples)
        )
    print(path.name, round(len(samples) / SR, 2), "s")


if __name__ == "__main__":
    main()
