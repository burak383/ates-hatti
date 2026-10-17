"""Parallax background for the factory theme: a dark hall lit by furnaces
(fixed), far machinery silhouettes with lit windows (slow) and near gantry
work with hanging chains and pipes (faster). Layers repeat horizontally.

Writes ../../assets/fabrika/bg/{gok,daglar,tepeler}.png
"""
import math
import os
import random

from PIL import Image
from piksel import hexc


def hall(w=256, h=240):
    im = Image.new('RGBA', (w, h))
    px = im.load()
    top, mid, glow = hexc('0e080c'), hexc('24120f'), hexc('5a2410')
    for y in range(h):
        t = y / h
        if t < 0.6:
            a, b, u = top, mid, t / 0.6
        else:
            a, b, u = mid, glow, (t - 0.6) / 0.4
        # dithered 4-step bands
        for x in range(w):
            uu = u + (0.06 if (x + y) % 2 else -0.06)
            q = round(max(0, min(1, uu)) * 4) / 4
            px[x, y] = tuple(int(a[i] + (b[i] - a[i]) * q) for i in range(3)) + (255,)
    # roof trusses
    for x in range(0, w, 64):
        for y in range(0, 40):
            for dx in range(-1, 2):
                px[(x + dx + y) % w, y] = hexc('1a1016') + (255,)
                px[(x + dx - y + 32) % w, y] = hexc('1a1016') + (255,)
    for x in range(w):
        px[x, 40] = hexc('2a1a1e') + (255,)
        px[x, 41] = hexc('140c10') + (255,)
    # hanging lamps with light cones
    for lx in (40, 136, 216):
        for y in range(42, 70):
            px[lx, y] = hexc('2a1a1e') + (255,)
        for y in range(70, 74):
            for x in range(lx - 3, lx + 4):
                px[x, y] = hexc('6a5a40') + (255,)
        for y in range(74, 140):
            spread = (y - 74) // 3 + 2
            for x in range(lx - spread, lx + spread + 1):
                if 0 <= x < w and (x + y) % 3 == 0:
                    r, g, b, a = px[x, y]
                    px[x, y] = (min(255, r + 18), min(255, g + 12), min(255, b + 4), 255)
        px[lx, 74] = hexc('fff0a0') + (255,)
    return im


def machinery(w=512, h=130):
    rnd = random.Random(7)
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    px = im.load()
    base, edge, win = hexc('2c1a1e'), hexc('3e262a'), hexc('ffb040')

    def rect(x0, y0, x1, y1, c):
        for y in range(max(0, y0), min(h, y1)):
            for x in range(x0, x1):
                px[x % w, y] = c + (255,)

    x = 0
    while x < w:
        kind = rnd.choice(['tank', 'stack', 'block', 'gantry'])
        if kind == 'tank':
            r = rnd.randint(18, 28)
            cx, cy = x + r, h - 40
            for y in range(cy - r, h):
                for xx in range(cx - r, cx + r):
                    if y > cy or (xx - cx) ** 2 + (y - cy) ** 2 < r * r:
                        px[xx % w, y] = base + (255,)
            rect(cx - r, cy - 2, cx + r, cy, edge)
            x += 2 * r + rnd.randint(4, 12)
        elif kind == 'stack':
            sw = rnd.randint(8, 12)
            top = rnd.randint(4, 30)
            rect(x, top, x + sw, h, base)
            rect(x - 1, top, x + sw + 1, top + 3, edge)
            for y in range(top - 6, top):      # glow at the top
                if y >= 0:
                    px[(x + sw // 2) % w, y] = hexc('ff8a30') + (255,)
            x += sw + rnd.randint(6, 16)
        elif kind == 'block':
            bw = rnd.randint(30, 60)
            top = rnd.randint(40, 70)
            rect(x, top, x + bw, h, base)
            rect(x, top, x + bw, top + 2, edge)
            for wy in range(top + 6, h - 10, 10):
                for wx in range(x + 4, x + bw - 6, 9):
                    if rnd.random() < 0.55:
                        rect(wx, wy, wx + 4, wy + 3, win if rnd.random() < 0.7 else hexc('ff6a20'))
            x += bw + rnd.randint(2, 8)
        else:
            gw = rnd.randint(40, 70)
            top = rnd.randint(20, 40)
            rect(x, top, x + 3, h, base)
            rect(x + gw - 3, top, x + gw, h, base)
            rect(x, top, x + gw, top + 4, base)
            for i in range(0, gw, 8):
                for d in range(8):
                    if top + 4 + d < h:
                        px[(x + i + d) % w, top + 4 + d] = base + (255,)
            x += gw + rnd.randint(4, 10)
    return im


def gantry(w=512, h=110):
    rnd = random.Random(11)
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    px = im.load()
    dark, hi = hexc('170d10'), hexc('34202a')
    # catwalk band with a truss
    for x in range(w):
        for y in range(30, 36):
            px[x, y] = dark + (255,)
        px[x, 30] = hi + (255,)
        for y in range(36, 52):
            if (x % 16) == (y - 36) or (x % 16) == 15 - (y - 36):
                px[x, y] = dark + (255,)
        px[x, 52] = dark + (255,)
    # pillars down to the floor
    for x in range(0, w, 96):
        for y in range(52, h):
            for dx in range(6):
                px[(x + dx) % w, y] = dark + (255,)
            px[x % w, y] = hi + (255,)
    # chains with hooks
    for cx in range(30, w, 70):
        L = rnd.randint(10, 28)
        for y in range(0, 30):
            if y % 3 != 2:
                px[cx, y] = dark + (255,)
        for y in range(52, 52 + L):
            if y % 3 != 2:
                px[cx, y] = dark + (255,)
        y = 52 + L
        for d in range(4):
            px[cx + (d if d < 3 else 2), y + d] = dark + (255,)
    # big pipe along the bottom
    for x in range(w):
        for y in range(h - 14, h - 6):
            px[x, y] = (hi if y == h - 14 else dark) + (255,)
        if x % 48 == 0:
            for y in range(h - 16, h - 4):
                for dx in range(3):
                    px[(x + dx) % w, y] = hi + (255,)
    return im


def build(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    hall().save(os.path.join(out_dir, 'gok.png'))
    machinery().save(os.path.join(out_dir, 'daglar.png'))
    gantry().save(os.path.join(out_dir, 'tepeler.png'))


if __name__ == '__main__':
    here = os.path.dirname(os.path.abspath(__file__))
    out = os.path.join(here, '../../assets/fabrika/bg')
    build(out)
    s = Image.open(os.path.join(out, 'gok.png'))
    m = Image.open(os.path.join(out, 'daglar.png'))
    g = Image.open(os.path.join(out, 'tepeler.png'))
    comp = s.copy()
    comp.alpha_composite(m.crop((0, 0, 256, m.size[1])), (0, 100))
    comp.alpha_composite(g.crop((0, 0, 256, g.size[1])), (0, 140))
    comp.resize((768, 720), Image.NEAREST).save(
        '/tmp/claude-0/-home-claude/8bde4b43-c482-52a6-8885-4cf5aa82d887/scratchpad/bg_fab.png')
