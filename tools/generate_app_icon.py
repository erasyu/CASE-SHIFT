#!/usr/bin/env python3
"""Windows BMP-in-ICO + PNG app icon (sizes Godot/rcedit expect)."""
from __future__ import annotations

import struct
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT_PNG = ROOT / "assets" / "night" / "ui" / "app_icon.png"
OUT_ICO = ROOT / "icon.ico"


def font(size: int):
	for name in ("C:/Windows/Fonts/georgia.ttf", "C:/Windows/Fonts/arialbd.ttf"):
		p = Path(name)
		if p.exists():
			return ImageFont.truetype(str(p), size)
	return ImageFont.load_default()


def make(size: int) -> Image.Image:
	img = Image.new("RGBA", (size, size), (24, 33, 43, 255))
	d = ImageDraw.Draw(img)
	m = max(2, size // 16)
	d.rectangle((m, m, size - m - 1, size - m - 1), outline=(240, 189, 128, 255), width=max(1, size // 32))
	d.rectangle(
		(int(size * 0.22), int(size * 0.28), int(size * 0.78), int(size * 0.72)),
		fill=(38, 54, 64, 255),
		outline=(168, 205, 196, 255),
	)
	f = font(max(10, size // 3))
	bbox = d.textbbox((0, 0), "C/S", font=f)
	tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
	d.text(((size - tw) / 2, (size - th) / 2 - size * 0.02), "C/S", font=f, fill=(230, 229, 206, 255))
	return img


def bmp_xor_and(img: Image.Image) -> bytes:
	w, h = img.size
	pixels = img.load()
	xor = bytearray()
	for y in range(h - 1, -1, -1):
		for x in range(w):
			r, g, b, a = pixels[x, y]
			xor += bytes((b, g, r, a))
	and_row = ((w + 31) // 32) * 4
	and_mask = bytes(and_row * h)
	header = struct.pack("<IIIHHIIIIII", 40, w, h * 2, 1, 32, 0, len(xor), 0, 0, 0, 0)
	return header + bytes(xor) + and_mask


def write_ico(path: Path, images: list[Image.Image]) -> None:
	blobs = [bmp_xor_and(im) for im in images]
	n = len(images)
	header = struct.pack("<HHH", 0, 1, n)
	entries = b""
	offset = 6 + 16 * n
	data = b""
	for im, blob in zip(images, blobs):
		s = im.width
		w = 0 if s >= 256 else s
		h = 0 if s >= 256 else s
		entries += struct.pack("<BBBBHHII", w, h, 0, 0, 1, 32, len(blob), offset)
		data += blob
		offset += len(blob)
	path.write_bytes(header + entries + data)


def main() -> None:
	OUT_PNG.parent.mkdir(parents=True, exist_ok=True)
	sizes = [16, 32, 48, 64, 128, 256]
	imgs = [make(s) for s in sizes]
	imgs[-1].save(OUT_PNG, optimize=True)
	write_ico(OUT_ICO, imgs)
	print("wrote", OUT_PNG.relative_to(ROOT), OUT_ICO.relative_to(ROOT), OUT_ICO.stat().st_size, "bytes")


if __name__ == "__main__":
	main()
