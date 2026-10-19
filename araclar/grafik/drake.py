"""Level 3 boss "GİGA-DRAKE" - the thermal defence giant: a reactor wall
fixed to the right edge of the arena, with a rocket battery under the
ceiling, a white-hot core behind sliding shutters, a hydraulic ram low down
and the mechanical serpent (Cyber-Tooth art, magma.py) living in the lava
pool in front of it.

Keys (origin given for each):
  drake_duvar, drake_duvar_hasar   the wall (whole / torn open in its rage
                                   phase); origin = left face at floor level
  drake_roket, drake_roket_x       rocket battery (6 tubes pointing
                                   down-left) / wrecked; origin = its mount
  drake_cekirdek_0..2, _x          the core (pulsing / burnt out); centre
  drake_kapak_ust, drake_kapak_alt shutters over the core; centre of the
                                   closed core opening
  drake_piston, drake_piston_kol   ram head (origin = its back, middle) and a
                                   piece of its rod
"""
import math
import random

from PIL import Image, ImageDraw

from piksel import hexc, outlined

C = {
    'k': hexc('120c12'), 'i0': hexc('8a7884'), 'i1': hexc('5e4e5a'), 'i2': hexc('40343e'),
    'i3': hexc('2a2028'), 'i4': hexc('1c1418'),
    'h0': hexc('fff4c0'), 'h1': hexc('ffc850'), 'h2': hexc('ff7a24'), 'h3': hexc('c03a18'),
    'h4': hexc('6a1a12'), 'ye': hexc('ffcc3a'), 'cy': hexc('5ae0ff'), 'cy2': hexc('1a6a8a'),
    'red': hexc('ff3a2a'),
}
W, H = 122, 252
FLOOR = 236      # image y of the floor (origin)
CORE = (30, FLOOR - 88)
PISTON_Y = FLOOR - 22


def profile(y):
    """Left edge of the wall at image row y."""
    if y < 26:
        return 34
    if y < 74:
        return 22
    if y < 120:
        return 12
    if y < 176:
        return 4
    if y < 204:
        return 14
    return 10


def wall(damaged=False):
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    rnd = random.Random(5)
    for y in range(H):
        x0 = profile(y)
        d.line([x0, y, W - 1, y], fill=C['i2'] + (255,))
        d.point((x0, y), fill=C['i0'] + (255,))
        d.point((x0 + 1, y), fill=C['i1'] + (255,))
    # plates and their seams; some seams glow with heat
    for y in range(8, H, 24):
        x0 = profile(y)
        hot = y in (80, 152, 200)
        d.line([x0, y, W - 1, y], fill=C['h3' if hot else 'i4'] + (255,))
        d.line([x0, y + 1, W - 1, y + 1], fill=C['h2' if hot else 'i1'] + (255,))
        for x in range(x0 + 6, W - 4, 14):
            d.point((x, y + 4), fill=C['i0'] + (255,))
            d.point((x + 1, y + 5), fill=C['i4'] + (255,))
    # vertical pipes on the back
    for px, col in ((92, 'i1'), (100, 'i3'), (110, 'i1')):
        d.rectangle([px, 0, px + 5, H], fill=C[col] + (255,))
        d.line([px + 1, 0, px + 1, H], fill=C['i0'] + (255,))
        for y in range(14, H, 40):
            d.rectangle([px - 1, y, px + 6, y + 3], fill=C['i4'] + (255,))
    # warning lamps
    for ly in (40, 112, 188):
        d.rectangle([84, ly, 88, ly + 4], fill=C['i4'] + (255,))
        d.rectangle([85, ly + 1, 87, ly + 3], fill=C['red'] + (255,))
    # the core socket: an iron ring with bolts around a glowing cavity
    cx, cy = CORE
    d.ellipse([cx - 27, cy - 27, cx + 27, cy + 27], fill=C['i3'] + (255,))
    d.ellipse([cx - 25, cy - 25, cx + 25, cy + 25], fill=C['i1'] + (255,))
    d.ellipse([cx - 21, cy - 21, cx + 21, cy + 21], fill=C['i4'] + (255,))
    d.ellipse([cx - 19, cy - 19, cx + 19, cy + 19], fill=C['h4'] + (255,))
    for a in range(0, 360, 45):
        bx = cx + round(23 * math.cos(math.radians(a)))
        by = cy + round(23 * math.sin(math.radians(a)))
        d.rectangle([bx - 1, by - 1, bx + 1, by + 1], fill=C['i0'] + (255,))
    # battery bracket under the ceiling
    d.polygon([(22, 44), (40, 44), (40, 62), (30, 62)], fill=C['i3'] + (255,))
    d.line([22, 44, 40, 44], fill=C['i0'] + (255,))
    # piston housing with hazard stripes
    py = PISTON_Y
    d.rectangle([14, py - 13, 40, py + 13], fill=C['i3'] + (255,))
    d.rectangle([14, py - 10, 22, py + 10], fill=C['k'] + (255,))
    for x in range(24, 41):
        for yy in (py - 13, py - 12, py + 12, py + 13):
            d.point((x, yy), fill=C['ye' if ((x + yy) // 3) % 2 else 'k'] + (255,))
    # foundation into the lava
    for y in range(FLOOR + 2, H):
        x0 = profile(y)
        d.line([x0, y, W - 1, y], fill=C['h4' if (y - FLOOR) % 4 < 2 else 'i4'] + (255,))
    if damaged:
        # torn plates showing the glowing inside, cracks, hanging cables
        for (x, y, w, h) in ((40, 20, 30, 18), (58, 116, 22, 30), (30, 176, 40, 16), (70, 66, 18, 22)):
            # a ragged hole: jagged outline, glowing machinery inside
            cx0, cy0 = x + w / 2, y + h / 2
            pts = []
            for k in range(14):
                a = k / 14 * math.tau
                r = 0.75 + 0.25 * rnd.random()
                pts.append((cx0 + math.cos(a) * w / 2 * r, cy0 + math.sin(a) * h / 2 * r))
            d.polygon(pts, fill=C['k'] + (255,))
            inner = [(cx0 + (px - cx0) * 0.85, cy0 + (py - cy0) * 0.85) for px, py in pts]
            d.polygon(inner, fill=C['h3'] + (255,))
            inner2 = [(cx0 + (px - cx0) * 0.55, cy0 + (py - cy0) * 0.55) for px, py in pts]
            d.polygon(inner2, fill=C['h2'] + (255,))
            for k in range(0, int(w * 0.8), 4):
                d.line([x + w * 0.1 + k, y + 2, x + w * 0.1 + k, y + h - 2], fill=C['h4'] + (255,))
            for k in range(5):
                d.point((x + rnd.randint(3, w - 3), y + rnd.randint(3, h - 3)), fill=C['h1'] + (255,))
        for x0, y0 in ((60, 38), (48, 138), (78, 92)):
            pts = [(x0, y0)]
            for k in range(8):
                pts.append((pts[-1][0] + rnd.randint(-2, 2), pts[-1][1] + 3))
            d.line(pts, fill=C['k'] + (255,))
            d.line([(p[0] + 1, p[1]) for p in pts], fill=C['cy2'] + (255,))
            d.point(pts[-1], fill=C['cy'] + (255,))
        for k in range(14):
            x, y = rnd.randint(20, 100), rnd.randint(10, 230)
            ln = rnd.randint(4, 10)
            d.line([x, y, x + rnd.randint(-3, 3), y + ln], fill=C['k'] + (255,))
    return outlined(im, C['k'])


def battery(broken=False):
    im = Image.new('RGBA', (52, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # box hanging from the bracket (top right), tubes face down-left
    body = [(6, 8), (44, 2), (50, 10), (50, 30), (12, 38), (6, 30)]
    d.polygon(body, fill=C['i2' if not broken else 'i4'] + (255,))
    d.line([(6, 8), (44, 2)], fill=C['i0' if not broken else 'i2'] + (255,))
    if not broken:
        for r in range(2):
            for c in range(3):
                x, y = 9 + c * 11, 14 + r * 11 + (2 - c) * -2 + 4
                d.ellipse([x, y, x + 7, y + 7], fill=C['k'] + (255,))
                d.ellipse([x + 2, y + 2, x + 5, y + 5], fill=C['h3'] + (255,))
                d.point((x + 3, y + 3), fill=C['h1'] + (255,))
        for x in range(10, 48, 4):
            d.point((x, 33 - (x - 10) // 6), fill=C['ye'] + (255,))
    else:
        rnd = random.Random(9)
        d.polygon([(10, 6), (22, 14), (30, 4), (40, 12), (44, 2)], fill=(0, 0, 0, 0))
        for k in range(5):
            x, y = 10 + k * 8, 16 + (k % 2) * 8
            d.rectangle([x, y, x + 5, y + 5], fill=C['k'] + (255,))
            d.point((x + 2, y + 1), fill=C['h2'] + (255,))
        for k in range(10):
            d.point((rnd.randint(8, 46), rnd.randint(8, 34)), fill=C['h3' if k % 2 else 'h2'] + (255,))
        d.line([(30, 30), (26, 38), (28, 40)], fill=C['i1'] + (255,))
    return outlined(im, C['k'])


def core(stage):
    im = Image.new('RGBA', (40, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = 20
    if stage == 'x':
        d.ellipse([c - 16, c - 16, c + 16, c + 16], fill=C['i4'] + (255,))
        d.ellipse([c - 11, c - 11, c + 11, c + 11], fill=C['h4'] + (255,))
        d.line([c - 10, c - 4, c + 2, c + 1, c + 9, c - 6], fill=C['k'] + (255,))
        d.point((c + 3, c + 6), fill=C['h3'] + (255,))
        return im
    r = 16 + (1 if stage == 1 else 0)
    for k, col in ((r, 'h3'), (r - 3, 'h2'), (r - 7, 'h1'), (r - 11, 'h0')):
        d.ellipse([c - k, c - k, c + k, c + k], fill=C[col] + (255,))
    for a in range(stage * 20, 360, 60):
        x = c + round(9 * math.cos(math.radians(a)))
        y = c + round(9 * math.sin(math.radians(a)))
        d.point((x, y), fill=C['h0'] + (255,))
    return im


def shutter(top):
    im = Image.new('RGBA', (44, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if top:
        d.pieslice([0, 2, 43, 45], 180, 360, fill=C['i1'] + (255,))
        d.pieslice([3, 5, 40, 42], 180, 360, fill=C['i2'] + (255,))
        for x in range(2, 42):
            d.point((x, 22), fill=C['ye' if (x // 3) % 2 else 'k'] + (255,))
            d.point((x, 23), fill=C['k'] + (255,))
        d.line([8, 12, 36, 12], fill=C['i0'] + (255,))
    else:
        d.pieslice([0, -22, 43, 21], 0, 180, fill=C['i1'] + (255,))
        d.pieslice([3, -19, 40, 18], 0, 180, fill=C['i2'] + (255,))
        for x in range(2, 42):
            d.point((x, 0), fill=C['k'] + (255,))
            d.point((x, 1), fill=C['ye' if (x // 3) % 2 else 'k'] + (255,))
        d.line([8, 11, 36, 11], fill=C['i3'] + (255,))
    return outlined(im, C['k'])


def piston():
    im = Image.new('RGBA', (28, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([2, 0, 27, 23], fill=C['i1'] + (255,))
    d.rectangle([0, 3, 4, 20], fill=C['i0'] + (255,))
    d.line([2, 0, 27, 0], fill=C['i0'] + (255,))
    for y in range(4, 22, 2):
        for x in range(8, 26):
            if ((x + y) // 3) % 2:
                d.point((x, y), fill=C['ye'] + (255,))
    rod = Image.new('RGBA', (16, 10), (0, 0, 0, 0))
    dr = ImageDraw.Draw(rod)
    dr.rectangle([0, 1, 15, 8], fill=C['i1'] + (255,))
    dr.line([0, 2, 15, 2], fill=C['i0'] + (255,))
    dr.line([0, 7, 15, 7], fill=C['i3'] + (255,))
    return outlined(im, C['k']), rod


def frames():
    f = {}
    f['drake_duvar'] = (wall(False), 1, FLOOR + 1)
    f['drake_duvar_hasar'] = (wall(True), 1, FLOOR + 1)
    f['drake_roket'] = (battery(False), 44, 4)
    f['drake_roket_x'] = (battery(True), 44, 4)
    for s in (0, 1, 2):
        f['drake_cekirdek_%d' % s] = (core(s), 20, 20)
    f['drake_cekirdek_x'] = (core('x'), 20, 20)
    f['drake_kapak_ust'] = (shutter(True), 23, 24)
    f['drake_kapak_alt'] = (shutter(False), 23, 1)
    head, rod = piston()
    f['drake_piston'] = (head, 27, 12)
    f['drake_piston_kol'] = (rod, 0, 5)
    return f


if __name__ == '__main__':
    import os
    fr = frames()
    out = Image.new('RGBA', (420, 270), (60, 30, 40, 255))
    for i, k in enumerate(('drake_duvar', 'drake_duvar_hasar')):
        im, ox, oy = fr[k]
        bx = 120 + i * 160
        out.alpha_composite(im, (bx - ox, 250 - oy))
        cx, cy = bx + CORE[0], 250 - (FLOOR - CORE[1])
        c, cox, coy = fr['drake_cekirdek_0']
        out.alpha_composite(c, (cx - cox, cy - coy))
        if i == 0:
            for kk in ('drake_kapak_ust', 'drake_kapak_alt'):
                s, sx, sy = fr[kk]
                out.alpha_composite(s, (cx - sx, cy - sy))
        b, bxo, byo = fr['drake_roket' if i == 0 else 'drake_roket_x']
        out.alpha_composite(b, (bx + 30 - bxo, 250 - (FLOOR - 50) - byo))
        p, pxo, pyo = fr['drake_piston']
        out.alpha_composite(p, (bx + 14 - pxo, 250 - (FLOOR - PISTON_Y) - pyo))
    out.resize((840, 540), Image.NEAREST).save(os.path.join(os.environ.get('TMPDIR', '/tmp'), 'drake.png'))
