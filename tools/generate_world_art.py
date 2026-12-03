"""Build original 1x pixel art for the mobile level with Pillow."""

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

ASSETS = Path(__file__).resolve().parents[1] / 'assets/game'
HEIGHT = 216
WIDTH = 1024
WORLD_WIDTH = 1168
CRUMB_HEIGHT = 77
rng = random.Random(87)


def mix(start, end, fraction):
    return tuple(round(a + (b - a) * fraction) for a, b in zip(start, end))


def sky_layer():
    # Sample the unobstructed sky of the original for the upper color bands.
    original = Image.open(ASSETS / 'atardecer.png').convert('RGB')
    sky = Image.new('RGBA', (WIDTH, HEIGHT))
    pen = ImageDraw.Draw(sky)
    for y in range(HEIGHT):
        color = original.getpixel((0, y)) if y < 144 else original.getpixel((0, 144))
        pen.line((0, y, WIDTH, y), fill=color)
    for radius, color in [(37, '#f6ddb8'), (32, '#f9e5c2'),
                          (26, '#fcecca'), (23, '#fff0d0')]:
        pen.ellipse((268-radius, 60-radius, 268+radius, 60+radius), fill=color)
    for y in (68, 74, 80):
        pen.line((243, y, 293, y), fill='#f8e1bd', width=1)
    return sky


def cloud_layer():
    image = Image.new('RGBA', (WIDTH, HEIGHT))
    pen = ImageDraw.Draw(image)
    for x, y, w, h in [(14, 39, 77, 16), (108, 64, 58, 11), (169, 24, 109, 12),
                       (295, 57, 91, 17), (418, 30, 98, 11), (517, 69, 119, 15),
                       (635, 41, 100, 16), (797, 63, 66, 10), (896, 31, 85, 15)]:
        points = [(0, h), (0, h-3), (w//9, h-6), (w//4, h-6),
                  (w//3, 2), (w//2, 0), (w*2//3, 2), (w*3//4, h-6),
                  (w*9//10, h-6), (w, h-3), (w, h)]
        pen.polygon([(x+a, y+b) for a, b in points], fill='#fbebd0')
        pen.line((x+3, y+h, x+w-5, y+h), fill='#ead1b1')
        pen.line((x+w//4, y+h-2, x+w*3//4, y+h-2), fill='#f2dec3')
    return image


def mountain_layer(peaks, high, low, facets, trees=False):
    image = Image.new('RGBA', (WIDTH, HEIGHT))
    pen = ImageDraw.Draw(image)
    for (x0, y0), (x1, y1) in zip(peaks, peaks[1:]):
        for x in range(x0, x1):
            fraction = (x - x0) / (x1 - x0)
            y = round(y0 + (y1 - y0) * fraction)
            for row in range(y, HEIGHT):
                pen.point((x, row), fill=mix(high, low, min(1, (row // 4 * 4 - 75) / 125)))
    for x, y in peaks[1:-1:2]:
        pen.polygon([(x, y+1), (x+12, y+11), (x+26, y+24),
                     (x+31, y+37), (x+18, y+30), (x+12, y+22), (x+5, y+13)],
                    fill=facets)
    if trees:
        for x in range(7, WIDTH, 11):
            # Stamp small shrubs only where they meet the near ridge.
            y = next(y for y in range(115, HEIGHT) if image.getpixel((x, y))[3])
            if y > 175 or (rng.randrange(3) if x < 768 else x % 3) == 0:
                continue
            pen.rectangle((x, y-3, x+1, y+4), fill=low)
            pen.rectangle((x-2, y-1, x+3, y+1), fill=low)
    return image


layers = [
    sky_layer(), cloud_layer(),
    mountain_layer([(0, 150), (67, 99), (108, 129), (171, 82), (243, 134),
                    (295, 103), (363, 147), (426, 88), (481, 126),
                    (532, 93), (604, 136), (665, 109), (767, 150), (830, 91), (945, 132), (1024, 105)],
                   (224, 168, 111), (209, 144, 92), '#d59b69'),
    mountain_layer([(0, 176), (57, 133), (112, 156), (192, 116), (246, 149),
                    (303, 122), (370, 163), (433, 125), (468, 145),
                    (535, 110), (604, 153), (666, 124), (767, 165), (835, 121), (925, 147), (1024, 125)],
                   (195, 124, 80), (170, 95, 62), '#b4704a'),
    mountain_layer([(0, 196), (52, 170), (121, 181), (177, 158), (227, 183),
                    (282, 161), (349, 185), (419, 153), (484, 181),
                    (547, 161), (609, 188), (675, 152), (767, 191), (838, 165), (904, 186), (963, 153), (1024, 190)],
                   (160, 88, 60), (141, 74, 47), '#9b5436', trees=True),
]
parallax = Image.new('RGBA', (WIDTH, HEIGHT * len(layers)))
for index, layer in enumerate(layers):
    parallax.paste(layer, (0, HEIGHT * index))
parallax.save(ASSETS / 'parallax.png', optimize=True)

# The crumb texture spans the entire world. Its surface and cross-section are
# sampled together, so each platform has a consistent top and no tile joints.
terrain = Image.new('RGB', (WORLD_WIDTH, CRUMB_HEIGHT), '#572f23')
pen = ImageDraw.Draw(terrain)
for x in range(896):
    crust = 6 + round(math.sin(x / 14) + math.sin(x / 5))
    pen.line((x, crust, x, 22 + round(2 * math.sin(x / 31))), fill='#643824')
    pen.line((x, crust, x, crust+4), fill='#8c4c2a')
    pen.line((x, 0, x, crust-1), fill='#b66932')
    pen.point((x, 0), fill='#ffe0a0' if rng.random() < .34 else '#e8a750')
    pen.point((x, 1), fill='#ce813b')
for _ in range(2500):
    x, y = rng.randrange(896), rng.randrange(2, 33)
    color = (rng.choice(['#ecaa5e', '#c27838', '#995025']) if y < 8 else
             rng.choice(['#79432b', '#693728', '#522b20', '#8b4c2c']))
    pen.line((x, y, x + rng.randrange(1, 5), y), fill=color)
    if y > 9 and rng.randrange(5) == 0:
        pen.point((x+1, y-1), fill='#9a5a35')
# Continue the original texture into the extension and below the taller ledges.
for x in range(896, WORLD_WIDTH):
    crust = 6 + round(math.sin(x / 14) + math.sin(x / 5))
    pen.line((x, crust, x, 22 + round(2 * math.sin(x / 31))), fill='#643824')
    pen.line((x, crust, x, crust+4), fill='#8c4c2a')
    pen.line((x, 0, x, crust-1), fill='#b66932')
    pen.point((x, 0), fill='#ffe0a0' if rng.random() < .34 else '#e8a750')
    pen.point((x, 1), fill='#ce813b')
for x_min, y_min, x_max, y_max, count in [
        (896, 2, WORLD_WIDTH, 33, 760), (0, 33, WORLD_WIDTH, CRUMB_HEIGHT, 4400)]:
    for _ in range(count):
        x, y = rng.randrange(x_min, x_max), rng.randrange(y_min, y_max)
        color = (rng.choice(['#ecaa5e', '#c27838', '#995025']) if y < 8 else
                 rng.choice(['#79432b', '#693728', '#522b20', '#8b4c2c']))
        pen.line((x, y, x + rng.randrange(1, 5), y), fill=color)
        if y > y_min and y > 9 and rng.randrange(5) == 0:
            pen.point((x+1, y-1), fill='#9a5a35')
terrain.save(ASSETS / 'miga.png', optimize=True)

INK = '#351c15'
CREAM = '#fff0c6'
GOLD = '#efad54'
RED = '#ce4532'
GREEN = '#8f9d51'
sheet = Image.new('RGBA', (80, 80))


def save_frame(row, col, draw):
    frame = Image.new('RGBA', (20, 20))
    draw(ImageDraw.Draw(frame))
    sheet.paste(frame, (col * 20, row * 20))


def bottle(pen, frame):
    y = [2, 1, 0, 1][frame]
    pen.polygon([(4, y), (8, y), (8, y+4), (10, y+6), (10, y+13),
                 (8, y+15), (3, y+15), (1, y+13), (1, y+6), (4, y+3)], fill=INK)
    pen.rectangle((5, y+1, 7, y+3), fill=GOLD)
    pen.rectangle((2, y+6, 9, y+13), fill=RED)
    pen.rectangle((2, y+7, 3, y+12), fill='#f5754e')
    pen.rectangle((4, y+8, 8, y+11), fill=CREAM)
    pen.point((6 if frame != 2 else 5, y+9), fill=RED)
    pen.line((4, y+14, 7, y+14), fill='#8d3024')
    if frame == 2:
        pen.point((11, y+3), fill=CREAM)


def crate(pen, frame, used=False):
    pen.rectangle((0, 0, 17, 17), fill=INK)
    pen.rectangle((1, 1, 16, 16), fill='#784934' if used else '#a7572b')
    pen.rectangle((2, 2, 15, 14), fill='#9d694b' if used else '#e9a44e')
    pen.line((2, 1, 15, 1), fill='#b67b54' if used else CREAM)
    pen.line((1, 2, 1, 14), fill='#9d694b' if used else GOLD)
    pen.line((2, 15, 15, 15), fill='#603723' if used else '#bd6c32')
    for x in (3, 14):
        for y in (3, 13):
            pen.point((x, y), fill=INK)
    if used:
        pen.rectangle((6, 6, 11, 11), fill='#774a34')
        pen.line((7, 9, 10, 9), fill='#583224')
        return
    pen.polygon([(7, 4), (10, 4), (10, 7), (12, 9), (12, 13),
                 (5, 13), (5, 9), (7, 7)], fill=INK)
    pen.rectangle((8, 5, 9, 7), fill=CREAM)
    pen.rectangle((6, 9, 11, 12), fill=RED)
    pen.line((8, 10, 9, 10), fill=CREAM)
    if frame:
        x = 13 if frame < 3 else 5
        y = 5 if frame < 3 else 6
        pen.point((x, y), fill=CREAM)
        if frame == 2:
            pen.line((x-1, y, x+1, y), fill=CREAM)
            pen.line((x, y-1, x, y+1), fill=CREAM)


def token(pen, frame):
    if frame == 3:
        pen.line((8, 5, 8, 11), fill=CREAM)
        pen.line((5, 8, 11, 8), fill=CREAM)
        pen.point((11, 5), fill=GOLD)
        return
    half = [5, 3, 1][frame]
    pen.rounded_rectangle((8-half, 2, 8+half, 13), radius=min(2, half), fill=INK)
    pen.rectangle((9-half, 3, 7+half, 12), fill=GOLD)
    pen.point((8, 4), fill=CREAM)
    if frame != 2:
        pen.line((8, 6, 8, 9), fill='#a75e2e')
        pen.point((8, 11), fill='#a75e2e')


for col in range(4):
    save_frame(0, col, lambda pen: bottle(pen, col))
    save_frame(1, col, lambda pen: crate(pen, col))
    save_frame(2, col, lambda pen: token(pen, col))
save_frame(3, 0, lambda pen: crate(pen, 0, used=True))
sheet.save(ASSETS / 'objetos.png', optimize=True)
