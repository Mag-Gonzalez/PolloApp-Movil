"""Build the game atlas and animated contact sheet with Pillow."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / 'assets/game'
CELL = (26, 48)
ATLAS_CELL = (48, 48)
INK = '#29180c'
GOLD = '#ffcf63'
SHADE = '#b7782a'


def load_pose(name):
    source = Image.open(ASSETS / f'pollo_{name}.png').convert('RGBA')
    small = source.resize((round(44 * source.width / source.height), 44),
                          Image.Resampling.LANCZOS)
    # Use opaque palette pixels to keep the outline and eye whites crisp.
    colors = ['#21170d', '#563113', '#90501c', '#ba7729', '#dc9335',
              '#edae4e', GOLD, '#fff7df', '#ffffff']
    palette = Image.new('P', (1, 1))
    palette.putpalette([int(color[i:i+2], 16) for color in colors
                        for i in (1, 3, 5)])
    pixels = small.convert('RGB').quantize(palette=palette, dither=Image.Dither.NONE)
    result = pixels.convert('RGBA')
    result.putalpha(small.getchannel('A').point(lambda value: 255 if value >= 120 else 0))
    return result


walk_one, walk_two, jump, hurt = map(load_pose, ['walk_1', 'walk_2', 'jump', 'hurt'])


def original(pose, lift=0):
    frame = Image.new('RGBA', CELL)
    frame.paste(pose, ((CELL[0] - pose.width) // 2, 4 - lift), pose)
    return frame


def chicken(left_leg, right_leg, *, shift=0, squash=0, face='smile'):
    frame = Image.new('RGBA', CELL)
    body = walk_one.crop((0, 0, walk_one.width, 38))
    ImageDraw.Draw(body).rectangle((0, 37, 6, 37), fill=(0, 0, 0, 0))
    if squash:
        body = body.resize((body.width + 2, body.height - squash), Image.Resampling.NEAREST)
    pen = ImageDraw.Draw(frame)
    for points, color in [(left_leg, SHADE), (right_leg, GOLD)]:
        pen.line(points, fill=INK, width=3)
        pen.line(points, fill=color)
        pen.point(points[-1], fill=color)
    x = (CELL[0] - body.width) // 2
    y = 4 + shift + squash
    frame.paste(body, (x, y), body)
    if face == 'blink':
        pen.rectangle((6, y + 13, 10, y + 14), fill=GOLD)
        pen.rectangle((13, y + 13, 17, y + 14), fill=GOLD)
        pen.line((6, y + 14, 10, y + 14), fill=INK)
        pen.line((13, y + 14, 17, y + 14), fill=INK)
    if face == 'cheer':
        pen.polygon([(8, y+23), (15, y+22), (14, y+25), (10, y+26)], fill=INK)
        pen.line((10, y+25, 13, y+25), fill='#ff7852')
    return frame


stand = [(11, 40), (10, 44), (10, 46), (7, 46)]
plant = [(15, 40), (16, 44), (17, 46), (15, 46)]
idle = chicken(stand, plant)
passing = chicken([(11, 39), (13, 43), (11, 45), (9, 45)], plant, shift=-1)
passing_back = chicken(stand, [(15, 39), (13, 42), (15, 44), (18, 44)], shift=-1)
stretch = chicken([(11, 38), (8, 41), (5, 44), (3, 44)],
                  [(15, 38), (18, 41), (21, 44), (23, 44)], shift=-2)
tuck = chicken([(11, 38), (9, 41), (12, 43), (10, 45)],
               [(15, 38), (17, 41), (15, 44), (18, 45)], shift=-2)
drop = chicken([(11, 40), (9, 43), (9, 46), (6, 46)],
               [(15, 40), (17, 43), (18, 46), (16, 46)])


def crouch_pose(pose):
    """Squash the approved pose around its feet without adding limbs."""
    frame = Image.new('RGBA', CELL)
    squat = pose.resize((CELL[0], 29), Image.Resampling.NEAREST)
    frame.paste(squat, (0, CELL[1] - squat.height), squat)
    return frame


def fallen(angle):
    closed = chicken(stand, plant, face='blink')
    body = closed.crop(closed.getbbox())
    body = body.rotate(angle, Image.Resampling.NEAREST, expand=True)
    body = body.crop(body.getbbox())
    frame = Image.new('RGBA', ATLAS_CELL)
    frame.paste(body, ((ATLAS_CELL[0] - body.width) // 2, ATLAS_CELL[1] - body.height), body)
    return frame


def food_enemy(kind, pose):
    """One 20x18 actor pose, anchored to the same baseline as the patrol."""
    sprite = Image.new('RGBA', (20, 18))
    pen = ImageDraw.Draw(sprite)
    pickle = kind == 'pickle'
    outline = '#3c2418'
    core, shade, light = (('#81a34a', '#526e37', '#b6c866') if pickle else
                          ('#d14a37', '#952f2b', '#fc8051'))
    if pose == 'flat':
        pen.polygon([(1, 16), (3, 13), (8, 14), (11, 12), (16, 13),
                     (18, 15), (18, 17), (1, 17)], fill=outline)
        pen.line((4, 15, 15, 15), fill=shade, width=2)
        pen.line((11, 14, 14, 14), fill=light)
    else:
        lift = {'step_a': 0, 'step_b': 0, 'pass': 1, 'idle': 0,
                'blink': 0, 'stun': 2, 'slump': -2}[pose]
        if pickle:
            pen.polygon([(5, 2-lift), (13, 2-lift), (16, 5-lift), (17, 12-lift),
                         (13, 15-lift), (6, 15-lift), (3, 12-lift), (3, 5-lift)],
                        fill=outline)
            pen.rectangle((5, 5-lift, 14, 12-lift), fill=core)
            pen.rectangle((7, 3-lift, 12, 13-lift), fill=core)
            pen.line((5, 9-lift, 5, 12-lift), fill=shade, width=2)
            pen.line((7, 4-lift, 11, 4-lift), fill=light)
            pen.point((7, 11-lift), fill=light)
            pen.point((8, 12-lift), fill=shade)
        else:
            pen.polygon([(1, 10-lift), (4, 11-lift), (7, 9-lift), (8, 5-lift),
                         (11, 4-lift), (15, 4-lift), (17, 7-lift), (18, 11-lift),
                         (16, 14-lift), (12, 15-lift), (6, 15-lift), (3, 13-lift)],
                        fill=outline)
            pen.polygon([(3, 11-lift), (6, 12-lift), (9, 8-lift),
                         (9, 6-lift), (15, 5-lift), (17, 9-lift), (16, 12-lift),
                         (12, 14-lift), (6, 14-lift)], fill=core)
            pen.line((5, 13-lift, 14, 13-lift), fill=shade, width=2)
            pen.line((9, 7-lift, 11, 6-lift), fill=light)
            pen.point((8, 9-lift), fill=light)
            pen.line([(10, 4-lift), (9, 3-lift), (8, 3-lift), (7, 2-lift)],
                     fill='#516f35', width=2)
            pen.point((8, 2-lift), fill='#aab057')
        if pose in ('blink', 'stun', 'slump'):
            pen.line((10, 8-lift, 12, 8-lift), fill=outline)
            pen.line((14, 8-lift, 16, 8-lift), fill=outline)
        else:
            for x in (10, 14):
                pen.rectangle((x, 7-lift, x+2, 9-lift), fill='#fff2d8')
                pen.line((x+2, 8-lift, x+2, 9-lift), fill=outline)
            pen.line((10, 7-lift, 11, 7-lift), fill=outline)
            pen.line((14, 7-lift, 15, 7-lift), fill=outline)
        pen.line((13, 11-lift, 15, 11-lift), fill=outline)
        for x, y in {'step_a': [(5, 15), (13, 14)], 'step_b': [(7, 14), (14, 15)],
                     'pass': [(8, 15), (12, 15)], 'idle': [(6, 15), (12, 15)],
                     'blink': [(6, 15), (12, 15)], 'stun': [(6, 13), (12, 14)],
                     'slump': [(6, 15), (12, 15)]}[pose]:
            pen.rectangle((x, y, x+3, min(y+2, 17)), fill=outline)
            pen.line((x+1, y+1, x+2, y+1), fill=shade)
    frame = Image.new('RGBA', CELL)
    frame.paste(sprite, (3, 18), sprite)
    return frame


def poses(kind, names):
    return [food_enemy(kind, name) for name in names.split()]


# Row order and timing match CharacterClip in character_animation.dart.
clips = [
    ('Pollo / Reposo', [idle, chicken(stand, plant, shift=-1), idle,
                       chicken(stand, plant, face='blink')], 260),
    ('Pollo / Caminar', [original(walk_one), passing, original(walk_two), passing_back], 125),
    ('Pollo / Correr', [stretch, passing_back, original(walk_two, lift=2), tuck], 75),
    ('Pollo / Saltar', [original(jump), tuck, original(jump, lift=2)], 85),
    ('Pollo / Caer', [tuck, drop], 80),
    ('Pollo / Aterrizar', [chicken(stand, plant, squash=3), chicken(stand, plant, squash=1), idle], 50),
    ('Pollo / Daño', [original(hurt, lift=1), original(hurt), original(jump)], 150),
    ('Pollo / Morir', [original(hurt), fallen(-14), fallen(-30), fallen(-84)], 160),
    ('Pollo / Celebrar', [chicken(stand, plant, squash=2), chicken(
        [(11, 35), (9, 38), (12, 41), (10, 42)],
        [(15, 35), (17, 38), (15, 41), (18, 42)], shift=-4, face='cheer'),
        chicken(stand, plant, face='cheer'), idle], 200),
    ('Chile / Patrulla', poses('pepper', 'step_a pass step_b pass'), 110),
    ('Chile / Reposo', poses('pepper', 'idle blink'), 320),
    ('Chile / Derrota', poses('pepper', 'stun slump flat'), 140),
    ('Pepinillo / Patrulla', poses('pickle', 'step_a pass step_b pass'), 110),
    ('Pepinillo / Reposo', poses('pickle', 'idle blink'), 320),
    ('Pepinillo / Derrota', poses('pickle', 'stun slump flat'), 140),
    ('Pollo / Agacharse', [crouch_pose(idle), crouch_pose(passing)], 140),
]

atlas = Image.new('RGBA', (4 * ATLAS_CELL[0], len(clips) * ATLAS_CELL[1]))
for row, (_, frames, _) in enumerate(clips):
    for col, frame in enumerate(frames):
        atlas.paste(frame, (col * ATLAS_CELL[0] + (ATLAS_CELL[0] - frame.width) // 2,
                            row * ATLAS_CELL[1]))
atlas.save(ASSETS / 'personajes.png', optimize=True)

font = ImageFont.load_default(size=13)
preview = []
for tick in range(0, 2400, 40):
    board = Image.new('RGB', (632, 12 + ((len(clips) + 3) // 4) * 197), '#21150f')
    pen = ImageDraw.Draw(board)
    for index, (label, frames, interval) in enumerate(clips):
        x, y = 10 + index % 4 * 155, 10 + index // 4 * 197
        pen.rectangle((x, y, x+145, y+184), fill='#77523d')
        pen.text((x+9, y+9), label, font=font, fill='#fff7df')
        pen.line((x+10, y+172, x+135, y+172), fill='#b6906d')
        step = tick // interval
        if 3 <= index <= 7 or index in (11, 14):
            step = min((tick % 1200) // interval, len(frames) - 1)
        frame = frames[step % len(frames)]
        if index >= 9 and label != 'Pollo / Agacharse':
            frame = frame.crop((3, 18, 23, 36))
        frame = frame.resize((frame.width*3, frame.height*3), Image.Resampling.NEAREST)
        board.paste(frame, (x+(146-frame.width)//2, y+172-frame.height), frame)
    preview.append(board)
preview[0].save(ROOT / 'personajes-preview.gif', save_all=True,
                append_images=preview[1:], duration=40, loop=0, optimize=True)
