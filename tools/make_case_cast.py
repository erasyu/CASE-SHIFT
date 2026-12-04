"""Vera (sprite + portrait) and Mara (portrait), repainted from Clara's frames.

    python tools/make_case_cast.py
"""
import colorsys
from pathlib import Path

from PIL import Image, ImageDraw

CAST = Path(__file__).resolve().parent.parent / "assets" / "night" / "cast"


def repaint(im, hair, cloth, skin_warm=0.0):
    px = im.load()
    out = im.copy()
    q = out.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
            local_y = y % (64 if im.height == 64 else 32)
            head = local_y < (46 if im.height == 64 else 11)
            if head and l < 0.36 and (h > 0.9 or h < 0.06 or s < 0.2):
                v = min(1.0, l * hair[3])
                q[x, y] = (int(hair[0] * v), int(hair[1] * v), int(hair[2] * v), a)
            elif not head and (h > 0.82 or h < 0.0):
                q[x, y] = (min(255, int(cloth[0] * l * 2)), min(255, int(cloth[1] * l * 2)), min(255, int(cloth[2] * l * 2)), a)
            elif skin_warm and 0.0 <= h < 0.09 and l > 0.4:
                q[x, y] = (min(255, int(r * (1 + skin_warm))), g, int(b * (1 - skin_warm)), a)
    return out


def mara_cap(im):
    draw = ImageDraw.Draw(im)
    for i in range(3):
        ox = i * 64
        draw.rectangle([ox + 17, 6, ox + 46, 15], fill=(222, 220, 200, 255))
        draw.rectangle([ox + 21, 2, ox + 42, 6], fill=(236, 234, 214, 255))
        draw.rectangle([ox + 17, 14, ox + 46, 16], fill=(168, 176, 164, 255))
    return im


def main():
    for state in ["idle", "walk", "work"]:
        src = Image.open(CAST / f"clara_{state}.png").convert("RGBA")
        repaint(src, (215, 214, 205, 2.6), (74, 122, 112)).save(CAST / f"vera_{state}.png")
    face = Image.open(CAST / "clara_portrait.png").convert("RGBA")
    repaint(face, (210, 210, 202, 2.5), (78, 128, 118)).save(CAST / "vera_portrait.png")
    mara_cap(repaint(face, (150, 88, 52, 2.4), (190, 168, 130), 0.08)).save(CAST / "mara_portrait.png")
    print("vera + mara written")


if __name__ == "__main__":
    main()
