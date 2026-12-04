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

# Moonlit roots frame the guardian and the second recipe fragment.
forest = Image.new('RGBA', (192, 105), '#192b32')
draw = ImageDraw.Draw(forest)
draw.ellipse((94, 6, 133, 45), fill='#536b51')
for x, w in [(8, 11), (35, 9), (59, 13), (82, 7), (144, 10), (174, 12)]:
    draw.polygon([(x, 0), (x+w, 0), (x+w-3, 70), (x+w+12, 89),
                  (x-12, 89), (x+2, 69)], fill='#263c36')
draw.polygon([(0, 79), (35, 75), (63, 85), (95, 93), (125, 81),
              (154, 78), (191, 83), (191, 104), (0, 104)], fill='#171f29')
draw.polygon([(0, 82), (36, 78), (71, 89), (110, 94), (154, 81),
              (191, 86), (191, 94), (152, 87), (112, 101), (67, 95),
              (40, 84), (0, 89)], fill='#4c5740')
creatures = Image.open(GAME / 'aventura.png').convert('RGBA')
guardian = creatures.crop((0, 44, 48, 88))
forest.alpha_composite(guardian, (140, 45))
chicken(forest, 40, 80, flip=True)
draw = ImageDraw.Draw(forest)
draw.polygon([(100, 66), (109, 60), (119, 63), (122, 75), (111, 83),
              (99, 78)], fill='#ae7f55')
draw.polygon([(102, 67), (110, 63), (117, 66), (118, 74), (110, 79),
              (102, 76)], fill=GOLD)
draw.line((106, 69, 114, 68), fill='#a56649')
draw.line((106, 73, 113, 72), fill='#a56649')
for x, y in [(94, 64), (124, 58), (124, 80), (100, 56)]:
    draw.line((x-2, y, x+2, y), fill=GOLD)
    draw.line((x, y-2, x, y+2), fill=GOLD)
forest.save(OUT / 'story_forest.png', optimize=True)


def kitchen_scene():
    scene = Image.new('RGBA', (192, 105), '#29222a')
    draw = ImageDraw.Draw(scene)
    for y in range(0, 88, 9):
        for x in range(-8 if y % 2 else 0, 192, 16):
            draw.rectangle((x, y, x + 14, y + 7), fill='#3a2c32')
    for y in (13, 29):
        draw.rectangle((0, y, 191, y + 5), fill=INK)
        draw.line((0, y + 1, 191, y + 1), fill='#965842', width=2)
    for x in (10, 133, 164):
        draw.rectangle((x + 7, 17, x + 12, 57), fill='#905442')
        draw.rectangle((x, 47, x + 27, 88), fill='#50404a', outline=INK)
        draw.rectangle((x + 4, 57, x + 23, 82), fill='#a93f2e', outline=INK)
        for dx, h in ((7, 5), (11, 9), (16, 6), (20, 12)):
            draw.rectangle((x + dx, 79 - h, x + dx + 2, 79), fill='#ffa952')
    draw.rectangle((0, 88, 191, 104), fill='#302932')
    draw.rectangle((0, 89, 191, 90), fill='#a56850')
    for x in range(6, 192, 22):
        draw.rectangle((x, 94, x + 2, 95), fill='#6e5555')
    return scene


def cage(draw, x, floor, opened=False):
    draw.rectangle((x - 12, floor - 22, x + 12, floor), outline='#b68d78', width=2)
    if opened:
        draw.rectangle((x + 12, floor - 21, x + 23, floor - 2), outline='#8a6156')
    else:
        for dx in (-8, -4, 0, 4, 8):
            draw.line((x + dx, floor - 20, x + dx, floor), fill='#b68d78')


opening = kitchen_scene()
draw = ImageDraw.Draw(opening)
fortress(draw, 67, 23, '#644057')
draw.rectangle((88, 69, 96, 86), fill='#dc663e')
for x in (124, 153):
    draw.line((x, 30, x, 45), fill='#bd8a71')
    prisoner = atlas.crop((0, 0, 48, 48)).resize((24, 24), Image.Resampling.NEAREST)
    opening.alpha_composite(prisoner, (x - 12, 41))
    cage(draw, x, 65)
chicken(opening, 40, 91, flip=True)
opening.save(OUT / 'story_kitchen.png', optimize=True)

freedom = kitchen_scene()
draw = ImageDraw.Draw(freedom)
for x in (42, 81, 120):
    cage(draw, x, 66, opened=True)
for x, frame in ((35, 0), (62, 1), (89, 2), (121, 3)):
    chicken(freedom, x, 92, frame=frame, flip=x < 89)
book(draw, 139, 68)
freedom.save(OUT / 'ending_freedom.png', optimize=True)

dawn = Image.new('RGBA', (192, 105))
draw = ImageDraw.Draw(dawn)
for y in range(105):
    draw.line((0, y, 191, y), fill=(110 + y, 57 + y, 101 + y // 3))
draw.ellipse((107, 23, 142, 58), fill='#ffdb91')
draw.polygon([(0, 63), (38, 38), (67, 67), (106, 50), (145, 70), (191, 48),
              (191, 104), (0, 104)], fill='#8f5270')
fortress(draw, 116, 32, '#a5757c')
draw.polygon([(0, 78), (30, 74), (78, 74), (94, 84), (139, 85), (191, 77),
              (191, 104), (0, 104)], fill='#452c43')
for x in (18, 40, 60, 81):
    chicken(dawn, x, 83, flip=True)
dawn.save(OUT / 'ending_dawn.png', optimize=True)

recipe = Image.new('RGBA', (32, 32))
draw = ImageDraw.Draw(recipe)
draw.polygon([(15, 0), (19, 6), (27, 5), (26, 12), (31, 17), (25, 21),
              (26, 27), (18, 26), (14, 31), (10, 26), (3, 27), (5, 20),
              (0, 16), (6, 11), (4, 5), (11, 6)], fill='#a36239')
book(draw, 5, 5)
recipe.save(OUT / 'recipe.png', optimize=True)

chef = Image.new('RGBA', (48 * 8, 48))
for frame in range(8):
    sprite = Image.new('RGBA', (48, 48))
    draw = ImageDraw.Draw(sprite)
    lift = 2 if frame in (1, 2) else 0
    draw.rectangle((8, 44, 19, 47), fill=INK)
    draw.rectangle((29, 44, 40, 47), fill=INK)
    draw.polygon([(6, 43), (7, 30), (14, 23), (34, 23), (41, 30), (43, 43),
                  (38, 46), (11, 46)], fill='#6c3548', outline=INK)
    draw.rectangle((11, 33, 36, 41), fill='#8b4550')
    draw.polygon([(19, 30), (33, 30), (35, 44), (17, 44)],
                 fill='#d4c3ad', outline=INK)
    draw.rectangle((16, 16 - lift, 32, 27), fill='#d08961', outline=INK)
    draw.rectangle((13, 11 - lift, 34, 17 - lift), fill='#e6bf9d', outline=INK)
    draw.polygon([(11, 11 - lift), (11, 6 - lift), (15, 3 - lift),
                  (21, 4 - lift), (24, 1), (29, 2), (31, 5 - lift),
                  (36, 5 - lift), (38, 9 - lift), (35, 13 - lift),
                  (14, 13 - lift)], fill='#f5e4c7', outline=INK)
    draw.line((20, 20, 22, 21), fill=INK, width=2)
    draw.line((27, 21, 30, 20), fill=INK, width=2)
    draw.rectangle((21, 25, 28, 26), fill=INK)
    draw.line((17, 29, 25, 32, 33, 28), fill='#ed634e', width=2)
    draw.rectangle((24, 35, 25, 37), fill='#704955')
    if frame == 3:
        draw.rectangle((1, 29, 9, 34), fill='#ed634e')
        draw.rectangle((37, 29, 46, 34), fill='#ed634e')
    if frame == 4:
        draw.rectangle((22, 23, 27, 26), fill='#643642')
    if frame >= 6:
        sprite = sprite.rotate(90, expand=False)
    chef.alpha_composite(sprite, (48 * frame, 0))
chef.save(GAME / 'chef.png', optimize=True)
