#!/usr/bin/env python3
"""8-bit institutional pixel assets for CASE SHIFT (top-down, Y+ = south)."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1] / "assets" / "2d"
ROOT.mkdir(parents=True, exist_ok=True)

# Palette — Halden cold office
P = {
    "void": (30, 32, 36),
    "floor": (58, 62, 68),
    "floor2": (50, 54, 60),
    "wall": (38, 42, 48),
    "wall_hi": (72, 78, 86),
    "desk": (44, 48, 54),
    "crt": (32, 36, 40),
    "crt_glow": (88, 140, 132),
    "lamp": (200, 178, 120),
    "sign": (140, 68, 60),
    "wire": (180, 70, 64),
    "skin": (196, 168, 140),
    "skin2": (168, 140, 116),
    "suit": (52, 58, 72),
    "suit2": (68, 74, 88),
    "coat": (92, 88, 96),
    "hair": (48, 42, 38),
    "hair2": (72, 62, 54),
    "shoe": (32, 32, 36),
    "badge": (220, 200, 120),
    "board": (56, 52, 48),
    "pin": (200, 60, 50),
    "cls": (180, 200, 210),
}


def room_shift() -> Image.Image:
    w, h = 960, 540
    im = Image.new("RGBA", (w, h), P["floor"])
    dr = ImageDraw.Draw(im)
    for y in range(0, h, 16):
        c = P["floor2"] if (y // 16) % 2 else P["floor"]
        dr.rectangle([0, y, w, y + 15], fill=c)
    # walls
    dr.rectangle([0, 0, w, 28], fill=P["wall"])
    dr.rectangle([0, 0, 28, h], fill=P["wall"])
    dr.rectangle([w - 28, 0, w, h], fill=P["wall"])
    # desks
    dr.rectangle([120, 180, 320, 260], fill=P["desk"])
    dr.rectangle([140, 120, 220, 175], fill=P["crt"])
    dr.rectangle([150, 128, 205, 165], fill=P["crt_glow"])
    dr.rectangle([400, 160, 600, 240], fill=P["desk"])
    dr.rectangle([420, 100, 500, 155], fill=P["crt"])
    # east door to archive hint
    dr.rectangle([w - 32, 220, w, 320], fill=P["wall_hi"])
    # west door interview
    dr.rectangle([0, 220, 28, 320], fill=P["wall_hi"])
    dr.text((36, 36), "SHIFT B", fill=P["wall_hi"])
    return im


def room_interview() -> Image.Image:
    w, h = 960, 540
    im = Image.new("RGBA", (w, h), P["floor"])
    dr = ImageDraw.Draw(im)
    for x in range(0, w, 16):
        dr.line([(x, 0), (x, h)], fill=P["floor2"], width=1)
    dr.rectangle([0, 0, w, 32], fill=P["wall"])
    dr.rectangle([360, 280, 600, 320], fill=P["desk"])
    dr.rectangle([200, 160, 280, 280], fill=P["lamp"])
    dr.ellipse([210, 120, 270, 180], fill=P["lamp"], outline=P["wire"])
    dr.rectangle([700, 80, 760, 120], fill=P["sign"])
    dr.text((36, 36), "INTERVIEW 2", fill=P["lamp"])
    return im


def room_archive() -> Image.Image:
    w, h = 960, 540
    im = Image.new("RGBA", (w, h), P["floor2"])
    dr = ImageDraw.Draw(im)
    dr.rectangle([40, 60, 340, 240], fill=P["board"])
    for i in range(6):
        dr.rectangle([60 + i * 38, 80, 88 + i * 38, 130], fill=P["wall_hi"])
        dr.ellipse([70 + i * 38, 72, 78 + i * 38, 80], fill=P["pin"])
    dr.rectangle([400, 300, 620, 420], fill=P["desk"])
    dr.rectangle([430, 220, 540, 300], fill=P["crt"])
    dr.rectangle([440, 228, 525, 288], fill=P["crt_glow"])
    dr.rectangle([720, 100, 860, 400], fill=P["cls"])
    dr.rectangle([740, 120, 840, 200], fill=P["wall"])
    dr.text((36, 36), "ARCHIVE / CLS-7", fill=P["cls"])
    return im


def draw_mini_person(im: Image.Image, ox: int, oy: int, suit: tuple, hair: tuple, facing: str) -> None:
    """16x20 cell, facing: down/left/right/up in top-down."""
    dr = ImageDraw.Draw(im)
    # shadow
    dr.rectangle([ox + 3, oy + 17, ox + 12, oy + 19], fill=(0, 0, 0, 80))
    # body
    dr.rectangle([ox + 4, oy + 8, ox + 11, oy + 16], fill=suit)
    dr.rectangle([ox + 5, oy + 9, ox + 6, oy + 11], fill=P["badge"])
    # head
    dr.rectangle([ox + 4, oy + 2, ox + 11, oy + 8], fill=P["skin"])
    dr.rectangle([ox + 4, oy + 2, ox + 11, oy + 5], fill=hair)
    if facing == "down":
        dr.rectangle([ox + 5, oy + 6, ox + 6, oy + 7], fill=(40, 40, 48))
        dr.rectangle([ox + 9, oy + 6, ox + 10, oy + 7], fill=(40, 40, 48))
    elif facing == "up":
        dr.rectangle([ox + 5, oy + 14, ox + 10, oy + 16], fill=P["shoe"])
    elif facing == "left":
        dr.rectangle([ox + 3, oy + 9, ox + 5, oy + 14], fill=suit)
        dr.rectangle([ox + 5, oy + 5, ox + 7, oy + 7], fill=(40, 40, 48))
    else:  # right
        dr.rectangle([ox + 10, oy + 9, ox + 12, oy + 14], fill=suit)
        dr.rectangle([ox + 8, oy + 5, ox + 10, oy + 7], fill=(40, 40, 48))


def char_sheet(name: str, suit: tuple, hair: tuple) -> None:
    fw, fh = 16, 20
    dirs = ["down", "left", "right", "up"]
    sheet = Image.new("RGBA", (fw * 4, fh * 4), (0, 0, 0, 0))
    for row, facing in enumerate(dirs):
        for col in range(4):
            ox, oy = col * fw, row * fh
            # walk bob
            bob = col % 2
            draw_mini_person(sheet, ox, oy - bob, suit, hair, facing)
    out = ROOT / "chars" / f"{name}_sheet.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out)
    print("wrote", out)


def hotspot() -> None:
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    dr.ellipse([2, 2, 13, 13], fill=P["pin"], outline=P["wire"])
    im.save(ROOT / "hotspot.png")
    print("wrote hotspot")


def main() -> None:
    rooms = ROOT / "rooms"
    rooms.mkdir(parents=True, exist_ok=True)
    room_shift().save(rooms / "shift_floor.png")
    room_interview().save(rooms / "interview2.png")
    room_archive().save(rooms / "archive_cls.png")
    print("wrote rooms")
    char_sheet("analyst", P["suit2"], P["hair"])
    char_sheet("clara", P["coat"], P["hair2"])
    char_sheet("owen", P["suit"], P["hair"])
    char_sheet("elliot", P["suit2"], P["hair2"])
    hotspot()
    # wing composite for optional bg
    wing = Image.new("RGBA", (960 * 3, 540), P["void"])
    wing.paste(room_interview(), (0, 0))
    wing.paste(room_shift(), (960, 0))
    wing.paste(room_archive(), (1920, 0))
    wing.save(ROOT / "wing_b_strip.png")
    print("done")


if __name__ == "__main__":
    main()