"""Parallax background for level 1: a banded sunset sky with a striped sun,
distant purple mountains and nearer forested hills. Layers repeat
horizontally (width 512)."""
import math
import random
from PIL import Image
from piksel import hexc

SKY_BANDS = ['140e2c', '1c1238', '28164a', '3a1c5a', '552468', '742c70', '983670',
             'bc446c', 'dc5866', 'f07060', 'fa8c5c', 'ffaa5c', 'ffc868']


def sky(w=426, h=240):
    im = Image.new('RGBA', (w, h))
    px = im.load()
    rnd = random.Random(3)
    n = len(SKY_BANDS)
    horizon = 176
    for y in range(h):
        t = min(y / horizon, 0.999)
        # bands get thinner toward the horizon, dithered edges
        idx = t ** 0.8 * n
        i = int(idx)
        frac = idx - i
        for x in range(w):
            j = i + (1 if frac > 0.75 and (x + y) % 2 == 0 else 0)
            j = min(j, n - 1)
            px[x, y] = hexc(SKY_BANDS[j]) + (255,)
    # sun
    cx, cy, r = 290, 124, 30
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            d = math.hypot(x - cx, y - cy)
            if d <= r and 0 <= y < h:
                # stripes cut through the lower half
                if y > cy - 4 and (y - cy) % 7 < (y - cy) // 7 + 1:
                    continue
                c = 'fff0a0' if d < r - 8 else 'ffd878' if d < r - 3 else 'ffb860'
                if y > cy:
                    c = 'ffc070' if d < r - 6 else 'ff9a58'
                px[x, y] = hexc(c) + (255,)
    # stars
    for _ in range(66):
        x, y = rnd.randrange(w), rnd.randrange(70)
        px[x, y] = hexc('fff4d0' if rnd.random() < 0.3 else 'a890d0') + (255,)
    # cloud streaks
    for (cx, cy, L) in ((40, 96, 70), (120, 118, 50), (210, 84, 60), (20, 136, 40), (90, 60, 34),
                        (330, 100, 64), (380, 70, 40), (250, 128, 44)):
        for k in range(3):
            y = cy + k * 2
            for x in range(cx + k * 3, cx + L - k * 5):
                c = 'ff8a8a' if k == 0 else 'd8607a' if k == 1 else 'a84870'
                px[x % w, y] = hexc(c) + (255,)
    return im


def ridge(w, h, seed, base, amp, rough, peaks):
    rnd = random.Random(seed)
    pts = []
    for i in range(peaks):
        pts.append((i * w / peaks, base - rnd.uniform(0.3, 1.0) * amp))
    pts.append((w, pts[0][1]))
    ys = []
    for x in range(w):
        seg = int(x / (w / peaks))
        x0, y0 = pts[seg]
        x1, y1 = pts[seg + 1]
        t = (x - x0) / (x1 - x0)
        # peaked shape: linear with a little noise
        y = y0 + (y1 - y0) * t
        mid = (x0 + x1) / 2
        y -= (1 - abs(x - mid) / (x1 - x0) * 2) * amp * 0.35
        ys.append(y)
    # roughness
    for x in range(w):
        ys[x] += math.sin(x * 0.7 + seed) * rough + math.sin(x * 0.23 + seed * 2) * rough * 1.6
    return ys


def mountains(w=512, h=110):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    px = im.load()
    ys = ridge(w, h, 5, 70, 60, 1.2, 6)
    ys2 = ridge(w, h, 9, 96, 34, 0.8, 9)
    for x in range(w):
        top = int(ys[x])
        for y in range(max(0, top), h):
            lit = ys[(x + 1) % w] > ys[x - 1]   # slope facing the sun (right)
            c = '4a2c6c' if y < top + 3 and lit else '3a2458'
            if y > top + 3:
                c = '3a2458' if (x + y) % 5 else '402862'
            px[x, y] = hexc(c) + (255,)
        if top - 1 >= 0 and top < h:
            px[x, max(0, top)] = hexc('6a3c80' if ys[(x + 1) % w] > ys[x - 1] else '4a2c6c') + (255,)
        top2 = int(ys2[x])
        for y in range(max(0, top2), h):
            px[x, y] = hexc('2c1c48' if y > top2 else '3e2860') + (255,)
    return im


def hills(w=512, h=120):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    px = im.load()
    rnd = random.Random(12)
    ys = ridge(w, h, 21, 64, 30, 0.6, 5)
    for x in range(w):
        top = int(ys[x])
        for y in range(max(0, top), h):
            c = '1f3c3e' if y > top + 2 else '2a5048'
            px[x, y] = hexc(c) + (255,)
    # pine trees along the ridge
    x = 0
    while x < w:
        th = rnd.randint(12, 26)
        base = int(ys[x]) + 4
        for yy in range(th):
            half = int((yy + 2) * 0.32) + (1 if yy % 4 == 3 else 0)
            y = base - th + yy
            for dx in range(-half, half + 1):
                xx = (x + dx) % w
                if 0 <= y < h:
                    c = '2e5a4c' if dx < 0 else '1f3c3e'
                    if dx == -half:
                        c = '3a6e58'
                    px[xx, y] = hexc(c) + (255,)
        x += rnd.randint(5, 13)
    # mist band at the bottom
    for y in range(h - 30, h):
        for x in range(w):
            if (x * 3 + y * 5) % 11 == 0 and y > h - 26:
                px[x, y] = hexc('2a5048') + (255,)
    return im


def build(out_dir):
    import os
    sky().save(os.path.join(out_dir, 'gok.png'))
    mountains().save(os.path.join(out_dir, 'daglar.png'))
    hills().save(os.path.join(out_dir, 'tepeler.png'))


if __name__ == '__main__':
    import os
    here = os.path.dirname(os.path.abspath(__file__))
    out = os.path.join(here, '../../assets/bg')
    build(out)
    s = Image.open(os.path.join(out, 'gok.png'))
    m = Image.open(os.path.join(out, 'daglar.png'))
    hl = Image.open(os.path.join(out, 'tepeler.png'))
    comp = s.copy()
    comp.alpha_composite(m.crop((0, 0, s.size[0], m.size[1])), (0, 118))
    comp.alpha_composite(hl.crop((0, 0, s.size[0], hl.size[1])), (0, 150))
    comp.resize((s.size[0] * 2, 480), Image.NEAREST).save(
        '/tmp/bg_onizleme.png')
