#!/usr/bin/env python3
"""Build CASE_SHIFT_jury.pptx (v1.0.2) for jam organizers."""
from pathlib import Path

from pptx import Presentation
from pptx.dml.color import RGBColor
from pptx.enum.shapes import MSO_SHAPE
from pptx.enum.text import MSO_ANCHOR, PP_ALIGN
from pptx.util import Inches, Pt

ROOT = Path(__file__).resolve().parents[1]
IMG = ROOT / "docs" / "jury" / "img"
OUT = ROOT / "build" / "submit" / "CASE_SHIFT_jury.pptx"

BG = RGBColor(0x18, 0x21, 0x2B)
AMBER = RGBColor(0xF0, 0xBD, 0x80)
JADE = RGBColor(0xA8, 0xCD, 0xC4)
PAPER = RGBColor(0xE6, 0xE5, 0xCE)
MUTED = RGBColor(0x94, 0xA8, 0xA3)
CARD = RGBColor(0x28, 0x36, 0x41)
INK = RGBColor(0x0E, 0x14, 0x19)


def fill_bg(slide, prs):
    shape = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, 0, 0, prs.slide_width, prs.slide_height)
    shape.fill.solid()
    shape.fill.fore_color.rgb = BG
    shape.line.fill.background()
    sp_tree = slide.shapes._spTree
    sp = shape._element
    sp_tree.remove(sp)
    sp_tree.insert(2, sp)


def add_text(slide, left, top, width, height, text, size=18, color=PAPER, bold=False, align=PP_ALIGN.LEFT):
    box = slide.shapes.add_textbox(Inches(left), Inches(top), Inches(width), Inches(height))
    tf = box.text_frame
    tf.word_wrap = True
    first = True
    for line in text.split("\n"):
        p = tf.paragraphs[0] if first else tf.add_paragraph()
        first = False
        p.text = line
        p.font.size = Pt(size)
        p.font.color.rgb = color
        p.font.bold = bold
        p.font.name = "Segoe UI"
        p.alignment = align
    return box


def add_footer(slide, left_txt, right_txt):
    add_text(slide, 0.7, 7.05, 6, 0.3, left_txt.upper(), size=10, color=MUTED)
    add_text(slide, 10.5, 7.05, 2.3, 0.3, right_txt, size=10, color=MUTED, align=PP_ALIGN.RIGHT)


def add_rule(slide, left, top, width=0.9):
    shape = slide.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(left), Inches(top), Inches(width), Pt(2))
    shape.fill.solid()
    shape.fill.fore_color.rgb = AMBER
    shape.line.fill.background()


def add_pic(slide, path, left, top, width, height):
    if path.exists():
        slide.shapes.add_picture(str(path), Inches(left), Inches(top), Inches(width), Inches(height))


def main():
    prs = Presentation()
    prs.slide_width = Inches(13.333)
    prs.slide_height = Inches(7.5)
    blank = prs.slide_layouts[6]

    # 1 title
    s = prs.slides.add_slide(blank)
    fill_bg(s, prs)
    add_pic(s, IMG / "title.jpg", 0, 0, 13.333, 7.5)
    panel = s.shapes.add_shape(MSO_SHAPE.RECTANGLE, 0, 0, Inches(7.2), prs.slide_height)
    panel.fill.solid()
    panel.fill.fore_color.rgb = INK
    panel.line.fill.background()
    add_text(s, 0.7, 3.2, 6.2, 0.35, "ФЭНТЕЗИ-ДЕТЕКТИВ · DUNGEON GAMEJAM SU 2026 · v1.0.2", size=12, color=JADE, bold=True)
    add_text(s, 0.7, 3.7, 6.5, 1.6, "CASE / SHIFT\nМинута 22:11", size=40, color=AMBER, bold=True)
    add_rule(s, 0.7, 5.45)
    add_text(s, 0.7, 5.65, 6.2, 0.8, "Убийство в архиве. Часы, что возвращают в прошлое.", size=20, color=PAPER)
    add_footer(s, "Презентация для жюри", "01 / 06")

    # 2 hook
    s = prs.slides.add_slide(blank)
    fill_bg(s, prs)
    add_text(s, 0.7, 0.55, 5.5, 0.3, "ЗАВЯЗКА", size=12, color=JADE, bold=True)
    add_text(s, 0.7, 1.1, 5.8, 1.8, "Машина уже\nназвала убийцу.", size=36, color=PAPER, bold=True)
    add_rule(s, 0.7, 3.1)
    add_text(
        s,
        0.7,
        3.4,
        5.5,
        1.6,
        "Вера Санд лежит между стеллажами. CLS-7 винит техника Эллиота: 97 %.\n"
        "Отчёт написан твоими словами, но ты его не писал.",
        size=16,
        color=MUTED,
    )
    cta = s.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(0.7), Inches(5.3), Inches(3.4), Inches(0.55))
    cta.fill.background()
    cta.line.color.rgb = AMBER
    cta.line.width = Pt(1.5)
    tf = cta.text_frame
    tf.paragraphs[0].text = "Поверить или проверить?"
    tf.paragraphs[0].font.size = Pt(14)
    tf.paragraphs[0].font.color.rgb = AMBER
    tf.paragraphs[0].font.bold = True
    tf.paragraphs[0].font.name = "Segoe UI"
    tf.paragraphs[0].alignment = PP_ALIGN.CENTER
    tf.anchor = MSO_ANCHOR.MIDDLE
    add_pic(s, IMG / "scene.jpg", 7.0, 1.0, 5.7, 5.2)
    add_footer(s, "CASE / SHIFT · v1.0.2", "02 / 06")

    # 3 four words
    s = prs.slides.add_slide(blank)
    fill_bg(s, prs)
    add_text(s, 0.7, 0.45, 10, 0.3, "ЧЕТЫРЕ ТЕМЫ ДЖЕМА", size=12, color=JADE, bold=True)
    add_text(s, 0.7, 0.9, 11, 0.7, "Четыре слова. Четыре акта.", size=32, color=AMBER, bold=True)
    acts = [
        ("I", "Жертва", "Кто она и когда умерла на самом деле"),
        ("II", "Свидетель", "Каждый что-то видел и о чём-то молчит"),
        ("III", "Дешифровка", "Записка жертвы, ключ к которой надо найти"),
        ("IV", "Алиби", "Сломать чужое и проверить своё"),
    ]
    for i, (n, title, sub) in enumerate(acts):
        x = 0.7 + i * 3.1
        line = s.shapes.add_shape(MSO_SHAPE.RECTANGLE, Inches(x), Inches(2.0), Inches(2.6), Pt(2.5))
        line.fill.solid()
        line.fill.fore_color.rgb = AMBER
        line.line.fill.background()
        add_text(s, x, 2.2, 2.6, 0.55, n, size=28, color=AMBER, bold=True)
        add_text(s, x, 2.75, 2.6, 0.45, title, size=18, color=PAPER, bold=True)
        add_text(s, x, 3.25, 2.6, 1.0, sub, size=13, color=MUTED)
    add_pic(s, IMG / "cls.jpg", 0.7, 4.5, 7.5, 2.1)
    add_footer(s, "CASE / SHIFT · v1.0.2", "03 / 06")

    # 4 mechanics
    s = prs.slides.add_slide(blank)
    fill_bg(s, prs)
    add_text(s, 0.7, 0.35, 12, 0.3, "МЕХАНИКИ", size=12, color=JADE, bold=True)
    add_text(s, 0.7, 0.7, 12, 0.6, "Фэнтези одно: часы. Остальное доказывай.", size=26, color=AMBER, bold=True)
    mechs = [
        ("dial.jpg", "Часы.", "Координаты с пола и точная минута."),
        ("past.jpg", "Не попадись.", "Конусы взгляда, мебель закрывает."),
        ("talk.jpg", "Допрос уликой.", "Найди ложную фразу и опровергни."),
        ("board.jpg", "Доска дела.", "Пять звеньев должны сойтись разом."),
    ]
    for i, (fn, t, d) in enumerate(mechs):
        col = i % 2
        row = i // 2
        x = 0.7 + col * 6.2
        y = 1.55 + row * 2.55
        add_pic(s, IMG / fn, x, y, 2.6, 2.1)
        add_text(s, x + 2.8, y + 0.35, 3.0, 0.4, t, size=16, color=AMBER, bold=True)
        add_text(s, x + 2.8, y + 0.85, 3.0, 1.0, d, size=14, color=PAPER)
    add_footer(s, "CASE / SHIFT · v1.0.2", "04 / 06")

    # 5 why
    s = prs.slides.add_slide(blank)
    fill_bg(s, prs)
    add_text(s, 0.7, 0.4, 12, 0.3, "ПОЧЕМУ ЭТО ЗАПОМИНАЕТСЯ", size=12, color=JADE, bold=True)
    add_text(s, 0.7, 0.85, 12, 0.6, "Прошлое отвечает.", size=32, color=AMBER, bold=True)
    cards = [
        ("Оставь след тогда", "То, что ты подложишь в прошлом, лежит в настоящем и ждёт тебя."),
        ("Три концовки", "Подписать вывод машины, подать дело или решиться на большее. Ранг зависит от ошибок."),
        ("Кольцо ведёт", "Следующий шаг всегда виден. Комната целиком на одном экране."),
    ]
    for i, (t, d) in enumerate(cards):
        x = 0.7 + i * 4.1
        card = s.shapes.add_shape(MSO_SHAPE.ROUNDED_RECTANGLE, Inches(x), Inches(1.8), Inches(3.8), Inches(3.4))
        card.fill.solid()
        card.fill.fore_color.rgb = CARD
        card.line.color.rgb = RGBColor(0x50, 0x40, 0x30)
        add_text(s, x + 0.25, 2.15, 3.3, 0.6, t, size=16, color=AMBER, bold=True)
        add_text(s, x + 0.25, 2.9, 3.3, 2.0, d, size=14, color=PAPER)
    add_pic(s, IMG / "cipher.jpg", 0.7, 5.45, 5.5, 1.25)
    add_footer(s, "CASE / SHIFT · v1.0.2", "05 / 06")

    # 6 download
    s = prs.slides.add_slide(blank)
    fill_bg(s, prs)
    add_pic(s, IMG / "title.jpg", 0, 0, 13.333, 7.5)
    panel = s.shapes.add_shape(MSO_SHAPE.RECTANGLE, 0, Inches(2.8), prs.slide_width, Inches(4.7))
    panel.fill.solid()
    panel.fill.fore_color.rgb = INK
    panel.line.fill.background()
    add_text(s, 0.7, 3.1, 10, 0.3, "ИГРАТЬ · v1.0.2", size=12, color=JADE, bold=True)
    add_text(s, 0.7, 3.5, 11, 0.7, "Верни одну минуту.", size=36, color=AMBER, bold=True)
    add_rule(s, 0.7, 4.35)
    add_text(
        s,
        0.7,
        4.6,
        11,
        1.2,
        "Windows 10: CASE_SHIFT_1.0.2_windows.zip — без установки\n"
        "GitHub: github.com/erasyu/CASE-SHIFT  ·  Releases v1.0.2\n"
        "≈15–20 минут · русский · офлайн · Godot 4.3 GL Compatibility",
        size=16,
        color=PAPER,
    )
    add_text(
        s,
        0.7,
        6.1,
        11,
        0.4,
        "WASD ход · E действие · T часы · Tab дело · R назад из прошлого",
        size=13,
        color=MUTED,
    )
    add_footer(s, "Спасибо жюри", "06 / 06")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    prs.save(str(OUT))
    print(f"WROTE {OUT} SIZE={OUT.stat().st_size}")


if __name__ == "__main__":
    main()
