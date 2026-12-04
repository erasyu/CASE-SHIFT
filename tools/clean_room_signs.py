"""Erase baked English text from wing room PNGs (assets/night/world/<room>.png).

Russian captions are drawn in Godot (wing_b_2d.gd: _build_ru_signage) without
translucent masks, so nothing bleeds through. Originals are kept once in
assets-src/world_en/ (excluded from export).

    python tools/clean_room_signs.py
"""
from collections import Counter
from pathlib import Path
import shutil

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
WORLD = ROOT / "assets" / "night" / "world"
BACKUP = ROOT / "assets-src" / "world_en"
ROOMS = ["courtyard", "canteen", "lift", "shift", "copy", "gate", "interview", "archive", "cls", "lockers"]

# Wall sign rows on every interior room: "HALDEN / B-0x" and the English title.
INTERIOR_TEXT = [(52, 38, 222, 51), (28, 58, 222, 74)]
# Floor stencil "B / 0x  <NAME>" sits on transparent pixels over the floor layer.
INTERIOR_STENCIL = (466, 272, 606, 320)
EXTRA_TEXT = {
    "courtyard": [(40, 40, 210, 58), (590, 68, 622, 92)],
    "canteen": [(548, 42, 610, 78)],
    "gate": [(540, 66, 612, 96)],
    "interview": [(518, 46, 588, 72)],
}
EXTRA_CLEAR = {
    "courtyard": [(384, 234, 488, 274)],
}


def _dist(a, b):
    return sum(abs(int(x) - int(y)) for x, y in zip(a[:3], b[:3]))


def erase_text(im, rect, delta=60):
    """Per row: paint pixels far from the row's dominant colour with that colour."""
    px = im.load()
    x0, y0, x1, y1 = rect
    for y in range(y0, y1):
        row = [px[x, y] for x in range(x0, x1)]
        bg = Counter(row).most_common(1)[0][0]
        for x in range(x0, x1):
            if _dist(px[x, y], bg) > delta:
                px[x, y] = bg


def clear(im, rect):
    px = im.load()
    x0, y0, x1, y1 = rect
    for y in range(y0, y1):
        for x in range(x0, x1):
            px[x, y] = (0, 0, 0, 0)


def main():
    BACKUP.mkdir(parents=True, exist_ok=True)
    for room in ROOMS:
        src = WORLD / f"{room}.png"
        keep = BACKUP / f"{room}.png"
        if not keep.exists():
            shutil.copy2(src, keep)
        im = Image.open(keep).convert("RGBA")
        if room != "courtyard":
            for r in INTERIOR_TEXT:
                erase_text(im, r)
            clear(im, INTERIOR_STENCIL)
        for r in EXTRA_TEXT.get(room, []):
            erase_text(im, r)
        for r in EXTRA_CLEAR.get(room, []):
            clear(im, r)
        im.save(src)
        print("cleaned", src.relative_to(ROOT))
    clean_hatch()


def clean_hatch():
    """The serving hatch prop carries its own English lettering over the glass."""
    src = WORLD / "hatch.png"
    keep = BACKUP / "hatch.png"
    if not keep.exists():
        shutil.copy2(src, keep)
    im = Image.open(keep).convert("RGBA")
    px = im.load()
    for y in range(25, 33):
        for x in range(8, 70):
            above = px[x, 24]
            if _dist(px[x, y], above) > 40:
                px[x, y] = above
    im.save(src)
    print("cleaned", src.relative_to(ROOT))


if __name__ == "__main__":
    main()
