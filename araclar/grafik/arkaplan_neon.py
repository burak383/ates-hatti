"""Backgrounds of level 4 ("Neon Şehir"), one set per part of the level
(the game fades between them as the camera moves on, see game/arka_plan.gd):

  cati   the rooftops at night: dark violet sky with a striped pink moon, then
         the "Cyberpunk City 2" layers the player added (Luis Zuno /
         ansimuz): the far red skyline, the nearer towers and the water
         tanks on the next roofs
  kule   the face of the skyscraper being climbed: rows of windows, some lit,
         neon tubes, and nearer cables and sign frames (both repeat up and
         down)
  zirve  the top: a stormy sky cut by searchlight beams and the whole city
         far below

Writes ../../assets/neon/bg/*.png
"""
import math
import os
import random

from PIL import Image, ImageDraw

from piksel import hexc

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'kaynak', 'neon')
OUT = os.path.join(HERE, '..', '..', 'assets', 'neon', 'bg')
SKY = (42, 0, 63)


def _grad(px, w, y0, y1, a, b):
    for y in range(y0, y1):
        u = (y - y0) / max(1, y1 - y0 - 1)
        for x in range(w):
            uu = u + (0.06 if (x + y) % 2 else -0.06)
            q = round(max(0, min(1, uu)) * 6) / 6
            px[x, y] = tuple(int(a[i] + (b[i] - a[i]) * q) for i in range(3)) + (255,)


def sky(w=426, h=240):
    im = Image.new('RGBA', (w, h))
    px = im.load()
    _grad(px, w, 0, 96, hexc('0a0014'), SKY)
    for y in range(96, h):
        for x in range(w):
            px[x, y] = SKY + (255,)
    d = ImageDraw.Draw(im)
    rnd = random.Random(5)
    for _ in range(70):
        x, y = rnd.randint(0, w - 1), rnd.randint(0, 100)
        c = rnd.choice(['f0d0ff', 'a080d0', 'ff9ad8'])
        px[x, y] = hexc(c) + (255,)
        if rnd.random() < 0.12 and 0 < x < w - 1 and 0 < y:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                px[x + dx, y + dy] = hexc('7a50a0') + (255,)
    # a big striped moon, low over the city
    cx, cy, r = 112, 70, 30
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            dd = (x - cx) ** 2 + (y - cy) ** 2
            if dd > r * r:
                continue
            u = (y - (cy - r)) / (2 * r)
            col = tuple(int(a + (b - a) * u) for a, b in zip(hexc('ffd6f0'), hexc('ff2a8a')))
            band = y > cy and (y - cy) % 7 < 1 + (y - cy) // 9
            px[x, y] = (SKY if band else col) + (255,)
    # glow ring
    for a in range(0, 360, 3):
        for rr in (r + 2, r + 4):
            x = int(cx + rr * math.cos(math.radians(a)))
            y = int(cy + rr * math.sin(math.radians(a)))
            if 0 <= x < w and 0 <= y < h and (x + y) % 2 == 0:
                c = px[x, y]
                px[x, y] = (min(255, c[0] + 40), c[1] + 6, min(255, c[2] + 30), 255)
    return im


def layer(name, dim=1.0):
    im = Image.open(os.path.join(SRC, name)).convert('RGBA')
    if dim != 1.0:
        px = im.load()
        for y in range(im.height):
            for x in range(im.width):
                r, g, b, a = px[x, y]
                if a:
                    px[x, y] = (int(r * dim), int(g * dim), int(b * dim * 1.05), a)
    return im


def facade(w=432, h=256):
    """The skyscraper's face: steel frame, window rows, a few lit, neon tubes."""
    im = Image.new('RGBA', (w, h), hexc('1c0c2c') + (255,))
    d = ImageDraw.Draw(im)
    rnd = random.Random(9)
    # lit windows kept dim so the climb in front of them stays readable
    lit = [tuple(int(v * 0.55) for v in hexc(c)) for c in ('5af0ff', 'ff5ab8', 'ffd66e', '9a7cff')]
    for y in range(0, h, 32):
        d.rectangle([0, y, w, y + 3], fill=hexc('2c1640') + (255,))
        d.line([0, y, w, y], fill=hexc('3e2258') + (255,))
        for x in range(4, w, 18):
            on = rnd.random() < 0.2
            c = rnd.choice(lit) if on else hexc('120820')
            d.rectangle([x, y + 9, x + 11, y + 24], fill=c + (255,))
            if on:
                d.line([x, y + 9, x + 11, y + 9], fill=tuple(min(255, v + 60) for v in c) + (255,))
                d.line([x, y + 24, x + 11, y + 24], fill=tuple(v // 2 for v in c) + (255,))
                # blinds
                for by in range(y + 12, y + 24, 4):
                    d.line([x, by, x + 11, by], fill=tuple(int(v * 0.75) for v in c) + (255,))
            else:
                d.point((x + 2, y + 11), fill=hexc('2a1a3c') + (255,))
    # vertical steel ribs and neon tubes
    for x in range(0, w, 72):
        d.rectangle([x, 0, x + 3, h], fill=hexc('2c1640') + (255,))
        d.line([x + 1, 0, x + 1, h], fill=hexc('4a2a68') + (255,))
    for x, c in ((150, 'ff3aa8'), (366, '3ae8ff')):
        d.rectangle([x, 0, x + 1, h], fill=hexc(c) + (255,))
        for gx in (x - 1, x + 2):
            for y in range(0, h, 2):
                d.point((gx, y), fill=tuple(v // 2 for v in hexc(c)) + (255,))
    return im


def cables(w=426, h=256):
    """Nearer cables, a sign frame and AC units (transparent between)."""
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    dark = hexc('0e0418') + (255,)
    for x0, x1, y0, sag in ((0, 200, 30, 26), (180, 426, 110, 34), (0, 300, 190, 22)):
        pts = []
        for k in range(41):
            u = k / 40
            pts.append((x0 + (x1 - x0) * u, y0 + sag * 4 * u * (1 - u)))
        d.line(pts, fill=dark, width=2)
    # AC units hanging on the wall
    for x, y in ((60, 140), (300, 40), (240, 220)):
        d.rectangle([x, y, x + 22, y + 14], fill=hexc('2a1838') + (255,))
        d.rectangle([x + 2, y + 2, x + 20, y + 12], fill=hexc('1a0c26') + (255,))
        d.ellipse([x + 6, y + 3, x + 16, y + 11], fill=hexc('3a2450') + (255,))
        d.line([x + 11, y + 3, x + 11, y + 11], fill=hexc('1a0c26') + (255,))
        d.line([x + 6, y + 7, x + 16, y + 7], fill=hexc('1a0c26') + (255,))
    return im


def storm(w=426, h=240):
    """The top of the tower: low storm clouds, searchlight beams."""
    im = Image.new('RGBA', (w, h))
    px = im.load()
    _grad(px, w, 0, h, hexc('08000f'), hexc('2a0a3a'))
    rnd = random.Random(21)
    d = ImageDraw.Draw(im)
    # searchlight beams from below (dithered, so they look see-through)
    for bx, ang in ((70, -68), (250, -98), (380, -80)):
        a = math.radians(ang)
        for t in range(0, 300, 1):
            cx = bx + math.cos(a) * t
            cy = h + math.sin(a) * t
            half = 3 + t * 0.09
            for k in range(-int(half), int(half) + 1):
                x = int(cx + k * math.cos(a + math.pi / 2))
                y = int(cy + k * math.sin(a + math.pi / 2))
                if 0 <= x < w and 0 <= y < h and (x + y) % 2 == 0:
                    r, g, b, _ = px[x, y]
                    px[x, y] = (min(255, r + 48), min(255, g + 40), min(255, b + 62), 255)
    # clouds: rows of overlapping blobs, lit pink from below
    for row, (y0, col, lit) in enumerate(((26, '1e0a2c', '4a1a52'), (58, '28103a', '6a2060'))):
        x = -20
        while x < w + 20:
            r = rnd.randint(14, 26)
            d.ellipse([x - r, y0 - r // 2, x + r, y0 + r // 2], fill=hexc(col) + (255,))
            d.arc([x - r, y0 - r // 2, x + r, y0 + r // 2], 20, 160, fill=hexc(lit) + (255,))
            x += r + rnd.randint(4, 16)
    return im


def city_below():
    """The city far below the top of the tower: the far skyline, darker, its
    glowing base fading down into the dark streets."""
    src = layer('arka_uzak.png', 0.5).crop((0, 30, 96, 160))
    px = src.load()
    base = None
    for y in range(src.height):
        if all(px[x, y][:3] == px[0, y][:3] for x in range(src.width)) and px[0, y][0] > 100:
            base = y
            break
    if base is not None:
        top, bottom = (126, 6, 32), (16, 2, 22)
        for y in range(base, src.height):
            u = (y - base) / max(1, src.height - base - 1)
            for x in range(src.width):
                uu = u + (0.07 if (x + y) % 2 else -0.07)
                q = round(max(0, min(1, uu)) * 5) / 5
                px[x, y] = tuple(int(a + (b - a) * q) for a, b in zip(top, bottom)) + (255,)
    return src


def build():
    os.makedirs(OUT, exist_ok=True)
    sky().save(os.path.join(OUT, 'cati_gok.png'))
    layer('arka_uzak.png').save(os.path.join(OUT, 'cati_uzak.png'))
    layer('arka_orta.png').save(os.path.join(OUT, 'cati_orta.png'))
    layer('arka_on.png', 0.62).save(os.path.join(OUT, 'cati_on.png'))
    facade().save(os.path.join(OUT, 'kule_cephe.png'))
    cables().save(os.path.join(OUT, 'kule_kablo.png'))
    storm().save(os.path.join(OUT, 'zirve_gok.png'))
    city_below().save(os.path.join(OUT, 'zirve_sehir.png'))
    print('arkaplan_neon: 8 layers')


if __name__ == '__main__':
    build()
