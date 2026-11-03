"""Portraits for the story screens (v2.0): 72x72 pixel-art busts, drawn from
shapes with a fixed palette, top-left light and a dark outline.

  aksoy        Albay Nermin Aksoy, the commander (beret, headset)
  kizil, mavi  the two soldiers of Ateş Hattı (helmet, visor)
  general      General Kaan Demirtaş (officer's cap, medals, scar)
  siborg       the same face, half machine (the last twist)
  zihin        DEMİR ZİHİN, the machine mind: a single red eye

Writes ../../assets/hikaye/portre_<name>.png
"""
import math
import os
import random

from PIL import Image

from piksel import hexc

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets', 'hikaye')
W = H = 72
OUTLINE = (14, 10, 22, 255)


class Tuval:
    def __init__(self, w=W, h=H):
        self.w, self.h = w, h
        self.px = [[None] * w for _ in range(h)]

    def nokta(self, x, y, c):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = c

    def al(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y][x]
        return None

    def elips(self, cx, cy, rx, ry, renk_f):
        """renk_f(nx, ny) -> colour or None, nx/ny in -1..1"""
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for x in range(int(cx - rx - 1), int(cx + rx + 2)):
                nx = (x + 0.5 - cx) / rx
                ny = (y + 0.5 - cy) / ry
                if nx * nx + ny * ny <= 1.0:
                    c = renk_f(nx, ny)
                    if c:
                        self.nokta(x, y, c)

    def cokgen(self, pts, renk_f):
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        for y in range(int(min(ys)), int(max(ys)) + 1):
            for x in range(int(min(xs)), int(max(xs)) + 1):
                if _icinde(x + 0.5, y + 0.5, pts):
                    c = renk_f(x, y)
                    if c:
                        self.nokta(x, y, c)

    def dik(self, x0, y0, x1, y1, c):
        for y in range(int(y0), int(y1)):
            for x in range(int(x0), int(x1)):
                self.nokta(x, y, c)

    def cizgi(self, x0, y0, x1, y1, c, kalin=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n + 1):
            t = i / max(1, n)
            x = x0 + (x1 - x0) * t
            y = y0 + (y1 - y0) * t
            for k in range(kalin):
                self.nokta(round(x), round(y) + k, c)

    def resim(self, arka=None, cerceve=True):
        im = Image.new('RGBA', (self.w, self.h), (0, 0, 0, 0))
        p = im.load()
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y][x]:
                    c = self.px[y][x]
                    p[x, y] = c if len(c) == 4 else c + (255,)
        if cerceve:
            o = im.copy()
            q = o.load()
            for y in range(self.h):
                for x in range(self.w):
                    if p[x, y][3] == 0:
                        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                            xx, yy = x + dx, y + dy
                            if 0 <= xx < self.w and 0 <= yy < self.h and p[xx, yy][3] > 0:
                                q[x, y] = OUTLINE
                                break
            im = o
        if arka:
            bg = arka.copy()
            bg.alpha_composite(im)
            im = bg
        return im


def _icinde(x, y, pts):
    ins = False
    j = len(pts) - 1
    for i in range(len(pts)):
        xi, yi = pts[i]
        xj, yj = pts[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi + 1e-9) + xi:
            ins = not ins
        j = i
    return ins


def golge3(isik, orta, koyu, cok_koyu=None):
    """Shade from a normal: light from the top left."""
    def f(nx, ny):
        d = nx * 0.75 + ny * 0.45
        if d < -0.55:
            return isik
        if d < 0.25:
            return orta
        if d < 0.7 or cok_koyu is None:
            return koyu
        return cok_koyu
    return f


def arka_plan(a, b, desen=0, tohum=1):
    im = Image.new('RGBA', (W, H))
    p = im.load()
    rnd = random.Random(tohum)
    for y in range(H):
        for x in range(W):
            u = y / (H - 1) + (0.08 if (x + y) % 2 else -0.08)
            q = round(max(0, min(1, u)) * 4) / 4
            c = tuple(int(a[i] + (b[i] - a[i]) * q) for i in range(3))
            p[x, y] = c + (255,)
    if desen == 1:
        # halftone dots (comic)
        for y in range(2, H, 4):
            for x in range(2 + (y // 4) % 2 * 2, W, 4):
                c = p[x, y]
                p[x, y] = tuple(min(255, v + 18) for v in c[:3]) + (255,)
    elif desen == 2:
        # screen lines and circuit traces
        for y in range(0, H, 3):
            for x in range(W):
                c = p[x, y]
                p[x, y] = tuple(max(0, v - 14) for v in c[:3]) + (255,)
        for _ in range(9):
            x, y = rnd.randint(0, W - 1), rnd.randint(0, H - 1)
            for k in range(rnd.randint(6, 22)):
                if 0 <= x < W and 0 <= y < H:
                    p[x, y] = (150, 30, 40, 255)
                if rnd.random() < 0.15:
                    y += rnd.choice((-1, 1))
                else:
                    x += 1
    return im


# ------------------------------------------------------------------ faces --

TEN = [hexc('f2c6a0'), hexc('d99c74'), hexc('a96b4b'), hexc('6e3f2e')]


def yuz(t, cx=36, cy=36, rx=14.5, ry=18, ten=TEN, cene=1.0):
    """Head: ellipse with a narrower jaw; ears."""
    sh = golge3(ten[0], ten[1], ten[2], ten[3])
    t.elips(cx - rx + 0.5, cy + 1, 2.6, 4.2, lambda nx, ny: ten[2] if nx > 0 else ten[1])
    t.elips(cx + rx - 0.5, cy + 1, 2.6, 4.2, lambda nx, ny: ten[2])

    def f(nx, ny):
        # jaw: below the middle the face narrows
        if ny > 0.35 and abs(nx) > 1.0 - (ny - 0.35) * 0.9 * cene:
            return None
        return sh(nx, ny)
    t.elips(cx, cy, rx, ry, f)


def gozler(t, cx=36, y=35, ara=6, iris=(60, 40, 30), kas=(40, 26, 20), kas_egim=0, sert=False):
    for s in (-1, 1):
        x = cx + s * ara
        t.dik(x - 2, y, x + 2, y + 2, (245, 240, 235))
        t.dik(x - (1 if s < 0 else 0), y, x + (1 if s < 0 else 2), y + 2, iris)
        t.nokta(x + (0 if s < 0 else 1) - (1 if s < 0 else 0), y, (250, 250, 250))
        t.cizgi(x - 3, y - 1, x + 2, y - 1, (30, 18, 16))
        # eyebrow
        e = kas_egim * s
        t.cizgi(x - 3, y - 4 + (e if s < 0 else 0), x + 2, y - 4 - (e if s > 0 else -e if s < 0 else 0), kas, 2)
        if sert:
            t.nokta(x + (2 if s < 0 else -3), y - 2, kas)


def burun_agiz(t, cx=36, y=35, ten=TEN, agiz=(150, 70, 60), genis=4, bicak=False):
    t.cizgi(cx + 1, y + 3, cx + 1, y + 7, ten[2])
    t.nokta(cx - 1, y + 8, ten[3])
    t.nokta(cx + 2, y + 8, ten[3])
    t.cizgi(cx - genis + 1, y + 12, cx + genis, y + 12, agiz)
    t.cizgi(cx - genis + 2, y + 13, cx + genis - 1, y + 13, ten[2])


def govde(t, renk, koyu, yaka=None, ust=56, cx=36, gen=31):
    pts = [(cx - gen, H), (cx - gen + 4, ust + 4), (cx - 9, ust - 2), (cx + 9, ust - 2), (cx + gen - 4, ust + 4), (cx + gen, H)]
    t.cokgen(pts, lambda x, y: renk if x < cx + 6 else koyu)
    if yaka:
        t.cokgen([(cx - 9, ust - 2), (cx, ust + 8), (cx + 9, ust - 2), (cx + 6, ust - 3), (cx, ust + 4), (cx - 6, ust - 3)],
                 lambda x, y: yaka)


def boyun(t, ten=TEN, cx=36, y0=48, y1=58):
    t.dik(cx - 6, y0, cx + 6, y1, ten[2])
    t.dik(cx - 6, y0, cx - 2, y1, ten[1])


# ------------------------------------------------------------- characters --

def aksoy():
    t = Tuval()
    yesil, yesil_k, yesil_kk = hexc('5d6b3a'), hexc('46512b'), hexc('333b1f')
    sac, sac_k = hexc('2a1d1a'), hexc('140d0c')
    # hair behind (bob)
    t.elips(36, 34, 17.5, 20, lambda nx, ny: (sac if nx < 0.2 else sac_k) if ny > -0.2 else None)
    boyun(t)
    govde(t, yesil, yesil_k, hexc('2e3520'))
    # rank pins on the collar
    for x in (27, 45):
        t.dik(x, 59, x + 3, 61, hexc('e3c15a'))
    yuz(t, ry=17.5, cene=1.1)
    # fringe
    t.cokgen([(21, 30), (24, 22), (36, 19), (49, 23), (51, 30), (46, 26), (40, 28), (30, 25), (24, 30)],
             lambda x, y: sac if x < 38 else sac_k)
    # beret
    t.elips(33, 19, 18, 7, golge3(hexc('3f7a4a'), hexc('2f5f39'), hexc('204429')))
    t.dik(19, 21, 50, 23, hexc('1a2f1c'))
    t.elips(42, 18, 3, 3, lambda nx, ny: hexc('e8c45e') if nx < 0.3 else hexc('a8862f'))
    gozler(t, kas=(30, 20, 18), kas_egim=1, sert=True)
    burun_agiz(t, agiz=(160, 70, 70), genis=3)
    # headset: band over the beret edge, ear cup, mic
    t.elips(21, 37, 3.5, 5, lambda nx, ny: hexc('3a3a44') if nx < 0 else hexc('22222a'))
    t.cizgi(21, 41, 27, 48, hexc('2a2a32'))
    t.dik(27, 47, 30, 49, hexc('555560'))
    return t.resim(arka_plan(hexc('2b3a2c'), hexc('101a12'), 1, 3))


def asker(renk, renk_k):
    t = Tuval()
    beyaz, gri, koyu = hexc('e8e8ee'), hexc('a9aab8'), hexc('6b6d80')
    boyun(t, [hexc('b9bac6')] * 2 + [hexc('8d8fa0')] * 2)
    govde(t, beyaz, gri)
    # shoulder pads in the team colour
    for s in (-1, 1):
        t.elips(36 + s * 22, 61, 10, 6, golge3(tuple(min(255, v + 40) for v in renk), renk, renk_k))
    t.dik(30, 58, 42, 72, hexc('3a3c4a'))
    t.dik(31, 60, 41, 62, renk)
    # helmet
    t.elips(36, 33, 18, 20, golge3(beyaz, gri, koyu, hexc('4a4c5c')))
    # stripe
    t.dik(34, 13, 38, 27, renk)
    t.dik(37, 13, 38, 27, renk_k)
    # visor
    vz = hexc('241a34')

    def vf(x, y):
        if y < 31 and (x - 20) > (31 - y) * 0.3:
            return hexc('5a7fd6') if (x + y) % 11 < 2 and y < 34 else vz
        return vz
    t.cokgen([(20, 31), (52, 31), (50, 40), (44, 43), (28, 43), (22, 40)], vf)
    t.cizgi(24, 32, 32, 32, hexc('9ec6ff'))
    t.cizgi(24, 33, 27, 33, hexc('9ec6ff'))
    # visor glow line (the team colour)
    t.cizgi(25, 38, 47, 38, renk)
    # chin guard
    t.cokgen([(26, 44), (46, 44), (43, 51), (29, 51)], lambda x, y: gri if x < 38 else koyu)
    t.dik(31, 46, 41, 48, hexc('2b2d38'))
    return t.resim(arka_plan(tuple(v // 3 for v in renk), hexc('0d0a14'), 1, 5))


def general(siborg=False):
    t = Tuval()
    yesil, yesil_k = hexc('3e4a2c'), hexc('2a331d')
    gri_sac = hexc('9a9aa0')
    ten = [hexc('e6b894'), hexc('c88f6a'), hexc('97614a'), hexc('5e3a2c')]
    boyun(t, ten)
    govde(t, yesil, yesil_k, hexc('1f2614'), gen=33)
    # epaulettes, medals
    for s in (-1, 1):
        t.dik(36 + s * 22 - 6, 57, 36 + s * 22 + 6, 60, hexc('d9b44a'))
        t.dik(36 + s * 22 - 6, 59, 36 + s * 22 + 6, 60, hexc('9c7a24'))
    for i, c in enumerate(('c83a3a', '3a62c8', 'd9b44a', '3aa060')):
        x = 14 + i * 4
        t.dik(x, 63, x + 3, 65, hexc(c))
        t.dik(x + 1, 65, x + 2, 68, hexc('d9b44a'))
    yuz(t, ten=ten, rx=15, ry=18, cene=0.8)
    # grey temples
    t.dik(21, 30, 24, 40, gri_sac)
    t.dik(48, 30, 51, 40, hexc('76767c'))
    gozler(t, iris=(70, 80, 90), kas=(150, 150, 155), kas_egim=2, sert=True)
    burun_agiz(t, ten=ten, agiz=(120, 60, 55), genis=4)
    # moustache
    t.cokgen([(29, 46), (36, 44), (43, 46), (41, 48), (36, 47), (31, 48)], lambda x, y: hexc('b8b8be') if x < 37 else hexc('86868c'))
    # scar on the left cheek
    t.cizgi(27, 38, 30, 45, hexc('b06a5a'))
    # cap
    t.elips(36, 19, 21, 8, golge3(hexc('4e5c36'), hexc('3a4528'), hexc('283019')))
    t.dik(17, 21, 56, 25, hexc('1a1f10'))
    t.dik(17, 22, 56, 24, hexc('d9b44a'))
    t.cokgen([(18, 25), (54, 25), (50, 29), (22, 29)], lambda x, y: hexc('15170c'))
    t.elips(36, 16, 4, 4, lambda nx, ny: hexc('f0d070') if nx < 0.2 else hexc('a8862f'))
    if siborg:
        # the right half is a machine: metal plate, a red eye, cables
        def metal(x, y):
            if x < 37:
                return None
            return hexc('8a8d9a') if (x + y) % 7 else hexc('6a6d7a')
        t.cokgen([(37, 26), (52, 28), (52, 50), (45, 54), (37, 52)], metal)
        for y in (32, 41, 48):
            t.cizgi(37, y, 51, y, hexc('4a4c58'))
        for x, y in ((40, 30), (49, 30), (40, 50), (49, 46)):
            t.nokta(x, y, hexc('c8ccd8'))
        t.elips(43, 36, 3.5, 2.6, lambda nx, ny: hexc('ff3a2a') if nx * nx + ny * ny < 0.4 else hexc('a01818'))
        t.nokta(42, 35, hexc('ffd0c0'))
        for k in range(3):
            t.cizgi(46 + k * 2, 54, 44 + k * 3, 66, hexc('2a2c36'))
            t.cizgi(47 + k * 2, 54, 45 + k * 3, 66, hexc('c83a3a') if k == 1 else hexc('4a4c58'))
    return t.resim(arka_plan(hexc('3a1a1a') if siborg else hexc('2a2a1a'), hexc('0e0a0a'), 2 if siborg else 1, 7))


def zihin():
    t = Tuval()
    # metal rings
    t.elips(36, 36, 31, 31, golge3(hexc('6a6e7e'), hexc('4a4e5c'), hexc('2e3140'), hexc('1c1e28')))
    t.elips(36, 36, 25, 25, lambda nx, ny: hexc('15161e'))
    for a in range(0, 360, 30):
        r = math.radians(a)
        t.cizgi(36 + math.cos(r) * 26, 36 + math.sin(r) * 26, 36 + math.cos(r) * 30, 36 + math.sin(r) * 30, hexc('8a8e9e'))
    # the eye
    t.elips(36, 36, 21, 13, lambda nx, ny: hexc('2a0a0e') if nx * nx + ny * ny > 0.75 else hexc('5a0e14'))

    def iris(nx, ny):
        d = nx * nx + ny * ny
        if d < 0.12:
            return hexc('ffe6c8')
        if d < 0.3:
            return hexc('ff7a3a')
        if d < 0.6:
            return hexc('ff2a2a')
        return hexc('b0141c')
    t.elips(36, 36, 11, 11, iris)
    t.elips(36, 36, 2, 5, lambda nx, ny: hexc('1a0204'))
    t.nokta(32, 32, hexc('ffffff'))
    t.nokta(33, 32, hexc('ffffff'))
    return t.resim(arka_plan(hexc('2a0a10'), hexc('060208'), 2, 9), cerceve=False)


def parazit():
    """The unknown signal: a face lost in TV static, one red eye."""
    rnd = random.Random(17)
    im = Image.new('RGBA', (W, H), (0, 0, 0, 255))
    px = im.load()
    for y in range(H):
        band = rnd.random() < 0.1
        for x in range(W):
            v = rnd.randint(30, 170) + (50 if band else 0)
            # a head-and-shoulders shape, darker
            nx, ny = (x - 36) / 15.0, (y - 34) / 19.0
            if nx * nx + ny * ny < 1 or (y > 52 and abs(x - 36) < 26 - (y - 52) * -0.6):
                v = int(v * 0.45)
            px[x, y] = (v, v, min(255, int(v * 1.08)), 255)
    for y in range(0, H, 3):
        for x in range(W):
            r, g, b, a = px[x, y]
            px[x, y] = (r * 3 // 4, g * 3 // 4, b * 3 // 4, a)
    for dx in range(-2, 3):
        for dy in range(-1, 2):
            px[30 + dx, 32 + dy] = (255, 40, 40, 255)
    px[30, 32] = (255, 220, 200, 255)
    return im


def build():
    os.makedirs(OUT, exist_ok=True)
    out = {
        'aksoy': aksoy(),
        'kizil': asker(hexc('dd3333'), hexc('990000')),
        'mavi': asker(hexc('4b5cff'), hexc('1a22b0')),
        'general': general(),
        'siborg': general(True),
        'zihin': zihin(),
        'parazit': parazit(),
    }
    for k, im in out.items():
        im.save(os.path.join(OUT, 'portre_%s.png' % k))
    print('hikaye_portre: %d portre' % len(out))
    return out


if __name__ == '__main__':
    ims = build()
    sheet = Image.new('RGBA', (W * len(ims) * 3 + 12 * len(ims), H * 3), (30, 30, 30, 255))
    for i, im in enumerate(ims.values()):
        sheet.paste(im.resize((W * 3, H * 3), Image.NEAREST), (i * (W * 3 + 12), 0))
    sheet.save('/home/claude/test/portreler.png')
