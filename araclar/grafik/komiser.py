"""Level 4 mid-boss "Demir Komiser": the robot cop of the "Cyberpunk City 2"
pack (Luis Zuno / ansimuz, kaynak/neon/polis_*.png) drawn twice as big, with
two weapons that can be shot to pieces:

  TÜFEK   his rifle. Strips with the rifle blown off (barrel gone, a
          glowing stump left in his hands) are written into hasar_t/.
  SİREN   a small siren drone that hovers over his shoulder and calls
          Reaperbots (atlas frames siren_0, siren_1 and siren_x).
          komiser.json gives the helmet top of every frame.

Strips of 64x64 frames at 1x, facing right, origin = between the feet
(31, 63); the game draws them 2x (game/enemies/ara_komiser.gd):

  Idle (1, rifle lowered)  Aim (1)  Run (10)  Jump (1)  Fall (1)

Writes ../../assets/neon/komiser/<'' | hasar_t>/<Strip>.png, komiser.json.
frames() gives the beacon for the sprite atlas.

    python3 komiser.py
"""
import json
import os

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'kaynak', 'neon')
OUT = os.path.join(HERE, '..', '..', 'assets', 'neon', 'komiser')
F = 64
EMBER = [(255, 214, 120), (255, 140, 50), (196, 64, 28), (96, 28, 22)]

STRIPS = {
    'Idle': ['polis_dur_2'],
    'Aim': ['polis_dur_3'],
    'Run': ['polis_kos_%d' % i for i in range(1, 11)],
    'Jump': ['polis_kos_5'],
    'Fall': ['polis_kos_4'],
}


def cell(name):
    im = Image.open(os.path.join(SRC, name + '.png')).convert('RGBA').transpose(Image.FLIP_LEFT_RIGHT)
    out = Image.new('RGBA', (F, F), (0, 0, 0, 0))
    out.alpha_composite(im, (1, 0))
    return out


def head_top(im):
    """Top middle of the helmet (where the beacon sits)."""
    px = im.load()
    for y in range(F):
        xs = [x for x in range(F) if px[x, y][3]]
        if xs:
            return [(min(xs) + max(xs)) // 2, y]
    return [31, 8]


def gun_box(strip):
    """Where the rifle is in the frame (x0, y0, x1, y1)."""
    if strip == 'Idle':
        return (6, 44, 18, 62)          # hanging down at his side
    return (43, 22, 63, 39)              # held forward at the chest


def break_gun(im, strip):
    """The rifle blown off: everything past his hands is gone, a glowing
    torn end is left."""
    im = im.copy()
    px = im.load()
    x0, y0, x1, y1 = gun_box(strip)
    rows = []
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if px[x, y][3]:
                px[x, y] = (0, 0, 0, 0)
                rows.append((x, y))
    # glowing edge on the stump: the last pixel before the cut on each row
    # (or column for the hanging rifle)
    if strip == 'Idle':
        for x in range(x0, x1 + 1):
            y = y0 - 1
            if px[x, y][3]:
                px[x, y] = EMBER[(x * 3) % 3 + 1] + (255,)
    else:
        for y in range(y0, y1 + 1):
            x = x0 - 1
            if px[x, y][3]:
                px[x, y] = EMBER[(y * 3) % 3 + 1] + (255,)
                if y % 3 == 0 and px[x - 1, y][3]:
                    px[x - 1, y] = EMBER[0] + (255,)
    return im


def beacon(state):
    """The siren drone that hovers over his shoulder: a small grey hover pod
    with a red-blue light bar. 0/1 flash, 2 broken. Origin = its middle."""
    im = Image.new('RGBA', (22, 13), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    k = (26, 5, 33, 255)
    body = (120, 116, 140, 255) if state < 2 else (52, 44, 60, 255)
    d.rounded_rectangle([3, 5, 18, 10], 2, fill=body, outline=k)
    d.line([5, 6, 16, 6], fill=(180, 176, 200, 255) if state < 2 else (70, 60, 76, 255))
    # side rotors
    for x in (0, 17):
        d.rectangle([x, 4, x + 4, 5], fill=(60, 56, 80, 255))
    d.point((10, 9), fill=(255, 210, 120, 255) if state < 2 else EMBER[2] + (255,))
    if state == 2:
        d.rectangle([7, 2, 14, 4], fill=(40, 30, 46, 255), outline=k)
        d.point((9, 3), fill=EMBER[1] + (255,))
        d.point((12, 2), fill=EMBER[2] + (255,))
        return im
    red, blue = (255, 40, 60), (40, 120, 255)
    a, b = (red, blue) if state == 0 else (blue, red)
    d.rectangle([6, 1, 15, 4], fill=k)
    d.rectangle([7, 2, 10, 4], fill=a + (255,))
    d.rectangle([11, 2, 14, 4], fill=b + (255,))
    d.point((8 if state == 0 else 13, 2), fill=(255, 240, 250, 255))
    return im


def frames():
    return {'siren_%d' % i: (beacon(i), 11, 6) for i in range(2)} | {'siren_x': (beacon(2), 11, 6)}


def build():
    anchors = {}
    for sub in ('', 'hasar_t'):
        os.makedirs(os.path.join(OUT, sub), exist_ok=True)
    for strip, names in STRIPS.items():
        cells = [cell(n) for n in names]
        anchors[strip] = [head_top(c) for c in cells]
        for sub in ('', 'hasar_t'):
            im = Image.new('RGBA', (F * len(cells), F), (0, 0, 0, 0))
            for i, c in enumerate(cells):
                im.alpha_composite(break_gun(c, strip) if sub else c, (i * F, 0))
            im.save(os.path.join(OUT, sub, strip + '.png'))
    with open(os.path.join(OUT, 'komiser.json'), 'w') as f:
        json.dump(anchors, f)
    print('komiser:', len(STRIPS), 'strips')


if __name__ == '__main__':
    build()
    out = Image.new('RGBA', (F * 13 * 2, F * 2 * 2), (40, 30, 60, 255))
    i = 0
    for strip, names in STRIPS.items():
        for k, n in enumerate(names):
            c = cell(n)
            hx, hy = head_top(c)
            for row, im in enumerate((c, break_gun(c, strip))):
                im = im.copy()
                im.alpha_composite(beacon(row * 2), (hx - 11, max(0, hy - 14)))
                out.alpha_composite(im.resize((F * 2, F * 2), Image.NEAREST), (i * F * 2, row * F * 2))
            i += 1
    out.save(os.path.join(os.environ.get('TMPDIR', '/tmp'), 'komiser.png'))
