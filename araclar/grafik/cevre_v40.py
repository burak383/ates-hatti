"""v4.0: the big props (trees, rocks, cacti, agaves, corals, ice) drawn for
this game, in place of the "FreeEnvironment" pack whose licence could not
be confirmed. Same sheet layout as before (assets/cevre/cevre.png, the
regions in addons/bolum_araci/bolum_yapici.gd SUSLAR), so the levels need
no change; plus assets/cevre/kaya_kucuk.png.

Every prop is drawn as flat shapes, then shaded by one pass: light from
the upper left (a lit rim where the pixel up-left is empty), shade at the
lower right, a dark outline in the prop's own darkest colour, and a little
dither texture.

    python3 cevre_v40.py
"""
import math
import os
import random

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets', 'cevre')


def hx(s):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def mul(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3])


def mix(a, b, k):
    return tuple(int(a[i] + (b[i] - a[i]) * k) for i in range(3))


def golgele(im, pal, rnd, doku=0.12):
    """pal: [light, mid, dark, outline]. Shades a flat-coloured layer: each
    opaque pixel keeps its own base colour family; edges get light / shade."""
    w, h = im.size
    px = im.load()
    a = [[px[x, y][3] > 0 for x in range(w)] for y in range(h)]

    def bos(x, y):
        return not (0 <= x < w and 0 <= y < h) or not a[y][x]
    out = im.copy()
    po = out.load()
    isik, orta, koyu, kontur = pal
    for y in range(h):
        for x in range(w):
            if not a[y][x]:
                continue
            c = px[x, y][:3]
            # outline: next to empty on any side (bottom / right a bit darker)
            if bos(x + 1, y) or bos(x, y + 1):
                po[x, y] = kontur + (255,)
                continue
            if bos(x - 1, y) or bos(x, y - 1):
                po[x, y] = mix(c, kontur, 0.55) + (255,)
                continue
            # light from the upper left
            if bos(x - 2, y - 1) or bos(x - 1, y - 2):
                c = mix(c, isik, 0.55)
            elif bos(x + 2, y + 1) or bos(x + 1, y + 2):
                c = mix(c, koyu, 0.5)
            if rnd.random() < doku:
                c = mul(c, rnd.choice((0.86, 1.1)))
            po[x, y] = c + (255,)
    return out


def tuval(w, h):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


# ------------------------------------------------------------------ trees --
def cam(w, h, yaprak, govde, kar=False, seed=1, ince=False):
    """A spruce: a trunk and drooping tiers of jagged branches."""
    rnd = random.Random(seed)
    govde = govde or [hx('9a6a48'), hx('6a4430'), hx('42281c'), hx('22140e')]
    cx = w // 2
    tw = max(3, w // 12)
    # the trunk on its own layer (its own browns), under the foliage
    gim, gd = tuval(w, h)
    gd.rectangle([cx - tw // 2, h - h // 4, cx + tw // 2, h - 1], fill=govde[1])
    gim = golgele(gim, govde, rnd, 0.1)
    im, d = tuval(w, h)
    katlar = 7 if not ince else 8
    tepe = 2
    dip = h - h // 6
    for i in range(katlar):
        k = i / (katlar - 1)
        y0 = tepe + int((dip - tepe) * k * 0.86)
        y1 = y0 + int((dip - tepe) / katlar * 1.9)
        yari = int((w / 2 - 2) * (0.22 + 0.78 * k) * (0.8 if ince else 1.0))
        pts = [(cx, y0)]
        # the jagged lower edge: drooping tips
        n = 5 + i
        for j in range(n + 1):
            t = j / n
            x = cx - yari + 2 * yari * t
            y = y1 - (3 if j % 2 else 0) - int(math.sin(t * math.pi) * 3)
            pts.append((x, y))
        pts.append((cx, y0))
        d.polygon(pts, fill=yaprak[1])
    im = golgele(im, [yaprak[0], yaprak[1], yaprak[2], yaprak[3]], rnd, 0.18)
    gim.alpha_composite(im)
    im = gim
    px = im.load()
    # needle highlights and dark gaps between tiers
    for _ in range(w * h // 18):
        x, y = rnd.randrange(w), rnd.randrange(h - h // 5)
        if px[x, y][3] and px[x, y][:3] != yaprak[3]:
            px[x, y] = (yaprak[0] if x < cx else yaprak[2]) + (255,)
    if kar:
        for y in range(h):
            for x in range(w):
                if px[x, y][3] and (y == 0 or not px[x, y - 1][3]) and y < dip:
                    for k in range(rnd.randint(1, 3)):
                        if y + k < h and px[x, y + k][3]:
                            px[x, y + k] = ((236, 244, 255) if k == 0 else (190, 206, 230)) + (255,)
    return im


def kuru_agac(w, h, seed=4):
    """A dead tree: forked branches from a trunk, thinning out."""
    rnd = random.Random(seed)
    im, d = tuval(w, h)
    renk = hx('6a5444')

    def dal(x, y, aci, boy, kalin):
        if boy < 3:
            return
        x2 = x + math.cos(aci) * boy
        y2 = y - math.sin(aci) * boy
        d.line([x, y, x2, y2], fill=renk, width=max(1, int(kalin)))
        for s in (-1, 1):
            if rnd.random() < 0.92:
                dal(x2, y2, aci + s * rnd.uniform(0.25, 0.65), boy * rnd.uniform(0.66, 0.8), kalin * 0.7)
        if rnd.random() < 0.35:
            dal(x2, y2, aci + rnd.uniform(-0.15, 0.15), boy * 0.6, kalin * 0.6)
    dal(w / 2, h - 1, math.pi / 2, h * 0.28, 4)
    return golgele(im, [hx('a08a70'), renk, hx('3e3028'), hx('241a16')], rnd, 0.1)


# ------------------------------------------------------------------ rocks --
def kaya(w, h, pal, seed=2, buz=False):
    """A boulder made of a few overlapping facets."""
    rnd = random.Random(seed)
    im, d = tuval(w, h)
    parcalar = 4 if not buz else 6
    for i in range(parcalar):
        cx = rnd.uniform(w * 0.25, w * 0.75)
        rw = rnd.uniform(w * 0.22, w * 0.42)
        rh = rnd.uniform(h * 0.35, h * 0.6)
        top = h - 1 - rh * 2 if not buz else rnd.uniform(0, h * 0.4)
        top = min(top, h - 1 - rh * 2)
        n = 7
        pts = []
        for j in range(n):
            a = math.pi * 2 * j / n + rnd.uniform(-0.2, 0.2)
            pts.append((cx + math.cos(a) * rw, min(h - 1, top + rh + math.sin(a) * rh)))
        d.polygon(pts, fill=pal[1] if i % 2 == 0 else mix(pal[1], pal[0], 0.25))
    im = golgele(im, pal, rnd, 0.14)
    px = im.load()
    # cracks / facet lines
    for _ in range(3 if not buz else 6):
        x, y = rnd.randrange(w // 5, w * 4 // 5), rnd.randrange(h // 3, h - 4)
        for k in range(rnd.randint(4, 9)):
            if 0 <= x < w and 0 <= y < h and px[x, y][3]:
                px[x, y] = pal[2] + (255,)
            x += rnd.choice((0, 1)); y += rnd.choice((0, 1, 1))
    return im


# -------------------------------------------------------------- deserts --
def kaktus(w, h, seed=5):
    """A saguaro: a ribbed trunk with two raised arms."""
    rnd = random.Random(seed)
    im, d = tuval(w, h)
    g = hx('5a7a3a')
    tw = max(9, w // 3)
    cx = w // 2
    d.rounded_rectangle([cx - tw // 2, 2, cx + tw // 2, h - 1], radius=tw // 2, fill=g)
    kol = max(6, tw * 2 // 3)
    # left arm
    ky = int(h * rnd.uniform(0.38, 0.5))
    d.rounded_rectangle([2, ky - int(h * 0.22), 2 + kol, ky + kol // 2], radius=kol // 2, fill=g)
    d.rectangle([2 + kol // 2, ky, cx, ky + kol - 2], fill=g)
    # right arm
    ky = int(h * rnd.uniform(0.28, 0.4))
    d.rounded_rectangle([w - 3 - kol, ky - int(h * 0.18), w - 3, ky + kol // 2], radius=kol // 2, fill=g)
    d.rectangle([cx, ky, w - 3 - kol // 2, ky + kol - 2], fill=g)
    im = golgele(im, [hx('9ac060'), g, hx('3a5428'), hx('1e2e16')], rnd, 0.06)
    px = im.load()
    # ribs and spines
    for x in range(w):
        for y in range(h):
            if px[x, y][3] and px[x, y][:3] not in (hx('1e2e16'),):
                if (x - cx) % 3 == 0:
                    px[x, y] = mul(px[x, y], 0.8) + (255,)
                elif rnd.random() < 0.015:
                    px[x, y] = (230, 226, 190, 255)
    return im


def agav(w, h, pal, seed=6, yaprak=13):
    """An agave rosette: long pointed leaves fanning out from the ground."""
    rnd = random.Random(seed)
    im, d = tuval(w, h)
    cx = w / 2
    for i in range(yaprak):
        a = math.pi * (0.08 + 0.84 * i / (yaprak - 1)) + rnd.uniform(-0.05, 0.05)
        boy = h * rnd.uniform(0.7, 1.0) * (0.75 + 0.25 * math.sin(a))
        bx, by = cx + math.cos(a) * 3, h - 1
        tx, ty = cx + math.cos(a) * boy * 0.9, h - 1 - math.sin(a) * boy
        nx, ny = -math.sin(a) * 3.5, -math.cos(a) * 3.5
        d.polygon([(bx + nx, by + ny * 0.3), (bx - nx, by - ny * 0.3), (tx, ty)],
                  fill=pal[1] if i % 2 else mix(pal[1], pal[2], 0.3))
    im = golgele(im, pal, rnd, 0.1)
    px = im.load()
    # a pale stripe along some leaves
    for x in range(w):
        for y in range(h):
            if px[x, y][3] and px[x, y][:3] == mix(pal[1], pal[0], 0.55) and rnd.random() < 0.5:
                px[x, y] = mix(pal[0], (240, 230, 160), 0.4) + (255,)
    return im


def incir(w, h, seed=7):
    """A prickly pear: flat oval pads stacked, a pink flower on top."""
    rnd = random.Random(seed)
    g = hx('5e8a40')
    pal = [hx('a0cc70'), g, hx('3e6028'), hx('1e3016')]
    im, d = tuval(w, h)
    pedler = [(w * 0.5, h * 0.74, 13, 15), (w * 0.26, h * 0.5, 10, 12), (w * 0.72, h * 0.46, 11, 13),
              (w * 0.5, h * 0.24, 9, 11)]
    for x, y, rx, ry in pedler:
        p, pd = tuval(w, h)
        pd.ellipse([x - rx, y - ry, x + rx, y + ry], fill=g)
        if y > h * 0.6:
            pd.rectangle([x - 4, y, x + 4, h - 1], fill=g)
        p = golgele(p, pal, rnd, 0.04)
        pp = p.load()
        for _ in range(14):
            ax, ay = int(x + rnd.uniform(-rx + 3, rx - 3)), int(y + rnd.uniform(-ry + 3, ry - 3))
            if 0 <= ax < w and 0 <= ay < h and pp[ax, ay][3]:
                pp[ax, ay] = (226, 222, 180, 255)
        im.alpha_composite(p)
    px = im.load()
    fx, fy = int(w * 0.5), int(h * 0.24 - 12)
    for dx, dy in ((0, 0), (-1, 0), (1, 0), (0, -1), (-2, 1), (2, 1), (0, 1), (-1, -1), (1, -1)):
        px[fx + dx, fy + dy] = ((255, 120, 150) if (dx, dy) != (0, 0) else (255, 230, 120)) + (255,)
    return im


# -------------------------------------------------------------- corals --
def mercan(w, h, renk, seed=8):
    """A branching coral."""
    rnd = random.Random(seed)
    im, d = tuval(w, h)

    def dal(x, y, aci, boy, kalin):
        x2 = x + math.cos(aci) * boy
        y2 = y - math.sin(aci) * boy
        d.line([x, y, x2, y2], fill=renk, width=max(2, int(kalin)))
        if boy < 5:
            d.ellipse([x2 - 1.5, y2 - 1.5, x2 + 1.5, y2 + 1.5], fill=renk)
            return
        for sapma in (-1, 1):
            dal(x2, y2, aci + sapma * rnd.uniform(0.3, 0.6), boy * rnd.uniform(0.68, 0.8), max(2, kalin * 0.8))
    for s in (-0.45, 0, 0.45):
        dal(w / 2 + s * 12, h - 1, math.pi / 2 + s, h * 0.26, 3)
    return golgele(im, [mix(renk, (255, 255, 255), 0.4), renk, mul(renk, 0.6), mul(renk, 0.35)], rnd, 0.08)


YESIL = [hx('5a9a5a'), hx('2e6a3a'), hx('1a4628'), hx('0c2216')]


def build():
    sheet = Image.new('RGBA', (512, 384), (0, 0, 0, 0))

    def koy(im, x, y, w, h):
        im = im.resize((w, h), Image.NEAREST) if im.size != (w, h) else im
        sheet.alpha_composite(im, (x, y))

    koy(cam(88, 119, YESIL, None, seed=11), 7, 137, 88, 119)
    koy(cam(47, 112, [hx('7a9a40'), hx('4a6a28'), hx('2e4418'), hx('16220c')], None, seed=12, ince=True),
        105, 272, 47, 112)
    koy(cam(47, 112, [hx('3a8a7a'), hx('1e5a52'), hx('103a36'), hx('061c1a')], None, seed=13, ince=True),
        202, 272, 47, 112)
    koy(cam(56, 111, YESIL, None, kar=True, seed=14), 5, 273, 56, 111)
    koy(kuru_agac(59, 108), 294, 276, 59, 108)
    koy(kaya(101, 69, [hx('b4b4bc'), hx('7a7a86'), hx('4a4a56'), hx('22222c')], seed=21), 400, 171, 101, 69)
    koy(kaya(118, 102, [hx('e8f4ff'), hx('a8c8ec'), hx('6a8cc0'), hx('2e4a78')], seed=22, buz=True),
        390, 271, 118, 102)
    koy(agav(93, 81, [hx('a0c070'), hx('5a8a40'), hx('2e5428'), hx('162a14')], seed=31), 130, 47, 93, 81)
    koy(agav(92, 69, [hx('b0c060'), hx('6a8a30'), hx('3e5420'), hx('1e2a10')], seed=32, yaprak=11),
        226, 59, 92, 69)
    koy(kaktus(39, 117, seed=41), 15, 11, 39, 117)
    koy(kaktus(35, 120, seed=42), 78, 8, 35, 120)
    koy(incir(57, 62), 325, 66, 57, 62)
    koy(mercan(57, 57, hx('d84848'), seed=51), 130, 199, 57, 57)
    koy(mercan(56, 45, hx('e09030'), seed=52), 197, 211, 56, 45)
    koy(mercan(50, 40, hx('9a60e0'), seed=53), 262, 216, 50, 40)
    sheet.save(os.path.join(OUT, 'cevre.png'))
    kaya(50, 34, [hx('b4b0a8'), hx('7e786e'), hx('4e4840'), hx('241f1a')], seed=23).save(
        os.path.join(OUT, 'kaya_kucuk.png'))
    with open(os.path.join(OUT, 'KAYNAK.txt'), 'w') as f:
        f.write('cevre.png ve kaya_kucuk.png: v4.0, bu oyun için kodla çizildi\n'
                '(araclar/grafik/cevre_v40.py). Ağaçlar, kayalar, kaktüsler, agavlar,\n'
                'mercanlar, buz kayası. Bölüm dosyalarında küçük harflerle yerleştirilir\n'
                '(BOLUM_REHBERI.txt, "Büyük süsler"). Aynı yerleşimde başka bir PNG\n'
                'koyarsan oyun onu kullanır.\n')
    print('cevre_v40: tamam')


if __name__ == '__main__':
    build()
