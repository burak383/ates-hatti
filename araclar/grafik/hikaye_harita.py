"""The world map between levels (v2.0): a made-up region seen as a tactical
map. North snow (Buzul Üssü), the border line across the middle (Sınır
Karakolu), the factory, the red canyon (Proje Magma), the city, the swamp
forest in the east, the southern desert with the refinery, the railway to
the launch pad, and a window to the orbit in the top right corner.

Writes ../../assets/hikaye/harita.png (426x240). The places' coordinates
are in game/sahne/harita_ekrani.gd (YER) - keep the two in step.
"""
import math
import os
import random

from PIL import Image, ImageDraw

from piksel import hexc

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets', 'hikaye')
W, H = 426, 240

# places (same as harita_ekrani.gd)
YER = {1: (196, 96), 2: (140, 122), 3: (82, 160), 4: (232, 150), 5: (170, 34), 6: (300, 204),
       7: (338, 126), 8: (366, 96), 9: (392, 24), 10: (196, 96)}


def gurultu(seed):
    rnd = random.Random(seed)
    dalga = [(rnd.uniform(0.01, 0.05), rnd.uniform(0.01, 0.05), rnd.uniform(0, 6.28), rnd.uniform(0.5, 1.0))
             for _ in range(7)]

    def f(x, y):
        v = 0.0
        for fx, fy, ph, a in dalga:
            v += a * math.sin(x * fx + y * fy + ph) * math.cos(x * fy * 0.7 - y * fx * 1.3 + ph * 0.5)
        return v / 3.0
    return f


def build():
    os.makedirs(OUT, exist_ok=True)
    im = Image.new('RGB', (W, H))
    p = im.load()
    kara = gurultu(4)
    ayrinti = gurultu(11)
    rnd = random.Random(2)
    for y in range(H):
        for x in range(W):
            # the land: a big blob in the middle, ragged coast
            dx = (x - 215) / 205.0
            dy = (y - 125) / 120.0
            r = math.sqrt(dx * dx * 0.9 + dy * dy)
            v = 1.0 - r + kara(x, y) * 0.35
            if v < 0.08:
                # sea: dark blue, lighter near the coast, pixel waves
                d = max(0.0, min(1.0, (0.08 - v) * 5))
                c = tuple(int(a + (b - a) * d) for a, b in zip(hexc('2b5b8a'), hexc('10233f')))
                if (x * 3 + y * 7) % 23 == 0 and d > 0.4:
                    c = hexc('3d6fa0')
                p[x, y] = c
                continue
            if v < 0.11:
                p[x, y] = hexc('d8cc9a')   # beach
                continue
            n = ayrinti(x, y)

            def bolge(cx, cy, r):
                return 1.0 - math.hypot((x - cx) / r, (y - cy) / (r * 0.8)) + n * 0.45
            # biomes: soft-edged areas around their places
            if y < 62 + n * 14:
                c = hexc('e6eef4') if (n > -0.1) else hexc('bccfde')
                if (x + y) % 11 == 0 and n < 0.2:
                    c = hexc('9fb6c8')
            elif bolge(335, 210, 78) > 0:
                c = hexc('d9b26a') if n > 0 else hexc('c49a52')
                if (x * 5 + y * 3) % 17 == 0:
                    c = hexc('e8c886')
            elif bolge(352, 128, 64) > 0:
                c = hexc('2f5a32') if n > -0.05 else hexc('3c6e3a')
                if n < -0.25:
                    c = hexc('4a6a52')     # swamp water
            elif bolge(78, 168, 66) > 0:
                c = hexc('a5523a') if n > 0 else hexc('86402e')
                if (x + 2 * y) % 13 == 0 and n > 0.15:
                    c = hexc('c46a48')
            else:
                c = hexc('6b8a4a') if n > 0 else hexc('5e7c40')
                if n > 0.35:
                    c = hexc('8a8f6a')     # hills
            p[x, y] = c
    d = ImageDraw.Draw(im)
    # mountains along the snow line and the canyon
    for cx, cy, s in ((110, 64, 9), (128, 58, 11), (146, 66, 8), (214, 60, 10), (234, 66, 8), (256, 58, 12),
                      (60, 134, 9), (74, 128, 11), (98, 140, 8)):
        d.polygon([(cx - s, cy + s // 2), (cx, cy - s // 2), (cx + s, cy + s // 2)], fill=hexc('8a8476'))
        d.polygon([(cx, cy - s // 2), (cx + s, cy + s // 2), (cx + 2, cy + s // 2)], fill=hexc('5e5a50'))
        d.polygon([(cx - 3, cy - s // 2 + 3), (cx, cy - s // 2), (cx + 3, cy - s // 2 + 3)], fill=hexc('f0f4f8'))
    # forest dots in the east
    for _ in range(170):
        x, y = rnd.randint(300, 400), rnd.randint(100, 168)
        if im.getpixel((x, y))[1] > 70 and im.getpixel((x, y))[2] < 80:
            d.ellipse([x - 2, y - 2, x + 2, y + 1], fill=hexc('1f4224'))
            d.point((x - 1, y - 2), fill=hexc('4f8a48'))
    # dunes in the south
    for _ in range(40):
        x, y = rnd.randint(280, 400), rnd.randint(180, 225)
        if im.getpixel((x, y))[0] > 180:
            d.arc([x - 7, y - 2, x + 7, y + 4], 180, 360, fill=hexc('a8823e'))
    # river from the snow to the sea
    pts = [(176, 62), (172, 80), (182, 100), (176, 118), (186, 140), (198, 168), (192, 196), (206, 222)]
    d.line(pts, fill=hexc('4a7fb0'), width=2)
    # the railway: swamp -> launch pad
    rail = [(338, 126), (350, 114), (358, 104), (366, 96), (378, 84), (392, 70)]
    d.line(rail, fill=hexc('3a2a22'), width=3)
    for i in range(len(rail) - 1):
        (x0, y0), (x1, y1) = rail[i], rail[i + 1]
        for k in range(0, 10, 3):
            t = k / 10
            x = x0 + (x1 - x0) * t
            y = y0 + (y1 - y0) * t
            d.line([(x - 2, y - 2), (x + 2, y + 2)], fill=hexc('8a7a6a'))
    # launch pad
    d.rectangle([388, 64, 398, 72], fill=hexc('6a6a72'))
    d.line([(393, 52), (393, 64)], fill=hexc('e8e8f0'), width=2)
    # the city: grey blocks with lights
    for _ in range(40):
        x, y = rnd.randint(216, 250), rnd.randint(140, 162)
        d.rectangle([x, y, x + 3, y + 2], fill=hexc('5a5a68'))
        if rnd.random() < 0.5:
            d.point((x + 1, y + 1), fill=hexc('ffd66e'))
    # the factory: chimneys
    d.rectangle([132, 118, 150, 128], fill=hexc('4a4a54'))
    for x in (134, 140, 146):
        d.rectangle([x, 110, x + 2, 118], fill=hexc('3a3a44'))
    # the border line, red dashes across the land
    for x in range(30, 400, 6):
        y = 92 + int(math.sin(x * 0.03) * 6)
        if im.getpixel((x, y))[2] < 150 or im.getpixel((x, y))[0] > 150:
            d.line([(x, y), (x + 3, y)], fill=hexc('d83a3a'), width=1)
    # grid
    g = im.load()
    for y in range(H):
        for x in range(W):
            if x % 40 == 0 or y % 40 == 0:
                c = g[x, y]
                g[x, y] = tuple(min(255, v + 22) for v in c)
    # the orbit window: stars and the planet's edge, clipped to the frame
    pen = Image.new('RGB', (64, 43), hexc('05060f'))
    pd = ImageDraw.Draw(pen)
    for _ in range(30):
        pd.point((rnd.randint(0, 63), rnd.randint(0, 42)), fill=hexc('c8d0ff'))
    pd.ellipse([-20, 30, 84, 110], fill=hexc('2b5b8a'))
    pd.arc([-20, 30, 84, 110], 200, 340, fill=hexc('9fd0ff'))
    pd.ellipse([0, 34, 30, 50], fill=hexc('3c6e3a'))
    im.paste(pen, (359, 3))
    d.rectangle([358, 2, 423, 46], outline=hexc('9ab0d0'))
    out = im
    # vignette + scanlines
    o = out.load()
    for y in range(H):
        for x in range(W):
            c = o[x, y]
            v = 1.0 - 0.35 * (((x - W / 2) / (W / 2)) ** 2 + ((y - H / 2) / (H / 2)) ** 2) / 2
            k = 0.88 if y % 2 else 1.0
            o[x, y] = tuple(int(ch * v * k) for ch in c)
    out.save(os.path.join(OUT, 'harita.png'))
    print('hikaye_harita: harita.png')


if __name__ == '__main__':
    build()
