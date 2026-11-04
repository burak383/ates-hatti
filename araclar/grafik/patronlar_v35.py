"""v3.5, 2. aşama: boss and mid-boss strips (game/enemies/genel_patron.gd) of
levels 11-20 -> ../../assets/v35/patron/<name>/ (Idle, Walk, Attack, Death;
the art faces right). Sources in kaynak/v35/yaratik and kaynak/v2 (credits
in KAYNAKLAR.txt); the hive's big organisms are drawn here.

  kristal_dev     golem (Redshrike, William.Thompsonj; CC-BY), violet crystal  L12 mid, x2
  yuruyen_kovan   "Sideview Sci-Fi" bipedal unit (ansimuz, CC0), overgrown     L12, x2
  kurbaga_kral    frogman (Redshrike, Evert, Puffalotti; CC-BY)                L14 mid, x3
  ana_yengec      "Warped Caves" crab (ansimuz, CC0)                           L15, x4
  orman_ruhu      Andromalius (Balmer; CC-BY)                                  L16, x2
  dev_salyangoz   spit-snail (surt, Emcee Flesher; CC0/CC-BY)                  L16 mid, x4
  kadim_bekci     golem, gold and turquoise                                    L17, x3
  ele_gecmis_avci "Sideview Sci-Fi" spaceship, hive-violet                     L18 mid, x2
  kovan_muhafizi  "Sideview Sci-Fi" mech, black and magenta                    L19 mid, x2
  tohum_kovani    drawn: the crashed seed pod                                  L11, 176
  derin_kraken    drawn: the kraken rising from the flooded dock               L14, 208
  asansor_kapisi  drawn: the elevator's overgrown gate                         L18, 208
  kovan_cekirdegi drawn: the mothership's heart                                L19, 208
  kovan_zihni     drawn: the hive mind with Demir Zihin's face grown in        L20, 208
                  (kovan_zihni_hasar: the face torn off, the eye beneath)

    python3 patronlar_v35.py
"""
import math
import os
import random

from PIL import Image, ImageDraw

import patronlar_v2 as P

HERE = os.path.dirname(os.path.abspath(__file__))
Y = os.path.join(HERE, 'kaynak', 'v35', 'yaratik')
OUT = os.path.join(HERE, '..', '..', 'assets', 'v35', 'patron')
P.OUT = OUT


def _y(n):
    return Image.open(os.path.join(Y, n)).convert('RGBA')


def grid(im, w, h, row, n):
    return [im.crop((i * w, row * h, i * w + w, row * h + h)) for i in range(n)]


def bottom(frames, kare):
    return P.square([f.crop(f.getbbox() or (0, 0, f.width, f.height)) for f in frames], kare)


# --------------------------------------------------------- recoloured --

def kristal(h, s, v):
    return 275 + (h % 40) * 0.3, min(1, s * 0.8 + 0.3), min(1, v * 1.05)


def altin(h, s, v):
    if v > 0.75:
        return 175, 0.6, 1.0                   # glowing turquoise glyphs
    return 40 + (h % 30) * 0.2, min(1, s * 0.6 + 0.35), v * 0.95


def golem(name, fn):
    g = _y('redshrike-thompson-golem-pal2-alpha.png')
    walk = bottom([P.hsv_map(f, fn) for f in grid(g, 64, 72, 0, 6)], 72)
    atk = bottom([P.hsv_map(f, fn) for f in grid(g, 64, 72, 1, 6)], 72)
    idle = [walk[0], P.shift(walk[0], 0, 1)]
    P.write(name, idle, walk, atk[2:4], P.death([walk[0]] * 3))


def kovan_biped():
    def fn(h, s, v):
        if s < 0.15:
            return 300, 0.25, v * 0.8
        return 290 + (h % 40) * 0.4, min(1, s * 0.9 + 0.2), v * 0.9
    fr = [P.hsv_map(f, fn) for f in P.cut(P._img('sideview', 'bipedal-unit.png'), 80)]
    fr = P.square(fr, 80)
    out = []
    for i, f in enumerate(fr):
        f = f.copy()
        d = ImageDraw.Draw(f)
        # hive sacs grown over its back, pulsing
        p = 1 if i % 2 else 0
        for (cx, cy, r) in ((22, 34, 7), (30, 26, 6), (16, 24, 5)):
            rr = r + p
            d.ellipse([cx - rr - 1, cy - rr - 1, cx + rr + 1, cy + rr + 1], fill=(40, 8, 40, 255))
            d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=(170, 70, 170, 255))
            d.ellipse([cx - 2, cy - 2, cx + 1, cy + 1], fill=(255, 190, 255, 255))
        out.append(f)
    f0 = out[0]
    idle = [f0, P.shift(f0, 0, 1)]
    attack = [P.glow(f0, (60, 40, 66, 46), (255, 120, 230)), P.shift(f0, -1, 0)]
    P.write('yuruyen_kovan', idle, out, attack, P.death([f0] * 3))


def kurbaga_kral():
    fr = _y('redshrike-evert-pufalotti-frogman-pal2-alpha.png')
    def fn(h, s, v):
        return 150 + (h % 40) * 0.3, min(1, s * 1.1), v * 0.95
    walk = [P.hsv_map(f, fn).transpose(Image.FLIP_LEFT_RIGHT) for f in grid(fr, 80, 40, 0, 6)]
    atk = [P.hsv_map(f, fn).transpose(Image.FLIP_LEFT_RIGHT) for f in grid(fr, 80, 40, 1, 4)]
    walk = P.square(walk, 80)
    atk = P.square(atk, 80)
    # a crown of coral spikes: the king of the drowned dock
    def taj(f):
        f = f.copy()
        b = f.getbbox()
        d = ImageDraw.Draw(f)
        cx = (b[0] + b[2]) // 2 + 4
        for k in (-4, 0, 4):
            d.polygon([(cx + k - 2, b[1] + 2), (cx + k, b[1] - 3), (cx + k + 2, b[1] + 2)], fill=(255, 120, 110, 255))
        return f
    walk = [taj(f) for f in walk]
    atk = [taj(f) for f in atk]
    P.write('kurbaga_kral', walk[:2], walk, atk[1:3], P.death([walk[0]] * 3))


def ana_yengec():
    c = _y('magara_crab-walk.png')
    def fn(h, s, v):
        return h + 20, min(1, s * 1.1), v
    walk = P.square([P.hsv_map(f, fn) for f in grid(c, 48, 32, 0, 4)], 48)
    idle = [walk[0], walk[0]]
    attack = [P.shift(walk[1], 0, -1), P.shift(walk[3], 0, -1)]
    P.write('ana_yengec', idle, walk, attack, P.death([walk[0]] * 3))


def orman_ruhu():
    a = _y('balmer-andromalius-57x88-alpha.png')
    def fn(h, s, v):
        return 300 + (h % 60) * 0.5 if 60 < h < 180 else h, min(1, s * 1.05), v
    idle = P.square([P.hsv_map(f, fn).transpose(Image.FLIP_LEFT_RIGHT) for f in grid(a, 57, 88, 0, 8)], 88)
    atk = P.square([P.hsv_map(f, fn).transpose(Image.FLIP_LEFT_RIGHT) for f in grid(a, 57, 88, 2, 8)], 88)
    P.write('orman_ruhu', idle[::2], idle, atk[4:8], P.death(idle[:3]))


def dev_salyangoz():
    sn = _y('surt-emceeflesher-spitsnail-alpha_0.png')
    idle = P.square([f.transpose(Image.FLIP_LEFT_RIGHT) for f in grid(sn, 32, 32, 2, 4)], 32)
    spit = P.square([f.transpose(Image.FLIP_LEFT_RIGHT) for f in grid(sn, 32, 32, 3, 10)], 32)
    P.write('dev_salyangoz', idle, idle, spit[3:7], P.death([idle[0]] * 3))


def ele_gecmis_avci():
    def fn(h, s, v):
        if s < 0.12:
            return 290, 0.2, v
        return 300 + (h % 60) * 0.3, min(1, s * 0.9 + 0.15), v * 0.9
    fr = [P.hsv_map(f, fn) for f in P.cut(P._img('sideview', 'ship-unit-with-thrusts.png'), 106)]
    fr = P.square(fr, 106, dy=14)
    attack = [P.glow(fr[0], (88, 50, 96, 58), (255, 120, 230)), fr[1]]
    P.write('ele_gecmis_avci', fr, fr, attack, P.death(fr))


def kovan_muhafizi():
    def fn(h, s, v):
        if s < 0.2:
            return 300, 0.3, v * 0.5
        return 315, min(1, s * 1.2), v
    walk = P.square([P.hsv_map(f, fn) for f in P.cut(P._img('sideview', 'mech-unit.png'), 96)], 96)
    f0 = walk[0]
    idle = [f0, P.shift(f0, 0, 1), P.shift(f0, 0, 1), f0]
    attack = [P.glow(f0, (44, 46, 52, 54), (255, 80, 220)), P.shift(P.glow(f0, (44, 46, 52, 54), (255, 80, 220)), -1, 0)]
    P.write('kovan_muhafizi', idle, walk, attack, P.death([f0, walk[5], walk[5]]))


# ----------------------------------------------------------- drawn ones --

def blob(d, cx, cy, rx, ry, pulse, pal, lumps=3, seed=0):
    for k, c in enumerate(pal):
        pts = []
        for i in range(28):
            a = i / 28 * math.tau
            w = 1.0 + 0.07 * math.sin(a * lumps + k + seed) + 0.04 * math.sin(a * 5 + pulse)
            pts.append((cx + math.cos(a) * (rx - k * 3 + pulse) * w, cy + math.sin(a) * (ry - k * 3 + pulse) * w))
        d.polygon(pts, fill=c + (255,))


def eye(d, cx, cy, r, glow=False, col=(255, 220, 60), look=0):
    d.ellipse([cx - r - 2, cy - r - 2, cx + r + 2, cy + r + 2], fill=(20, 4, 14, 255))
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=((255, 255, 220) if glow else col) + (255,))
    pr = max(2, r // 2)
    d.ellipse([cx - pr // 2 + look, cy - pr, cx + pr // 2 + look, cy + pr], fill=(20, 4, 14, 255))
    d.point((cx - r // 2, cy - r // 2), fill=(255, 255, 255, 255))


def damarlar(d, cx, cy, rx, ry, renk, seed, n=7):
    """Veins branching over a blob (detail for the pixel finish)."""
    rnd = random.Random(seed)
    for _ in range(n):
        a = rnd.random() * math.tau
        x, y = cx + math.cos(a) * rx * 0.25, cy + math.sin(a) * ry * 0.25
        for i in range(rnd.randint(4, 8)):
            a += rnd.uniform(-0.6, 0.6)
            nx, ny = x + math.cos(a) * 4, y + math.sin(a) * 4
            if ((nx - cx) / rx) ** 2 + ((ny - cy) / ry) ** 2 > 0.8:
                break
            d.line([x, y, nx, ny], fill=renk + (255,))
            if rnd.random() < 0.25:
                b = a + rnd.choice((-1.1, 1.1))
                d.line([nx, ny, nx + math.cos(b) * 3, ny + math.sin(b) * 3], fill=renk + (255,))
            x, y = nx, ny


def tendril(d, x, y, a, n, w, col, seed, phase=0.0):
    rnd = random.Random(seed)
    for i in range(n):
        a += rnd.uniform(-0.35, 0.35) + 0.08 * math.sin(phase + i)
        nx, ny = x + math.cos(a) * 6, y + math.sin(a) * 6
        d.line([x, y, nx, ny], fill=col + (255,), width=max(1, int(w * (1 - i / n)) + 1))
        x, y = nx, ny


def tohum(pulse, glow):
    k = 176
    im = Image.new('RGBA', (k, k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    base = k - 6
    # the crater rim and the tendrils it has driven into the ground
    for i, a in enumerate((2.6, 2.9, 3.3, 0.2, 0.5, -0.1)):
        tendril(d, 88 + math.cos(a) * 50, base - 10, a, 10, 4, (80, 30, 90), i, pulse)
    d.ellipse([10, base - 18, k - 10, base + 8], fill=(40, 26, 30, 255))
    # the cracked shell halves (left and right parts)
    for side in (-1, 1):
        x0 = 88 + side * 8
        pts = [(x0, base - 8), (x0 + side * 64, base - 10), (x0 + side * 70, base - 60),
               (x0 + side * 46, base - 120), (x0 + side * 16, base - 136), (x0 + side * 4, base - 90)]
        d.polygon(pts, fill=(54, 44, 52, 255), outline=(20, 14, 18, 255))
        for j in range(5):
            y = base - 20 - j * 22
            d.line([x0 + side * 10, y, x0 + side * (50 - j * 6), y - 10], fill=(255, 120, 40, 255) if (j + pulse) % 2 else (200, 70, 30, 255), width=2)
    # the core in the opening
    blob(d, 88, base - 70, 26, 40, pulse, [(60, 10, 70), (130, 40, 150), (190, 90, 210), (230, 150, 240)])
    damarlar(d, 88, base - 70, 26, 40, (120, 40, 140), 3)
    eye(d, 88, base - 74, 10, glow, (255, 120, 230))
    return im


def tohum_kovani():
    idle = [tohum(p, False) for p in (0, 1, 2, 1)]
    P.write('tohum_kovani', idle, idle, [tohum(2, True), tohum(1, True)], P.death(idle))


def kraken(phase, glow):
    k = 208
    im = Image.new('RGBA', (k, k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    base = k - 1
    # tentacles: two big arms (the parts) and smaller ones
    for i, (x, a) in enumerate(((60, -2.2), (148, -0.9), (40, -2.6), (168, -0.5), (80, -1.9), (128, -1.2))):
        w = 15 if i < 2 else 8
        n = 18 if i < 2 else 11
        tendril(d, x, base - 20, a, n, w + 2, (40, 12, 50), i + 3, phase * 0.8)
        tendril(d, x, base - 20, a, n, w, (140, 70, 160) if i < 2 else (110, 50, 130), i + 3, phase * 0.8)
    # the head
    blob(d, 104, base - 70, 58, 62, phase % 2, [(40, 10, 50), (100, 40, 120), (150, 80, 170), (180, 120, 200)], 4, 2)
    damarlar(d, 104, base - 70, 58, 62, (110, 50, 130), 5, 10)
    for k in range(9):                 # warts on the head
        wx, wy = 104 + math.cos(k * 0.9 + 0.4) * 36, base - 70 + math.sin(k * 0.9 + 0.4) * 40
        d.ellipse([wx - 2, wy - 2, wx + 2, wy + 2], fill=(200, 150, 220, 255))
    for x in (70, 104, 138):
        d.ellipse([x - 6, base - 128, x + 6, base - 116], fill=(220, 160, 230, 255))
    eye(d, 104, base - 72, 16, glow, (120, 255, 200), int(math.sin(phase) * 3))
    # its beak and the water it rises from
    d.polygon([(94, base - 40), (114, base - 40), (104, base - 26)], fill=(230, 210, 140, 255))
    # the foam where it breaks out of the dock's floor
    for x in range(20, k - 20, 10):
        d.ellipse([x - 5, base - 8, x + 5, base], fill=(200, 230, 255, 230))
    return im


def derin_kraken():
    idle = [kraken(p, False) for p in (0, 1, 2, 3)]
    P.write('derin_kraken', idle, idle, [kraken(1, True), kraken(2, True)], P.death(idle))


def kapi(phase, glow):
    k = 208
    im = Image.new('RGBA', (k, k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    base = k - 1
    # the steel frame of the elevator gate
    d.rectangle([20, 8, k - 20, base], fill=(46, 50, 64, 255), outline=(14, 16, 22, 255))
    d.rectangle([34, 22, k - 34, base - 10], fill=(18, 20, 28, 255))
    for y in range(14, base - 6, 12):
        d.line([22, y, 30, y], fill=(255, 160, 70, 255))
        d.line([k - 30, y, k - 22, y], fill=(255, 160, 70, 255))
    # hive growth over it
    for i, (x, y, a) in enumerate(((36, 30, 0.6), (170, 40, 2.4), (40, 160, -0.5), (168, 150, 3.6), (104, 24, 1.6))):
        tendril(d, x, y, a, 9, 5, (120, 40, 120), i + 7, phase)
    # the turrets (parts): upper and lower, on the right edge
    for y in (54, 150):
        d.rectangle([k - 46, y - 12, k - 18, y + 12], fill=(70, 76, 96, 255), outline=(14, 16, 22, 255))
        d.rectangle([k - 18, y - 4, k - 2, y + 4], fill=(90, 96, 118, 255))
        d.ellipse([k - 40, y - 6, k - 28, y + 6], fill=(255, 140, 60, 255) if glow else (190, 80, 40, 255))
    # the iris (the heart of the gate)
    blob(d, 104, 102, 40, 40, phase % 2, [(40, 8, 40), (120, 30, 110), (200, 80, 180)], 6, 4)
    for i in range(8):
        a = i / 8 * math.tau + phase * 0.2
        d.line([104, 102, 104 + math.cos(a) * 34, 102 + math.sin(a) * 34], fill=(60, 10, 60, 255), width=3)
    eye(d, 104, 102, 12, glow, (255, 100, 200))
    return im


def asansor_kapisi():
    idle = [kapi(p, False) for p in (0, 1, 2, 1)]
    P.write('asansor_kapisi', idle, idle, [kapi(2, True), kapi(1, True)], P.death(idle))


def kalp_ciz(phase, glow):
    k = 208
    im = Image.new('RGBA', (k, k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    base = k - 1
    # veins to the walls and the floor
    for i, (x, y, a) in enumerate(((104, 40, -1.6), (60, 100, 3.0), (148, 100, 0.0), (80, 150, 2.2), (128, 150, 0.9))):
        tendril(d, x, y, a, 14, 6, (110, 20, 40), i + 11, phase)
    # two nodes (parts) on stalks
    for x in (36, 172):
        d.line([x, 120, 104, 110], fill=(90, 20, 40, 255), width=6)
        blob(d, x, 120, 18, 18, phase % 2, [(60, 10, 20), (160, 40, 60), (230, 100, 120)], 3, x)
        d.ellipse([x - 5, 115, x + 5, 125], fill=(255, 230, 200, 255) if glow else (255, 160, 120, 255))
    # the heart
    blob(d, 104, 110, 44, 50, phase % 3, [(50, 6, 16), (140, 20, 40), (210, 60, 80), (250, 130, 140)], 2, 9)
    damarlar(d, 104, 110, 44, 50, (150, 30, 50), 7, 10)
    eye(d, 104, 104, 14, glow, (255, 80, 80))
    d.rectangle([60, base - 8, 148, base], fill=(40, 10, 18, 255))
    return im


def kovan_cekirdegi():
    idle = [kalp_ciz(p, False) for p in (0, 1, 2, 1)]
    P.write('kovan_cekirdegi', idle, idle, [kalp_ciz(2, True), kalp_ciz(1, True)], P.death(idle))


def zihin(phase, glow, kirik):
    k = 208
    im = Image.new('RGBA', (k, k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    base = k - 1
    # roots from the brain down into the floor of the chamber
    for i, (x, a) in enumerate(((70, 2.1), (138, 1.0), (90, 1.8), (118, 1.35), (104, 1.57))):
        tendril(d, x, 120, a, 14, 9, (40, 6, 26), i + 21, phase)
        tendril(d, x, 120, a, 14, 7, (120, 30, 80), i + 21, phase)
    # the brain: two lobes (parts)
    for side in (-1, 1):
        blob(d, 104 + side * 38, 82, 44, 54, phase % 2, [(60, 10, 40), (150, 50, 110), (210, 110, 170), (240, 170, 210)], 5, side)
        damarlar(d, 104 + side * 38, 82, 44, 54, (170, 70, 130), 11 + side, 6)
        for j in range(6):
            y = 46 + j * 12
            d.arc([104 + side * 38 - 30, y - 6, 104 + side * 38 + 30, y + 10], 200, 340, fill=(110, 30, 80, 255), width=2)
    # Demir Zihin's face, grown into the brain (or the eye under it)
    if not kirik:
        d.rectangle([76, 92, 132, 150], fill=(60, 64, 76, 255), outline=(16, 16, 22, 255))
        d.rectangle([80, 96, 128, 104], fill=(90, 94, 110, 255))
        for x in (90, 118):
            d.ellipse([x - 7, 112, x + 7, 124], fill=(20, 4, 8, 255))
            d.ellipse([x - 5, 114, x + 5, 122], fill=(255, 255, 220, 255) if glow else (255, 40, 40, 255))
        for x in range(84, 126, 6):
            d.line([x, 134, x, 144], fill=(30, 30, 38, 255), width=2)
    else:
        blob(d, 104, 120, 30, 30, phase % 2, [(40, 0, 20), (160, 20, 60), (240, 90, 120)], 3, 5)
        eye(d, 104, 120, 16, glow, (255, 230, 120), int(math.sin(phase) * 4))
        for x, y in ((78, 100), (130, 104), (84, 146)):
            d.polygon([(x - 6, y), (x + 6, y - 4), (x + 2, y + 8)], fill=(70, 74, 86, 255))
    return im


def kovan_zihni():
    for name, kirik in (('kovan_zihni', False), ('kovan_zihni_hasar', True)):
        idle = [zihin(p, False, kirik) for p in (0, 1, 2, 1)]
        P.write(name, idle, idle, [zihin(2, True, kirik), zihin(1, True, kirik)], P.death(idle))


def build():
    golem('kristal_dev', kristal)
    golem('kadim_bekci', altin)
    kovan_biped()
    kurbaga_kral()
    ana_yengec()
    orman_ruhu()
    dev_salyangoz()
    ele_gecmis_avci()
    kovan_muhafizi()
    tohum_kovani()
    derin_kraken()
    asansor_kapisi()
    kovan_cekirdegi()
    kovan_zihni()
    print('patronlar_v35: tamam')


if __name__ == '__main__':
    build()
