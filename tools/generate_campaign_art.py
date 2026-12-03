"""Generate the title backdrop and hand-composed story scenes at 1x pixels."""
from pathlib import Path

from PIL import Image, ImageDraw

GAME = Path(__file__).resolve().parents[1] / 'assets/game'
OUT = GAME / 'campaign'
OUT.mkdir(exist_ok=True)
atlas = Image.open(GAME / 'personajes.png').convert('RGBA')
scenery = Image.open(GAME / 'parallax.png').convert('RGBA')
foreground = Image.open(GAME / 'miga.png')
INK = '#251720'
GOLD = '#ffd980'


def landscape(width, height):
    full = Image.new('RGBA', (width, 216))
    for i, x in enumerate((0, 15, 0, 18, 28)):
        full.alpha_composite(scenery.crop((x, i * 216, x + width, (i + 1) * 216)))
    return full.resize((width, height), Image.Resampling.NEAREST)


def chicken(scene, x, y, frame=0, flip=False, scale=1):
    image = atlas.crop((frame * 48, 0, frame * 48 + 48, 48))
    if flip:
        image = image.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    if scale != 1:
        image = image.resize((48 * scale, 48 * scale), Image.Resampling.NEAREST)
    scene.alpha_composite(image, (x - image.width // 2, y - image.height))


def book(draw, x, y):
    draw.polygon([(x, y + 3), (x + 13, y), (x + 21, y + 3), (x + 21, y + 18),
                  (x + 7, y + 21), (x, y + 18)], fill='#4e2631', outline=INK)
    draw.polygon([(x + 3, y + 4), (x + 13, y + 2), (x + 19, y + 4),
                  (x + 19, y + 15), (x + 8, y + 18), (x + 3, y + 16)], fill='#b44c42')
    draw.line((x + 9, y + 12, x + 15, y + 12), fill=GOLD)
    draw.line((x + 12, y + 9, x + 12, y + 15), fill=GOLD)


def fortress(draw, x, y, color):
    draw.rectangle((x, y + 15, x + 47, y + 51), fill=color)
    for tx, th in [(0, 5), (18, 0), (37, 8)]:
        draw.rectangle((x + tx, y + th, x + tx + 11, y + 35), fill=color)
        for dx in (0, 5, 10):
            draw.rectangle((x + tx + dx, y + th - 2, x + tx + dx + 2, y + th + 2), fill=color)
        draw.line((x + tx + 5, y + th + 8, x + tx + 5, y + th + 12), fill='#ea995e', width=2)
    draw.rectangle((x + 21, y + 34, x + 28, y + 51), fill='#402837')


def stack(draw, x, y, w):
    draw.polygon([(x, y + 17), (x + 5, y + 8), (x + 18, y + 2),
                  (x + w - 19, y + 2), (x + w - 6, y + 8), (x + w, y + 17),
                  (x + w, y + 37), (x, y + 37)], fill='#49232a')
    draw.polygon([(x + 2, y + 15), (x + 9, y + 8), (x + 19, y + 4),
                  (x + w - 20, y + 4), (x + w - 9, y + 8),
                  (x + w - 2, y + 15)], fill='#eaa65d')
    for h, c in [(18, '#a0a65c'), (22, '#be6245'), (25, '#783a2f'), (30, '#c77b4d')]:
        draw.rectangle((x + 2, y + h, x + w - 2, y + h + 3), fill=c)
    for i in range(8, w - 6, 13):
        draw.line((x + i, y + 11, x + i + 2, y + 10), fill=GOLD)


title = landscape(416, 244)
pen = ImageDraw.Draw(title)
stack(pen, 9, 193, 92)
stack(pen, 325, 207, 80)
stack(pen, 260, 228, 72)
stack(pen, 91, 227, 62)
title.alpha_composite(foreground.crop((0, 0, 416, 10)).convert('RGBA'), (0, 234))
title.save(OUT / 'menu.png', optimize=True)
for frame in range(4):
    idle = atlas.crop((frame * 48, 0, frame * 48 + 48, 48))
    idle.transpose(Image.Transpose.FLIP_LEFT_RIGHT).save(OUT / f'idle_{frame}.png', optimize=True)

# The theft takes place on a terrace in front of the distant kingdom.
one = landscape(192, 105)
draw = ImageDraw.Draw(one)
fortress(draw, 16, 23, '#a85e40')
draw.rectangle((0, 83, 191, 104), fill='#532e35')
draw.rectangle((0, 83, 191, 86), fill='#db9c66')
draw.rectangle((65, 63, 108, 82), fill='#98644a')
draw.polygon([(123, 79), (126, 58), (132, 53), (145, 55), (150, 79)], fill='#292239')
draw.rectangle((132, 39, 146, 53), fill='#483046')
draw.rectangle((128, 34, 150, 41), fill='#dac0a7')
draw.rectangle((133, 29, 145, 37), fill='#ead9ba')
draw.line((135, 47, 138, 47), fill=GOLD)
draw.line((130, 59, 114, 65), fill='#292239', width=5)
book(draw, 97, 50)
for x, y in [(91, 52), (115, 45), (112, 74), (85, 62)]:
    draw.line((x - 2, y, x + 2, y), fill=GOLD)
    draw.line((x, y - 2, x, y + 2), fill=GOLD)
one.save(OUT / 'story_1.png', optimize=True)

# A moonlit kitchen, cages in the foreground, and an open escape route.
two = Image.new('RGBA', (192, 105), '#282131')
draw = ImageDraw.Draw(two)
for y in range(14, 86, 14):
    draw.line((0, y, 191, y), fill='#362b3a')
    for x in range(y % 3 * 7, 192, 29):
        draw.line((x, y, x, y + 14), fill='#362b3a')
draw.rectangle((0, 87, 191, 104), fill='#513543')
draw.line((0, 87, 191, 87), fill='#b57757', width=2)
draw.rectangle((144, 27, 179, 87), fill='#654943')
draw.rectangle((148, 32, 175, 86), fill='#efa868')
draw.polygon([(149, 85), (175, 85), (191, 102), (113, 102)], fill='#ad6b52')
for x, y in [(36, 79), (65, 79), (83, 78)]:
    chicken(two, x, y)
for x0, x1 in [(14, 49), (51, 94)]:
    draw.rounded_rectangle((x0, 37, x1, 89), radius=4, outline='#b1856b', width=2)
    for x in range(x0 + 5, x1, 7):
        draw.line((x, 38, x, 88), fill='#9e735d', width=2)
    draw.line((x0, 55, x1, 55), fill='#b1856b')
chicken(two, 130, 89, 2, flip=True)
two.save(OUT / 'story_2.png', optimize=True)

three = landscape(192, 105)
draw = ImageDraw.Draw(three)
fortress(draw, 124, 25, '#735060')
draw.polygon([(0, 104), (0, 78), (8, 74), (38, 74), (55, 78),
              (74, 85), (105, 92), (114, 104)], fill='#5b353b')
draw.line((8, 74, 38, 74, 55, 78, 74, 85), fill='#eba469', width=2)
chicken(three, 48, 78, flip=True)
draw.line((156, 24, 156, 14), fill='#604250')
draw.polygon([(157, 14), (171, 15), (161, 21), (157, 21)], fill='#ac4a41')
three.save(OUT / 'story_3.png', optimize=True)
