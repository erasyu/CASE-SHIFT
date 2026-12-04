#!/usr/bin/env python3
"""Build a short store trailer MP4 from LOCK concept frames (no ffmpeg binary required if imageio-ffmpeg present)."""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
CONCEPT = ROOT / "docs" / "concept"
OUT = ROOT / "build" / "store"
SIZE = (1280, 720)
HOLD = 45  # frames @ 15fps ≈ 3s


def font(size: int):
    for name in ("C:/Windows/Fonts/georgia.ttf", "C:/Windows/Fonts/arial.ttf"):
        if Path(name).exists():
            return ImageFont.truetype(name, size)
    return ImageFont.load_default()


def frame(path: Path, title: str, sub: str) -> Image.Image:
    base = ImageOps.fit(Image.open(path).convert("RGB"), SIZE, method=Image.Resampling.LANCZOS)
    overlay = Image.new("RGBA", SIZE, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    for y in range(160):
        d.line([(0, y), (SIZE[0], y)], fill=(10, 14, 20, int(160 * (1 - y / 160))))
    d.text((48, 36), "CASE / SHIFT", font=font(36), fill=(240, 189, 128, 255))
    d.text((48, 88), title, font=font(48), fill=(230, 229, 206, 255))
    d.text((48, 150), sub, font=font(22), fill=(168, 205, 196, 255))
    d.rectangle((16, 16, SIZE[0] - 17, SIZE[1] - 17), outline=(240, 189, 128, 200), width=2)
    out = base.convert("RGBA")
    out.alpha_composite(overlay)
    return out.convert("RGB")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    shots = [
        (CONCEPT / "CA_space_shiftfloor_LOCK.jpg", "Ночная смена", "Wing B · Halden"),
        (CONCEPT / "CA_space_archive_cls_LOCK.jpg", "Проверка ленты", "CLS-7 still waiting"),
        (CONCEPT / "CA_space_interview2_LOCK.jpg", "Пять утр", "One signature each"),
    ]
    frames: list[Image.Image] = []
    for path, title, sub in shots:
        if not path.exists():
            continue
        img = frame(path, title, sub)
        frames.extend([img] * HOLD)
    if not frames:
        raise SystemExit("no frames")
    # GIF always
    gif_path = OUT / "trailer_1280x720.gif"
    frames[0].convert("P", palette=Image.ADAPTIVE, colors=64).save(
        gif_path,
        save_all=True,
        append_images=[f.convert("P", palette=Image.ADAPTIVE, colors=64) for f in frames[1::3]],
        duration=200,
        loop=0,
        optimize=True,
    )
    print("wrote", gif_path.relative_to(ROOT))
    mp4_path = OUT / "trailer_1280x720.mp4"
    try:
        import imageio.v2 as imageio
        import numpy as np

        writer = imageio.get_writer(str(mp4_path), fps=15, codec="libx264", quality=8)
        for f in frames:
            writer.append_data(np.asarray(f))
        writer.close()
        print("wrote", mp4_path.relative_to(ROOT))
    except Exception as exc:
        # Fallback: MJPEG avi via pure pillow sequence note
        print("mp4 skipped:", exc)
        print("use GIF or install imageio-ffmpeg")


if __name__ == "__main__":
    main()
