#!/usr/bin/env python3
"""Compose Steam/itch store capsules from locked concept art."""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
CONCEPT = ROOT / "docs" / "concept"
OUT = ROOT / "build" / "store"
PALETTE = {
    "ink": (24, 33, 43, 255),
    "paper": (230, 229, 206, 255),
    "amber": (240, 189, 128, 255),
    "jade": (168, 205, 196, 255),
    "veil": (12, 18, 24, 210),
}


def font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    for name in (
        "C:/Windows/Fonts/georgia.ttf",
        "C:/Windows/Fonts/georgiab.ttf",
        "C:/Windows/Fonts/segoeui.ttf",
        "C:/Windows/Fonts/arial.ttf",
    ):
        p = Path(name)
        if p.exists():
            return ImageFont.truetype(str(p), size)
    return ImageFont.load_default()


def load_scene(name: str) -> Image.Image:
    img = Image.open(CONCEPT / name).convert("RGB")
    return ImageOps.autocontrast(ImageEnhance.Color(img).enhance(0.85), cutoff=1)


def cover(src: Image.Image, size: tuple[int, int]) -> Image.Image:
    return ImageOps.fit(src, size, method=Image.Resampling.LANCZOS, centering=(0.45, 0.42))


def shade(base: Image.Image, top_heavy: bool = True) -> Image.Image:
    w, h = base.size
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    for y in range(h):
        t = y / max(h - 1, 1)
        a = int(180 * (1.0 - t) ** 1.4) if top_heavy else int(160 * t**1.2)
        draw.line([(0, y), (w, y)], fill=(10, 14, 20, a))
    out = base.convert("RGBA")
    out.alpha_composite(overlay)
    return out


def rule(draw: ImageDraw.ImageDraw, xy: tuple[int, int, int, int], color=PALETTE["amber"]) -> None:
    draw.rectangle(xy, outline=color, width=2)


def _fit_title_size(draw: ImageDraw.ImageDraw, text: str, max_w: int, prefer: int) -> ImageFont.ImageFont:
    size = prefer
    while size >= 16:
        f = font(size)
        bbox = draw.textbbox((0, 0), text, font=f)
        if bbox[2] - bbox[0] <= max_w:
            return f
        size -= 2
    return font(16)


def title_block(
    canvas: Image.Image,
    *,
    brand: str,
    line: str,
    sub: str,
    anchor: str = "left",
) -> None:
    draw = ImageDraw.Draw(canvas)
    w, h = canvas.size
    pad = max(18, w // 28)
    max_text = w - pad * 2
    brand_f = font(max(16, min(28, w // 22)))
    title_f = _fit_title_size(draw, line.replace("\n", " "), max_text, max(22, min(56, w // 14)))
    sub_f = font(max(12, min(22, w // 40)))
    bx = pad if anchor == "left" else w // 2
    by = pad + 4
    anch = "la" if anchor == "left" else "ma"
    draw.text((bx, by), brand, font=brand_f, fill=PALETTE["amber"], anchor=anch)
    ty = by + int(brand_f.size * 1.4)
    for i, part in enumerate(line.split("\n")):
        draw.text((bx, ty + i * int(title_f.size * 1.05)), part, font=title_f, fill=PALETTE["paper"], anchor=anch)
    lines = line.count("\n") + 1
    sy = ty + lines * int(title_f.size * 1.05) + 4
    draw.text((bx, sy), sub, font=sub_f, fill=PALETTE["jade"], anchor=anch)
    if anchor == "left":
        draw.rectangle((pad, by + brand_f.size + 4, pad + max(72, w // 6), by + brand_f.size + 6), fill=PALETTE["amber"])
    rule(draw, (8, 8, w - 9, h - 9), PALETTE["amber"])


def compose(size: tuple[int, int], scene: Image.Image, brand: str, line: str, sub: str, anchor="left") -> Image.Image:
    base = shade(cover(scene, size))
    title_block(base, brand=brand, line=line, sub=sub, anchor=anchor)
    return base.convert("RGB")


def library_portrait(scene: Image.Image, face: Image.Image | None) -> Image.Image:
    size = (600, 900)
    base = shade(cover(scene, size), top_heavy=False)
    if face is not None:
        chip = ImageOps.fit(face, (220, 280), method=Image.Resampling.LANCZOS)
        chip = chip.filter(ImageFilter.DETAIL)
        frame = Image.new("RGBA", (232, 292), PALETTE["ink"])
        frame.paste(chip, (6, 6))
        d = ImageDraw.Draw(frame)
        d.rectangle((0, 0, 231, 291), outline=PALETTE["amber"], width=2)
        base.alpha_composite(frame, (600 - 232 - 28, 900 - 292 - 48))
    title_block(
        base,
        brand="CASE / SHIFT",
        line="Ночная смена",
        sub="Halden · Крыло B · Дело 0",
        anchor="left",
    )
    return base.convert("RGB")


def make_gif(frames: list[Image.Image], path: Path) -> None:
    sized = [ImageOps.fit(f.convert("P", palette=Image.ADAPTIVE, colors=64), (640, 360)) for f in frames]
    sized[0].save(
        path,
        save_all=True,
        append_images=sized[1:],
        duration=900,
        loop=0,
        optimize=True,
    )


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    shift = load_scene("CA_space_shiftfloor_LOCK.jpg")
    archive = load_scene("CA_space_archive_cls_LOCK.jpg")
    interview = load_scene("CA_space_interview2_LOCK.jpg")
    clara = load_scene("CA_char_clara_LOCK.jpg") if (CONCEPT / "CA_char_clara_LOCK.jpg").exists() else None

    assets = {
        "capsule_header_460x215.png": compose(
            (460, 215), shift, "CASE / SHIFT", "Ночная смена", "Крыло B · Дело 0"
        ),
        "capsule_main_616x353.png": compose(
            (616, 353), archive, "CASE / SHIFT", "CASE SHIFT", "Проверка после зуммера"
        ),
        "capsule_small_231x87.png": compose(
            (231, 87), shift, "CASE/SHIFT", "Ночь", "Halden"
        ),
        "page_header_1920x620.png": compose(
            (1920, 620),
            interview,
            "CASE / SHIFT",
            "Протокол\nна рассвете",
            "Bureaucracy thriller · ночные смены · пять концовок",
        ),
        "library_600x900.png": library_portrait(archive, clara),
    }
    for name, img in assets.items():
        path = OUT / name
        img.save(path, optimize=True)
        print(f"wrote {path.relative_to(ROOT)} {img.size}")

    make_gif([shift, archive, interview], OUT / "trailer_loop_640x360.gif")
    print(f"wrote {(OUT / 'trailer_loop_640x360.gif').relative_to(ROOT)}")

    readme = OUT / "STORE_ASSETS.md"
    readme.write_text(
        """# Store assets

| File | Use |
|---|---|
| capsule_header_460x215.png | Steam header capsule |
| capsule_main_616x353.png | Steam main capsule |
| capsule_small_231x87.png | Steam small capsule |
| library_600x900.png | Steam library capsule |
| page_header_1920x620.png | Store page header |
| trailer_loop_640x360.gif | Page GIF / itch cover loop |

Regenerate: `python tools/generate_store_capsules.py`
""",
        encoding="utf-8",
    )
    print("ok")


if __name__ == "__main__":
    main()
