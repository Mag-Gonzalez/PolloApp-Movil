"""Original boss and enemy atlas for the mobile endless adventure."""

from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "assets/game/aventura.png"
INK = "#321b22"
CREAM = "#fff3d4"
PALETTES = [
    ("#e4a64d", "#9c5030", "#ffd489"),
    ("#679249", "#3b6043", "#b7cf67"),
    ("#d24935", "#8d2930", "#ff9c5d"),
    ("#82bbdf", "#54779f", "#d8f4f0"),
    ("#9b9ca9", "#52546c", "#eac578"),
    ("#777247", "#443c54", "#b7a16c"),
]
sheet = Image.new("RGBA", (384, 22 * 44))


def boss(kind, frame):
    img = Image.new("RGBA", (24, 22))
    p = ImageDraw.Draw(img)
    base, shade, light = PALETTES[kind]
    if frame >= 6:
        p.ellipse((3, 16 + frame % 2, 20, 21), fill=INK)
        p.ellipse((5, 17 + frame % 2, 18, 20), fill=shade)
        p.point((8, 18 + frame % 2), fill=light)
        return img
    y = [1, 0, 2, 1, 3, 2][frame]
    if frame == 5:
        base, light = "#ed7960", CREAM

    def rect(box, color):
        x0, y0, x1, y1 = box
        p.rectangle((x0, y0 + y, x1, y1 + y), fill=color)

    def poly(points, color):
        p.polygon([(x, row + y) for x, row in points], fill=color)

    rect((5, 17, 9, 20), INK)
    rect((14, 17, 18, 20), INK)
    if kind == 0:
        poly([(2, 10), (4, 6), (8, 4), (15, 4), (19, 6), (21, 10),
              (21, 16), (18, 19), (5, 19), (2, 17)], INK)
        poly([(3, 11), (5, 7), (8, 5), (15, 5), (18, 7), (20, 11)], base)
        rect((4, 12, 19, 13), "#92a14e")
        rect((3, 14, 20, 15), shade)
        poly([(4, 16), (19, 16), (17, 18), (6, 18)], base)
        poly([(6, 6), (5, 1), (9, 3), (11, 0), (14, 3), (18, 1), (17, 6)], light)
        rect((9, 4, 13, 4), "#ad5039")
    elif kind == 1:
        poly([(3, 15), (4, 8), (7, 5), (16, 5), (20, 9), (21, 17),
              (16, 20), (7, 20)], INK)
        poly([(4, 15), (5, 9), (8, 6), (15, 6), (19, 10), (20, 16),
              (16, 19), (7, 19)], base)
        for points in [[(11, 7), (5, 5), (3, 0), (9, 2)],
                       [(12, 7), (12, 2), (17, 0), (16, 5)],
                       [(14, 7), (19, 3), (22, 3), (19, 8)]]:
            poly(points, light)
        rect((5, 14, 7, 17), shade)
        rect((17, 15, 19, 17), shade)
    elif kind == 2:
        poly([(13, 3), (19, 4), (21, 7), (20, 12), (17, 16),
              (12, 19), (5, 19), (2, 16), (8, 15), (10, 6)], INK)
        poly([(13, 4), (18, 5), (20, 7), (19, 12), (16, 15),
              (11, 18), (5, 18), (9, 16), (11, 7)], base)
        poly([(14, 4), (13, 0), (17, 0), (17, 4)], "#779654")
        rect((12, 7, 13, 9), light)
        rect((6, 17, 11, 17), light)
    elif kind == 3:
        poly([(4, 12), (2, 7), (5, 3), (8, 2), (11, 0), (15, 1),
              (20, 4), (22, 8), (19, 13), (16, 19), (9, 20)], INK)
        poly([(5, 11), (3, 7), (6, 4), (11, 1), (15, 2), (19, 5),
              (21, 8), (18, 11)], base)
        poly([(5, 12), (18, 12), (15, 19), (9, 19)], "#ba8253")
        rect((8, 14, 13, 14), "#f3c179")
        rect((10, 16, 15, 16), "#f3c179")
        rect((7, 5, 10, 5), light)
    elif kind == 4:
        rect((3, 7, 20, 18), INK)
        rect((4, 8, 19, 17), base)
        rect((7, 1, 17, 6), INK)
        rect((8, 1, 16, 5), CREAM)
        rect((5, 4, 19, 6), light)
        rect((6, 11, 18, 15), shade)
        rect((1, 10, 3, 15), shade)
        rect((20, 10, 22, 15), shade)
    else:
        poly([(5, 8), (9, 3), (16, 3), (21, 7), (22, 12),
              (19, 17), (14, 20), (8, 18), (4, 14)], INK)
        poly([(6, 8), (10, 4), (15, 4), (20, 8), (21, 12),
              (18, 16), (14, 19), (8, 17), (5, 13)], base)
        poly([(6, 11), (1, 8), (2, 14), (7, 16)], shade)
        poly([(18, 11), (23, 7), (22, 14), (18, 16)], shade)
        rect((12, 4, 16, 6), "#af665f")
    eye_y = 9 if kind not in (2, 4) else 10
    for x in (9 if kind != 2 else 13, 15 if kind != 2 else 17):
        if frame == 4:
            rect((x, eye_y + 1, x + 2, eye_y + 1), shade)
        else:
            rect((x, eye_y, x + 2, eye_y + 2), CREAM)
            rect((x + 1, eye_y + 1, x + 2, eye_y + 2), INK)
    if frame == 4:
        rect((11, 15, 13, 15), CREAM)
    return img


# Silhouettes are authored separately at the game pixel grid.
SHAPES = [
    [(2, 7), (4, 4), (7, 3), (9, 4), (11, 6), (11, 9), (8, 11), (4, 11), (2, 9)],
    [(2, 6), (3, 4), (5, 5), (7, 3), (10, 4), (11, 7), (10, 10), (7, 11), (4, 10), (2, 8)],
    [(1, 7), (3, 4), (9, 4), (11, 7), (11, 10), (9, 11), (3, 11), (1, 10)],
    [(2, 8), (3, 6), (5, 5), (6, 2), (7, 5), (10, 7), (11, 9), (9, 11), (4, 11)],
    [(1, 6), (3, 3), (8, 3), (11, 6), (11, 8), (8, 8), (8, 11), (4, 11), (4, 8), (1, 8)],
    [(5, 3), (10, 4), (10, 7), (6, 10), (2, 11), (3, 8)],
    [(8, 3), (11, 5), (10, 8), (7, 11), (2, 11), (1, 9), (5, 9), (6, 5)],
    [(3, 5), (5, 4), (7, 5), (9, 4), (11, 6), (10, 10), (8, 11), (4, 11), (2, 8)],
    [(6, 2), (8, 6), (11, 9), (9, 11), (3, 11), (1, 9), (4, 6)],
    [(2, 5), (4, 3), (9, 3), (11, 5), (11, 10), (9, 11), (2, 11)],
    [(2, 6), (4, 3), (8, 3), (11, 6), (10, 8), (8, 8), (7, 11), (5, 11), (4, 8)],
    [(2, 5), (4, 5), (4, 3), (7, 3), (7, 5), (10, 5), (10, 11), (2, 11)],
    [(2, 5), (9, 5), (11, 7), (11, 11), (2, 11), (1, 8)],
    [(3, 3), (4, 5), (5, 3), (7, 5), (8, 3), (9, 3), (9, 8), (7, 9), (7, 11), (5, 11), (5, 9), (3, 8)],
    [(0, 4), (4, 6), (6, 4), (9, 5), (11, 4), (10, 9), (8, 11), (4, 11), (2, 8)],
    [(0, 5), (3, 7), (4, 4), (6, 6), (8, 4), (9, 7), (11, 5), (11, 9), (7, 11), (4, 10), (1, 9)],
]
COLORS = ["#db593c", "#db9a48", "#c58242", "#d6a57d", "#ba7451", "#e68b48",
          "#e55139", "#b33b4d", "#f27e44", "#81bddb", "#bb8ac9", "#92a1ae",
          "#ba8680", "#bbc4ca", "#879142", "#7965a6"]


def enemy(kind, frame):
    img = Image.new("RGBA", (12, 14))
    pen = ImageDraw.Draw(img)
    base = COLORS[kind]
    if frame == 4:
        pen.ellipse((1, 10, 10, 13), fill=INK)
        pen.line((3, 11, 8, 11), fill=base)
        return img
    lift = (0, 1, 0, 1)[frame]
    shape = [(x, y - lift) for x, y in SHAPES[kind]]
    pen.polygon(shape, fill=base, outline=INK)
    if kind in (0, 5, 6, 7):
        pen.line((6, 3 - lift, 8, 2 - lift), fill="#91a552")
    if kind == 2:
        pen.line((3, 8 - lift, 9, 8 - lift), fill="#83a254")
    if kind in (4, 9, 12):
        pen.point((4, 6 - lift), fill=CREAM)
    for x in (6, 8):
        if img.getpixel((x, 7 - lift))[3]:
            pen.point((x, 7 - lift), fill=CREAM)
            pen.point((x, 8 - lift), fill=INK)
    if kind < 14:
        pen.line((4, 11, 3 if frame == 1 else 4, 13), fill=INK)
        pen.line((8, 11, 9 if frame == 3 else 8, 13), fill=INK)
    return img


for row in range(6):
    for frame in range(8):
        sheet.paste(boss(row, frame).resize((48, 44), Image.Resampling.NEAREST),
                    (48 * frame, 44 * row))
for row in range(len(SHAPES)):
    for frame in range(5):
        sheet.paste(enemy(row, frame).resize((24, 28), Image.Resampling.NEAREST),
                    (48 * frame, 44 * (row + 6) + 16))
sheet.save(OUT, optimize=True)
