"""Level 1 boss: "Demir Kale", an armoured siege tank that rolls in from the
right. Drawn procedurally (polygons, bevels, rivets) and outlined.
Origin of the hull frames: the middle of the tracks' ground contact."""
import math
import random
from PIL import Image, ImageDraw
from piksel import Canvas, hexc, outlined, OUTLINE, Part
import dusmanlar

C = {
    'hl': hexc('c8c8d8'), 'h1': hexc('8e8ea6'), 'h2': hexc('5c5c76'), 'h3': hexc('3a3a50'),
    'h4': hexc('26263a'),
    'r1': hexc('ff5040'), 'r2': hexc('c02830'), 'r3': hexc('701828'),
    'y1': hexc('ffd040'), 'y2': hexc('b08010'), 'bk': hexc('1c1a26'),
    'eye': hexc('ffef80'), 'core': hexc('ff6a30'),
    't1': hexc('6a6a7a'), 't2': hexc('44444f'), 't3': hexc('2a2a33'),
}
W, H = 146, 76          # hull image size
OX, OY = 78, 74         # origin inside it (track bottom centre)


def _img():
    return Image.new('RGBA', (W, H), (0, 0, 0, 0))


def _pt(x, y):
    return (OX + x, OY + y)


def poly(d, pts, fill):
    d.polygon([_pt(x, y) for x, y in pts], fill=fill + (255,))


def rect(d, x0, y0, x1, y1, fill):
    d.rectangle([_pt(x0, y0), _pt(x1, y1)], fill=fill + (255,))


def bevel(d, x0, y0, x1, y1, base, light, dark):
    rect(d, x0, y0, x1, y1, base)
    d.line([_pt(x0, y0), _pt(x1, y0)], fill=light + (255,))
    d.line([_pt(x0, y0), _pt(x0, y1)], fill=light + (255,))
    d.line([_pt(x0, y1), _pt(x1, y1)], fill=dark + (255,))
    d.line([_pt(x1, y0), _pt(x1, y1)], fill=dark + (255,))


def rivets(d, x0, x1, y, step=8):
    for x in range(x0, x1 + 1, step):
        d.point(_pt(x, y), fill=C['hl'] + (255,))
        d.point(_pt(x + 1, y + 1), fill=C['h4'] + (255,))


def tracks(d, phase):
    # track belt with rounded ends
    poly(d, [(-58, -14), (56, -14), (62, -8), (56, -1), (-58, -1), (-64, -8)], C['t3'])
    poly(d, [(-57, -13), (55, -13), (60, -8), (55, -2), (-57, -2), (-62, -8)], C['t2'])
    # treads (animated)
    for i in range(-64, 64, 6):
        x = i + phase * 2
        if -58 <= x <= 54:
            d.line([_pt(x, -13), _pt(x, -12)], fill=C['t3'] + (255,))
            d.line([_pt(x, -3), _pt(x, -2)], fill=C['t3'] + (255,))
    # wheels
    for wx in range(-50, 56, 15):
        d.ellipse([_pt(wx - 5, -12), _pt(wx + 5, -3)], fill=C['t1'] + (255,))
        d.ellipse([_pt(wx - 3, -10), _pt(wx + 3, -5)], fill=C['t3'] + (255,))
        a = math.radians(phase * 40 + wx * 7)
        d.point(_pt(wx + round(math.cos(a) * 3), -8 + round(math.sin(a) * 2)), fill=C['hl'] + (255,))


def hull(phase=0, wrecked=False):
    im = _img()
    d = ImageDraw.Draw(im)
    tracks(d, phase)
    # skirt over the tracks
    poly(d, [(-60, -22), (58, -22), (60, -15), (-56, -15)], C['h2'])
    d.line([_pt(-58, -21), _pt(57, -21)], fill=C['h1'] + (255,))
    for x in range(-52, 56, 12):   # hazard stripes on the skirt
        poly(d, [(x, -20), (x + 4, -20), (x + 1, -16), (x - 3, -16)], C['y1'])
    # main body with a sloped front (left)
    poly(d, [(-50, -48), (46, -48), (54, -40), (56, -22), (-62, -22), (-62, -30)], C['h1'])
    poly(d, [(-50, -48), (46, -48), (50, -44), (-54, -44)], C['hl'])
    poly(d, [(-62, -30), (-50, -48), (-47, -48), (-58, -30)], C['hl'])
    # panels
    bevel(d, -36, -42, -6, -26, C['h2'], C['h1'], C['h3'])
    bevel(d, 0, -42, 30, -26, C['h2'], C['h1'], C['h3'])
    bevel(d, 34, -42, 50, -26, C['h2'], C['h1'], C['h3'])
    rivets(d, -34, 48, -45)
    rivets(d, -58, 52, -24, 10)
    # emblem: red diamond with a slit eye
    poly(d, [(15, -40), (23, -34), (15, -28), (7, -34)], C['r2'])
    poly(d, [(15, -38), (21, -34), (15, -30), (9, -34)], C['r1'])
    d.line([_pt(11, -34), _pt(19, -34)], fill=C['bk'] + (255,))
    # vents
    for y in range(-40, -28, 3):
        d.line([_pt(-32, y), _pt(-10, y)], fill=C['h3'] + (255,))
    # exhaust stack at the back
    bevel(d, 40, -60, 46, -48, C['h2'], C['h1'], C['h3'])
    rect(d, 39, -61, 47, -60, C['h3'])
    # core housing: a ram block bolted to the front, low between the tracks
    poly(d, [(-60, -30), (-50, -30), (-50, -4), (-60, -4)], C['h3'])     # mount
    poly(d, [(-76, -28), (-58, -28), (-56, -26), (-56, -6), (-58, -4), (-76, -4)], C['h2'])
    poly(d, [(-76, -28), (-58, -28), (-59, -27), (-75, -27)], C['h1'])
    poly(d, [(-74, -26), (-59, -26), (-59, -7), (-74, -7)], C['h4'])
    rivets(d, -74, -60, -6, 7)
    if wrecked:
        rnd = random.Random(5)
        px = im.load()
        for y in range(H):
            for x in range(W):
                r, g, b, a = px[x, y]
                if a:
                    k = 0.45 + 0.25 * rnd.random()
                    px[x, y] = (int(r * k), int(g * k * 0.9), int(b * k * 0.8), a)
    return outlined(im)


def core(stage):
    """Weak point on the front: 0 shut, 1 half open, 2 open, 3 open + hit flash."""
    im = Image.new('RGBA', (14, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([1, 2, 12, 13], fill=C['r3'] + (255,))
    if stage >= 1:
        d.ellipse([2, 3, 11, 12], fill=(C['r1'] if stage == 3 else C['r2']) + (255,))
        d.ellipse([4, 5, 9, 10], fill=(C['eye'] if stage == 3 else C['core']) + (255,))
        d.point((5, 6), fill=(255, 255, 255, 255))
    # shutters slide up/down
    gap = [0, 3, 7, 7][stage]
    top = 7 - gap
    bot = 8 + gap
    if top > 0:
        d.rectangle([0, 0, 13, top], fill=C['h2'] + (255,))
        d.line([0, top, 13, top], fill=C['h3'] + (255,))
        d.line([0, 0, 13, 0], fill=C['h1'] + (255,))
    if bot < 15:
        d.rectangle([0, bot, 13, 15], fill=C['h2'] + (255,))
        d.line([0, bot, 13, bot], fill=C['h1'] + (255,))
    return outlined(im)


TOP_TURRET = """
.....dddddd.....
...ddDeeeeeDd...
..dDeEEEEEEeDd..
.dDeEEEdLLdEeDd.
dDeEEEdLYYLdeeDd
dDeeEEEdLLdeeeDd
dDDDDDDDDDDDDDDd
"""
GUN = """
dMMMMMMMMMMMd
MmmmmmmmmmmmhM
MMMMMMMMMMMMM
"""


def top_turret(aim, broken=False):
    """Turret on the hull roof, origin at the barrel pivot. aim 0 left,
    1 down-left, 2 up-left, 3 up."""
    cv = Canvas(64, 64, 32, 32)
    if not broken:
        b = outlined(Part(GUN, dusmanlar.PAL).image())
        ang = [180, 205, 150, 115][aim]
        r = b.rotate(ang, expand=True, resample=Image.NEAREST)
        dx = math.cos(math.radians(ang)) * 10
        dy = -math.sin(math.radians(ang)) * 10
        cv.paste_image(r, round(dx - r.size[0] / 2), round(dy - r.size[1] / 2))
    pal = dict(dusmanlar.PAL)
    if broken:
        pal['E'] = hexc('5a5a66')
        pal['e'] = hexc('3c3c48')
        pal['L'] = hexc('3c2020')
        pal['Y'] = hexc('502828')
    cv.put(Part(TOP_TURRET, pal), -8, -3)
    return cv


def frames():
    """key -> (image, ox, oy)"""
    f = {}
    for p in range(3):
        f['boss_hull_%d' % p] = (hull(p), OX + 1, OY + 1)
    f['boss_hull_x'] = (hull(0, True), OX + 1, OY + 1)
    for s in range(4):
        f['boss_core_%d' % s] = (core(s), 8, 9)
    for a in range(4):
        cv = top_turret(a)
        f['boss_gun_%d' % a] = (cv.im, cv.ox, cv.oy)
    cv = top_turret(0, True)
    f['boss_gun_x'] = (cv.im, cv.ox, cv.oy)
    return f


if __name__ == '__main__':
    fr = frames()
    out = Image.new('RGBA', (300, 110), (70, 90, 110, 255))
    im, ox, oy = fr['boss_hull_0']
    out.alpha_composite(im, (150 - ox, 100 - oy))
    c, cx, cy = fr['boss_core_2']
    out.alpha_composite(c, (150 - 66 - cx, 100 - 17 - cy))
    g, gx, gy = fr['boss_gun_0']
    out.alpha_composite(g, (150 - 22 - gx, 100 - 52 - gy))
    g, gx, gy = fr['boss_gun_2']
    out.alpha_composite(g, (150 + 18 - gx, 100 - 52 - gy))
    out = out.resize((out.size[0] * 4, out.size[1] * 4), Image.NEAREST)
    out.save('/tmp/claude-0/-home-claude/8bde4b43-c482-52a6-8885-4cf5aa82d887/scratchpad/boss.png')
