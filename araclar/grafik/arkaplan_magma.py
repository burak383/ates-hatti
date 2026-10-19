"""Backgrounds of level 3 ("Proje Magma"), one set per part of the level
(the game fades between them as the camera moves on, see game/arka_plan.gd):

  kanyon   red canyon at sunset: sky with a low sun (fixed), far mesas
           (slow) and the enemy base - the "GB Brawler Military Base" scene
           the player added, recoloured to dusk silhouettes (faster)
  saft     inside the base: dark steel wall with pipes and warning lamps,
           and nearer girders; both repeat up and down for the shaft
  reaktor  the reactor core: the "Living Tissue" background tile (ansimuz),
           tinted hot, and a lava glow rising from below

Writes ../../assets/magma/bg/*.png
"""
import math
import os
import random

from PIL import Image, ImageDraw

from piksel import hexc

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets', 'magma', 'bg')


def _grad(px, w, y0, y1, a, b, dither=True):
    for y in range(y0, y1):
        u = (y - y0) / max(1, y1 - y0 - 1)
        for x in range(w):
            uu = u + ((0.05 if (x + y) % 2 else -0.05) if dither else 0)
            q = round(max(0, min(1, uu)) * 6) / 6
            px[x, y] = tuple(int(a[i] + (b[i] - a[i]) * q) for i in range(3)) + (255,)


def sky(w=426, h=240):
    im = Image.new('RGBA', (w, h))
    px = im.load()
    _grad(px, w, 0, 90, hexc('1c0a26'), hexc('6a1a3a'))
    _grad(px, w, 90, 150, hexc('6a1a3a'), hexc('e0502a'))
    _grad(px, w, 150, h, hexc('e0502a'), hexc('ffb050'))
    d = ImageDraw.Draw(im)
    # low sun with bands cut through it
    cx, cy, r = 300, 168, 34
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=hexc('ffd27a') + (255,))
    d.ellipse([cx - r + 6, cy - r + 6, cx + r - 6, cy + r - 6], fill=hexc('fff0b0') + (255,))
    for i, y in enumerate(range(cy + 6, cy + r, 7)):
        d.rectangle([cx - r, y, cx + r, y + 1 + i // 2], fill=hexc('f0803a') + (255,))
    # long thin clouds
    rnd = random.Random(3)
    for _ in range(9):
        y = rnd.randint(40, 140)
        x = rnd.randint(0, w)
        ln = rnd.randint(30, 90)
        col = hexc('9a3448') if y < 100 else hexc('ff8a4a')
        for k in range(ln):
            px[(x + k) % w, y] = col + (255,)
            if 4 < k < ln - 6:
                px[(x + k + 3) % w, y + 1] = col + (255,)
    # stars in the top
    for _ in range(40):
        x, y = rnd.randint(0, w - 1), rnd.randint(0, 60)
        px[x, y] = hexc('e8c8f0') + (255,)
    return im


def mesas(w=640, h=130):
    """Canyon walls and buttes in two depths (far ones lighter, in the haze),
    lit red on top by the sunset."""
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    px = im.load()
    rnd = random.Random(11)
    layers = ((hexc('6a2a44'), hexc('a04450'), 0.0), (hexc('3e1630'), hexc('7a2a3c'), 26.0))
    for col, rim, drop in layers:
        top = [h * 0.55 + drop] * w
        x = 0
        while x < w:
            width = rnd.randint(50, 130)
            height = rnd.uniform(28, 70) + (0 if drop == 0 else -10)
            cliff = rnd.randint(5, 12)
            base_y = h * 0.62 + drop
            for k in range(-cliff, width + cliff):
                xx = (x + k) % w
                if k < 0:
                    t = base_y - height * (1 - (-k) / cliff) ** 0.6
                elif k >= width:
                    t = base_y - height * (1 - (k - width) / cliff) ** 0.6
                else:
                    t = base_y - height + rnd.choice((0, 0, 0, 1, -1))
                top[xx] = min(top[xx], t)
            x += width + rnd.randint(10, 60)
        for xx in range(w):
            t = int(top[xx])
            for y in range(max(0, t), h):
                d = y - t
                if d <= 1:
                    c = rim
                elif d % 11 == 0 or (d % 11 == 1 and xx % 3 == 0):
                    c = tuple(max(0, v - 14) for v in col)
                elif xx % 23 == 0 and d > 4:
                    c = tuple(max(0, v - 10) for v in col)
                else:
                    c = col
                px[xx, y] = c + (255,)
    return im


def base(h_cut=(54, 215)):
    """The military base scene, recoloured to a dusk silhouette."""
    src = Image.open(os.path.join(HERE, 'kaynak', 'askeri_us.png')).convert('RGBA').crop((0, h_cut[0], 790, h_cut[1]))
    w, h = src.size
    px = src.load()
    light = (139, 172, 15)
    # the sky: everything light that touches the top edge or lies above the
    # fence between the buildings
    seen = set()
    stack = [(x, y) for y in (0, 1, 2) for x in range(w) if px[x, y][:3] in (light, (155, 188, 15))]
    stack += [(x, y) for x in range(272, 412) for y in range(0, 40) if px[x, y][:3] in (light, (155, 188, 15))]
    stack += [(x, y) for x in range(560, 640) for y in range(0, 40) if px[x, y][:3] in (light, (155, 188, 15))]
    stack += [(x, y) for x in range(724, 790) for y in range(0, 70) if px[x, y][:3] in (light, (155, 188, 15))]
    while stack:
        x, y = stack.pop()
        if (x, y) in seen or not (0 <= x < w and 0 <= y < h):
            continue
        if px[x, y][:3] not in (light, (155, 188, 15)):
            continue
        seen.add((x, y))
        stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    pal = {(15, 56, 15): hexc('1a0c1c'), (48, 98, 48): hexc('3a1a30'), light: hexc('5c2a3a'),
           (155, 188, 15): hexc('ffb060')}
    out = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    op = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if not a or (x, y) in seen:
                continue
            op[x, y] = pal.get((r, g, b), hexc('3a1a30')) + (255,)
    return out


def wall(w=426, h=256):
    """Inside the base: steel panels, pipes and warning lamps (tiles up/down)."""
    im = Image.new('RGBA', (w, h), hexc('1a1218') + (255,))
    d = ImageDraw.Draw(im)
    for x in range(0, w, 71):
        d.rectangle([x, 0, x + 69, h], fill=hexc('22181e') + (255,))
        d.line([x, 0, x, h], fill=hexc('2e2228') + (255,))
        d.line([x + 69, 0, x + 69, h], fill=hexc('120c10') + (255,))
        for y in range(0, h, 64):
            d.line([x, y, x + 69, y], fill=hexc('120c10') + (255,))
            d.line([x, y + 1, x + 69, y + 1], fill=hexc('2e2228') + (255,))
            for rx in (x + 4, x + 64):
                d.point((rx, y + 5), fill=hexc('3e3036') + (255,))
                d.point((rx, y + 58), fill=hexc('3e3036') + (255,))
    for px_, col in ((30, '3a2a26'), (37, '2c201e'), (180, '3a2a26'), (300, '402c22'), (306, '2c201e')):
        d.rectangle([px_, 0, px_ + 4, h], fill=hexc(col) + (255,))
        d.line([px_ + 1, 0, px_ + 1, h], fill=hexc('5a4034') + (255,))
        for y in range(10, h, 48):
            d.rectangle([px_ - 1, y, px_ + 5, y + 3], fill=hexc('2a1e1c') + (255,))
    for lx, ly in ((110, 40), (250, 104), (380, 168), (110, 232)):
        d.rectangle([lx - 3, ly - 2, lx + 3, ly + 2], fill=hexc('2a1e1c') + (255,))
        d.rectangle([lx - 2, ly - 1, lx + 2, ly + 1], fill=hexc('ff3a2a') + (255,))
        for r in range(4, 14, 3):
            for a in range(0, 360, 20):
                x = int(lx + r * math.cos(math.radians(a)))
                y = int(ly + r * math.sin(math.radians(a)) * 0.6)
                if 0 <= x < w and 0 <= y < h and (x + y) % 2:
                    c = im.getpixel((x, y))
                    im.putpixel((x, y), (min(255, c[0] + 26), c[1] + 4, c[2] + 4, 255))
    return im


def girders(w=426, h=256):
    """Nearer vertical girders with cross braces (transparent between)."""
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for x in (60, 270):
        for side in (0, 34):
            d.rectangle([x + side, 0, x + side + 5, h], fill=hexc('2a1c20') + (255,))
            d.line([x + side + 1, 0, x + side + 1, h], fill=hexc('4a3438') + (255,))
        for y in range(0, h, 40):
            d.line([x + 5, y, x + 34, y + 40], fill=hexc('2a1c20') + (255,), width=2)
            d.line([x + 34, y, x + 5, y + 40], fill=hexc('2a1c20') + (255,), width=2)
            d.rectangle([x, y, x + 39, y + 2], fill=hexc('3a282c') + (255,))
    return im


def tissue(w=432, h=288):
    src = Image.open(os.path.join(HERE, 'kaynak', 'doku_arka.png')).convert('RGBA')
    im = Image.new('RGBA', (w, h))
    for y in range(0, h, src.height):
        for x in range(0, w, src.width):
            im.paste(src, (x, y))
    px = im.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            px[x, y] = (min(255, int(r * 1.15 + 10)), int(g * 0.8), int(b * 0.75), 255)
    return im


def glow(w=426, h=120):
    """Lava light rising from the bottom of the screen (fixed on screen)."""
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    px = im.load()
    for y in range(h):
        u = y / (h - 1)
        a = int(150 * u ** 1.6)
        for x in range(w):
            if (x + y) % 2 and a < 140:
                continue
            px[x, y] = (255, int(90 + 60 * u), 30, a)
    return im


def build():
    os.makedirs(OUT, exist_ok=True)
    sky().save(os.path.join(OUT, 'kanyon_gok.png'))
    mesas().save(os.path.join(OUT, 'kanyon_mesa.png'))
    base().save(os.path.join(OUT, 'kanyon_us.png'))
    wall().save(os.path.join(OUT, 'saft_duvar.png'))
    girders().save(os.path.join(OUT, 'saft_kiris.png'))
    tissue().save(os.path.join(OUT, 'reaktor_doku.png'))
    glow().save(os.path.join(OUT, 'reaktor_isik.png'))
    print('arkaplan_magma: 7 layers')


if __name__ == '__main__':
    build()
