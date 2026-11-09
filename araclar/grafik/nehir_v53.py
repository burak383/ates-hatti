"""v5.3 NEHİR GEÇİDİ: the art of the river level, drawn from scratch.

    python3 nehir_v53.py         -> ../../assets/v53/*.png (+ patron/hucumbotu)

All of it is pixel art at the game's own resolution (1 px = 1 game pixel):
  tekne.png          the players' patrol boat (bow right, deck at y=DECK)
  kutuk.png          end of a fallen trunk lying low across the river
  dal.png            a great branch over the river with vines hanging down
  mayin.png          floating naval mine        varil.png  explosive drum
  dusman_botu_0/1    the enemy's armed speedboat (2 frames: spray)
  patron/hucumbotu/  the boss: General Demirtaş's armoured hovercraft
                     (Idle, Walk, Attack strips of square 200 px frames)
"""
import math
import os
import random

from PIL import Image

from piksel import OUTLINE, outlined

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets', 'v53')


def C(s):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


class Px:
    """A small RGBA canvas with pixel-art helpers."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        self.p = self.im.load()

    def set(self, x, y, c, a=255):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.p[x, y] = tuple(c[:3]) + (a,)

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.p[x, y]
        return (0, 0, 0, 0)

    def rect(self, x, y, w, h, c):
        for yy in range(int(y), int(y + h)):
            for xx in range(int(x), int(x + w)):
                self.set(xx, yy, c)

    def hline(self, x0, x1, y, c):
        for x in range(int(x0), int(x1) + 1):
            self.set(x, y, c)

    def vline(self, x, y0, y1, c):
        for y in range(int(y0), int(y1) + 1):
            self.set(x, y, c)

    def poly(self, pts, c):
        """Fill a polygon (scanline, pixel centres)."""
        ys = [p[1] for p in pts]
        for y in range(int(min(ys)), int(max(ys)) + 1):
            yc = y + 0.5
            xs = []
            n = len(pts)
            for i in range(n):
                x0, y0 = pts[i]
                x1, y1 = pts[(i + 1) % n]
                if (y0 <= yc < y1) or (y1 <= yc < y0):
                    xs.append(x0 + (yc - y0) * (x1 - x0) / (y1 - y0))
            xs.sort()
            for i in range(0, len(xs) - 1, 2):
                for x in range(int(math.ceil(xs[i] - 0.5)), int(math.floor(xs[i + 1] - 0.5)) + 1):
                    self.set(x, y, c)

    def disc(self, cx, cy, r, c):
        for y in range(int(cy - r - 1), int(cy + r + 2)):
            for x in range(int(cx - r - 1), int(cx + r + 2)):
                if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                    self.set(x, y, c)

    def line(self, x0, y0, x1, y1, c):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n + 1):
            t = i / max(1, n)
            self.set(round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), c)

    def shade(self, fn):
        """fn(x, y, rgba) -> rgb or None for every opaque pixel."""
        for y in range(self.h):
            for x in range(self.w):
                v = self.p[x, y]
                if v[3]:
                    r = fn(x, y, v)
                    if r is not None:
                        self.p[x, y] = tuple(r[:3]) + (v[3],)

    def outline(self, color=OUTLINE):
        o = outlined(self.im, color)
        return o

    def save(self, path, outline=True):
        im = self.outline() if outline else self.im
        os.makedirs(os.path.dirname(path), exist_ok=True)
        im.save(path)
        print('yazıldı', os.path.relpath(path, os.path.join(HERE, '..', '..')), im.size)
        return im


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


# ----------------------------------------------------------------- boat ---
# deck surface at y = DECK (before the 1 px outline is added the image
# grows by 1 on every side, so in the saved PNG it is DECK + 1)
DECK = 9
BOAT_W = 156


def tekne():
    W, H = BOAT_W, 38
    c = Px(W, H)
    hull_d, hull, hull_l = C('22344e'), C('34507a'), C('5478a6')
    red, red_d = C('c8382c'), C('86241e')
    wood, wood_d, wood_l = C('9a6a3a'), C('6e4826'), C('c08c52')
    steel, steel_d = C('8a94a6'), C('545c6c')
    # hull: flat deck at DECK, bottom curving up at the bow (right)
    top = DECK + 2
    pts = [(10, top), (142, top), (150, top - 4), (155, top - 7), (154, top - 3), (148, 20), (136, 30),
           (20, 30), (12, 26), (8, top + 4)]
    c.poly(pts, hull)
    # light along the upper hull, dark below the waterline
    def hs(x, y, v):
        if tuple(v[:3]) != hull:
            return None
        if y <= top + 2:
            return hull_l
        if y >= 22:
            return hull_d
        return None
    c.shade(hs)
    # red stripe of the Ateş Hattı
    for x in range(12, 150):
        y = top + 5 - (max(0, x - 138) // 3)
        c.set(x, y, red)
        c.set(x, y + 1, red_d)
    # number on the side: "08"
    c.rect(28, top + 8, 4, 5, C('e8e0c8'))
    c.rect(29, top + 9, 2, 3, hull)
    c.rect(34, top + 8, 4, 5, C('e8e0c8'))
    c.set(35, top + 9, hull)
    c.set(36, top + 9, hull)
    c.set(35, top + 11, hull)
    c.set(36, top + 11, hull)
    # rivets
    for x in range(18, 136, 9):
        c.set(x, top + 3, hull_d)
    # deck planks (walkable top, 2 px thick wood strip with railing posts)
    c.rect(10, DECK, 134, 2, wood)
    for x in range(10, 144):
        if x % 11 == 0:
            c.set(x, DECK, wood_d)
            c.set(x, DECK + 1, wood_d)
        else:
            c.set(x, DECK, wood_l if x % 3 else wood)
    # bow tip and bumper
    c.poly([(142, DECK), (150, DECK - 3), (156, DECK - 7), (155, DECK - 2), (148, DECK + 2), (142, DECK + 2)], hull_l)
    c.line(143, DECK, 155, DECK - 7, red)
    # thin railing along the back half (posts + rope)
    for x in (16, 34, 52):
        c.vline(x, DECK - 9, DECK - 1, steel)
        c.set(x, DECK - 10, steel_d)
    c.hline(16, 52, DECK - 8, steel_d)
    # bow light / gun mount stub at the front
    c.rect(128, DECK - 3, 8, 3, steel_d)
    c.rect(130, DECK - 5, 4, 2, steel)
    c.set(131, DECK - 6, C('ffd27a'))
    # stern: outboard motor hanging off the left end
    c.rect(0, DECK - 8, 10, 10, C('2a2a30'))
    c.rect(1, DECK - 7, 8, 3, red)
    c.rect(1, DECK - 4, 8, 1, C('46464e'))
    c.rect(3, DECK + 2, 4, 18, C('34343c'))
    c.rect(4, DECK + 2, 1, 18, C('4c4c56'))
    c.rect(1, DECK + 19, 9, 3, C('2a2a30'))
    # flag on a short mast at the stern
    c.vline(12, DECK - 20, DECK - 1, steel)
    c.poly([(13, DECK - 20), (22, DECK - 17), (13, DECK - 14)], red)
    c.set(15, DECK - 17, C('ffd84a'))
    return c.save(os.path.join(OUT, 'tekne.png'))


# ------------------------------------------------------------- hazards ---
def kutuk():
    """End of a thick trunk lying across the river (seen end-on)."""
    c = Px(26, 24)
    bark, bark_d, bark_l = C('5a3a22'), C('3a2414'), C('7a5432')
    ring, ring_d, core = C('c89a62'), C('a07444'), C('dcb47a')
    c.disc(13, 12, 11.5, bark)
    for y in range(24):
        for x in range(26):
            v = c.get(x, y)
            if v[3]:
                d = math.hypot(x + 0.5 - 13, y + 0.5 - 12)
                if d > 10.5 and y < 10:
                    c.set(x, y, bark_l)
                elif d > 10.5 and y > 15:
                    c.set(x, y, bark_d)
    c.disc(13, 12, 8.6, ring)
    for r, col in [(7.0, ring_d), (6.2, ring), (4.4, ring_d), (3.6, ring), (1.8, core)]:
        c.disc(13, 12, r, col)
    # cracks
    c.line(13, 12, 19, 7, ring_d)
    c.line(13, 12, 8, 17, ring_d)
    # moss on top
    for x in range(5, 21):
        if random.random() < 0.7:
            c.set(x, 1 + int(abs(x - 13) / 4), C('4e8a3a'))
    c.set(9, 2, C('6eb04a'))
    c.set(16, 2, C('6eb04a'))
    return c.save(os.path.join(OUT, 'kutuk.png'))


def dal():
    """A great branch reaching over the river with vines down to head height.
    The image's top is the top of the screen; the vines end at the bottom."""
    W, H = 80, 166
    c = Px(W, H)
    bark, bark_d, bark_l = C('4a3420'), C('2e2014'), C('6a4c30')
    leaf, leaf_d, leaf_l = C('2e6a2a'), C('1e4a1e'), C('5aa03e')
    # the branch: thick at the left, thinner to the right, slight curve
    for x in range(W):
        t = x / W
        y0 = 6 + int(6 * math.sin(t * 3.0))
        th = int(16 - 9 * t)
        for y in range(y0, y0 + th):
            col = bark_l if y < y0 + 3 else (bark_d if y > y0 + th - 4 else bark)
            c.set(x, y, col)
    # leaf clumps on the branch
    rnd = random.Random(5)
    for _ in range(26):
        cx, cy = rnd.randint(0, W), rnd.randint(0, 22)
        r = rnd.uniform(4, 8)
        c.disc(cx, cy, r, leaf)
        c.disc(cx - 1, cy - 1, r * 0.6, leaf_l)
    # vines: wavy lines down, ending in leaf tips; longest in the middle
    for i, vx in enumerate(range(6, W - 4, 6)):
        length = H - 4 - rnd.randint(0, 22) - (14 if i in (0, 11) else 0)
        ph = rnd.uniform(0, 6)
        for y in range(16, length):
            x = vx + int(round(math.sin(y * 0.08 + ph) * 1.6))
            c.set(x, y, leaf_d)
            if y % 9 == (i * 3) % 9:
                c.set(x + 1, y, leaf)
                c.set(x - 1, y + 1, leaf)
                c.set(x + 2, y + 1, leaf_l)
        x = vx + int(round(math.sin(length * 0.08 + ph) * 1.6))
        c.disc(x, length, 2.2, leaf)
        c.set(x, length - 1, leaf_l)
    return c.save(os.path.join(OUT, 'dal.png'))


def kulube():
    """Lookout hut on bamboo stilts over the river (decoration; the floor is
    the level's "=" bridge row). Floor line at y = 56 in the image."""
    W, H = 80, 132
    F = 56
    c = Px(W, H)
    bam, bam_d, bam_l = C('a88a4a'), C('6e5a2e'), C('cdb06a')
    straw, straw_d, straw_l = C('b0903e'), C('7a6024'), C('dcc070')
    wall, wall_d = C('8a6e3a'), C('5a4624')
    # stilts with knots, down into the water
    for x in (8, 30, 50, 70):
        c.rect(x, F, 3, H - F, bam)
        c.vline(x, F, H - 1, bam_d)
        c.vline(x + 2, F, H - 1, bam_l)
        for y in range(F + 10, H, 14):
            c.hline(x - 1, x + 3, y, bam_d)
    # cross braces
    for (x0, x1) in ((10, 31), (31, 51), (51, 71)):
        c.line(x0, F + 6, x1, F + 34, bam_d)
        c.line(x1, F + 6, x0, F + 34, bam_d)
    c.hline(8, 72, F + 4, bam_d)
    # hut walls of bamboo slats
    c.rect(12, F - 30, 56, 30, wall)
    for x in range(12, 68, 4):
        c.vline(x, F - 30, F - 1, wall_d)
    # window with darkness and a lantern glow
    c.rect(24, F - 24, 14, 10, C('1e1610'))
    c.rect(24, F - 24, 14, 1, bam_l)
    c.rect(48, F - 22, 6, 8, C('ffc860'))
    c.rect(49, F - 21, 4, 6, C('fff0a0'))
    c.vline(51, F - 26, F - 22, bam_d)
    # thatched roof
    c.poly([(2, F - 28), (78, F - 28), (64, F - 50), (16, F - 50)], straw)
    for y in range(F - 50, F - 27):
        for x in range(0, W):
            v = c.get(x, y)
            if v[3] and tuple(v[:3]) == straw:
                if (x * 7 + y * 3) % 5 == 0:
                    c.set(x, y, straw_d)
                elif y < F - 46:
                    c.set(x, y, straw_l)
    for x in range(2, 78, 3):
        c.vline(x, F - 28, F - 26 + (x % 2), straw_d)
    # railing at the open front
    c.hline(2, 12, F - 10, bam)
    c.vline(2, F - 10, F - 1, bam_d)
    c.hline(68, 78, F - 10, bam)
    c.vline(78, F - 10, F - 1, bam_d)
    return c.save(os.path.join(OUT, 'kulube.png'))


def mayin():
    c = Px(20, 20)
    body, body_d, body_l = C('3c3a36'), C('24221e'), C('6a645a')
    c.disc(10, 10, 6.5, body)
    for y in range(20):
        for x in range(20):
            if c.get(x, y)[3]:
                if x + y < 15:
                    c.set(x, y, body_l)
                elif x + y > 24:
                    c.set(x, y, body_d)
    # horns
    for a in range(8):
        ang = a * math.pi / 4
        x = 10 + math.cos(ang) * 8
        y = 10 + math.sin(ang) * 8
        c.line(10 + math.cos(ang) * 6, 10 + math.sin(ang) * 6, x, y, C('8a8270'))
        c.set(round(x), round(y), C('c8b88a'))
    # red band and blinking-light socket
    c.hline(4, 16, 10, C('a02a22'))
    c.set(10, 6, C('ff5a3a'))
    return c.save(os.path.join(OUT, 'mayin.png'))


def varil():
    c = Px(16, 20)
    red, red_d, red_l = C('b8342a'), C('7a2018'), C('e05a42')
    c.rect(1, 1, 14, 18, red)
    for y in range(1, 19):
        c.set(1, y, red_d)
        c.set(2, y, red_d)
        c.set(13, y, red_l)
        c.set(14, y, red_d)
    for y in (2, 9, 16):
        c.hline(1, 14, y, red_d)
    # hazard label
    c.rect(4, 5, 8, 7, C('ffd23a'))
    c.poly([(8, 6), (11, 11), (5, 11)], C('2a2420'))
    c.set(8, 9, C('ffd23a'))
    return c.save(os.path.join(OUT, 'varil.png'))


def dusman_botu():
    """Enemy speedboat facing LEFT (it comes upstream): hull, windscreen,
    a soldier behind a mounted gun at the front."""
    frames = []
    for f in range(2):
        W, H = 74, 40
        c = Px(W, H)
        hull, hull_d, hull_l = C('3a3a2e'), C('22221a'), C('5a5a46')
        cam1, cam2 = C('4e5a2e'), C('6a7240')
        top = 20
        c.poly([(0, top - 6), (10, top), (70, top), (73, top + 2), (70, 32), (16, 32), (6, 26)], hull)
        def hs(x, y, v):
            if tuple(v[:3]) != hull:
                return None
            if y <= top + 1:
                return hull_l
            if y >= 28:
                return hull_d
            if (x // 6 + y // 4) % 3 == 0:
                return cam1
            return None
        c.shade(hs)
        c.hline(4, 70, top + 4, C('c8a032'))
        # cabin + windscreen
        c.rect(36, top - 9, 20, 9, hull_l)
        c.rect(38, top - 8, 9, 5, C('8ac8e0'))
        c.rect(38, top - 8, 3, 2, C('d8f4ff'))
        c.rect(50, top - 12, 2, 4, C('8a8a7a'))
        # gunner: helmet, body, mounted gun pointing left
        c.rect(20, top - 14, 8, 14, C('5a6a34'))       # body
        c.rect(19, top - 19, 9, 5, C('3e4a24'))        # helmet
        c.rect(20, top - 15, 7, 2, C('d8a878'))        # face
        c.rect(21, top - 15, 2, 1, C('2a2018'))
        c.rect(6, top - 11, 16, 3, C('2a2a2a'))        # gun barrel
        c.rect(14, top - 9, 6, 6, C('4a4a4a'))         # mount
        c.set(5, top - 10, C('5a5a5a'))
        # spray at the bow / wake at the stern (animated)
        for i in range(6):
            sx = 2 + i * 2 + f
            c.set(sx, top + 8 - (i % 3) - f, C('e8f4ff'))
        for i in range(5):
            c.set(W - 3 - (i * 2 + f) % 6, top + 6 + i, C('c8e4f4'))
        frames.append(c.save(os.path.join(OUT, 'dusman_botu_%d.png' % f)))
    return frames


# ---------------------------------------------------------------- boss ---
# square frames, the art faces RIGHT (Serit mirrors it to face the player
# on the left); anchor = waterline under the middle of the hull
BF = 200
B_CAPA = (100, 150)


def hucumbotu_kare(t, anim):
    c = Px(BF, BF)
    rnd = random.Random(7)
    armor, armor_d, armor_l = C('4a4e3a'), C('2c2e22'), C('70765a')
    skirt, skirt_d, skirt_l = C('2a2a2c'), C('18181a'), C('46464a')
    red, red_d = C('a8282a'), C('6a1618')
    steel, steel_d, steel_l = C('7a8090'), C('4a505c'), C('a8b0c0')
    glass, glass_l = C('6ab0d0'), C('c8eeff')
    wl = B_CAPA[1]
    # rubber skirt along the waterline (ripples with t)
    for x in range(14, 188):
        bump = int(1.5 * math.sin(x * 0.35 + t * 1.3))
        for y in range(wl - 12 + bump, wl + 2):
            col = skirt_l if y < wl - 9 + bump else (skirt_d if y > wl - 2 else skirt)
            c.set(x, y, col)
        if (x + t * 2) % 7 == 0:
            c.set(x, wl - 6 + bump, skirt_d)
    # hull plate above the skirt, with a wedge bow at the right
    c.poly([(16, wl - 12), (176, wl - 12), (192, wl - 22), (190, wl - 30), (20, wl - 30), (12, wl - 24)], armor)
    def hs(x, y, v):
        if tuple(v[:3]) != armor:
            return None
        if y <= wl - 28:
            return armor_l
        if y >= wl - 15:
            return armor_d
        if (x * 3 + y * 5) % 37 == 0:
            return armor_d
        return None
    c.shade(hs)
    for x in range(22, 184, 10):
        c.set(x, wl - 26, armor_d)
        c.set(x, wl - 16, armor_d)
    # red war stripe and number
    c.hline(18, 186, wl - 21, red)
    c.hline(16, 184, wl - 20, red_d)
    for i, ch in enumerate([(0, 0), (4, 0)]):
        c.rect(40 + ch[0], wl - 27, 3, 5, C('e8d8b0'))
    c.rect(41, wl - 26, 1, 3, armor)
    c.rect(44, wl - 26, 2, 1, armor)
    c.rect(44, wl - 24, 2, 1, armor)
    # deck superstructure: bridge with windows (centre-left)
    c.poly([(54, wl - 30), (112, wl - 30), (108, wl - 54), (62, wl - 54)], armor)
    c.rect(62, wl - 56, 46, 3, armor_l)
    for i, wx in enumerate(range(68, 104, 9)):
        c.rect(wx, wl - 49, 7, 6, glass)
        c.rect(wx, wl - 49, 2, 2, glass_l)
    c.rect(56, wl - 36, 54, 2, armor_d)
    # radar mast with spinning dish
    c.vline(84, wl - 76, wl - 56, steel)
    c.vline(85, wl - 76, wl - 56, steel_d)
    ang = t * 0.7
    dx = int(round(math.cos(ang) * 10))
    c.line(84 - dx, wl - 78, 84 + dx, wl - 78, steel_l)
    c.line(84 - dx, wl - 77, 84 + dx, wl - 77, steel_d)
    c.set(84, wl - 80, C('ff4a3a') if t % 4 < 2 else C('7a2a22'))
    # antenna + flag at the stern
    c.vline(30, wl - 70, wl - 30, steel_d)
    fw = 2 * math.sin(t * 0.9)
    c.poly([(31, wl - 70), (46, wl - 67 + fw), (31, wl - 62)], red)
    c.set(36, wl - 67, C('1a1a1a'))
    # rocket pod box (stern deck, left)
    c.rect(20, wl - 44, 30, 14, steel_d)
    c.rect(21, wl - 43, 28, 3, steel)
    for i in range(3):
        for j in range(2):
            c.disc(27 + i * 9, wl - 37 + j * 5, 2.0, C('1a1a1e'))
            c.set(27 + i * 9, wl - 37 + j * 5, C('ff6a3a') if anim == 'Attack' and t % 2 == 0 else C('3a2a2a'))
    # main turret with twin cannons (bow deck, right)
    rec = 3 if anim == 'Attack' and t % 3 == 0 else 0
    c.poly([(122, wl - 30), (164, wl - 30), (160, wl - 44), (128, wl - 46)], steel_d)
    c.poly([(128, wl - 44), (158, wl - 44), (154, wl - 50), (134, wl - 51)], steel)
    c.rect(136, wl - 49, 14, 2, steel_l)
    for by in (wl - 42, wl - 37):
        c.rect(158 - rec, by, 30, 3, C('2a2c30'))
        c.rect(158 - rec, by, 30, 1, C('5a5e66'))
        c.rect(186 - rec, by - 1, 4, 5, C('1a1a1e'))
    if anim == 'Attack' and t % 3 == 0:
        for by in (wl - 41, wl - 36):
            c.disc(194, by, 3.5, C('ffd06a'))
            c.disc(194, by, 1.8, C('ffffff'))
    # front machine-gun nest on the bow
    c.rect(170, wl - 36, 10, 6, steel_d)
    c.rect(178, wl - 35, 12, 2, C('2a2c30'))
    # spray thrown up at the sides of the skirt
    for i in range(10):
        a = (t * 3 + i * 17) % 23
        c.set(10 + (i * 19) % 180, wl - 2 - a % 5, C('e8f6ff'))
    for i in range(6):
        c.set(6 - (t + i) % 6, wl - 4 - i, C('c8e6f6'))
        c.set(192 + (t + i) % 6, wl - 3 - i % 4, C('c8e6f6'))
    return c.outline()


def hucumbotu():
    d = os.path.join(OUT, 'patron', 'hucumbotu')
    os.makedirs(d, exist_ok=True)
    for anim, n in [('Idle', 6), ('Walk', 6), ('Attack', 6)]:
        strip = Image.new('RGBA', (BF * n, BF), (0, 0, 0, 0))
        for i in range(n):
            fr = hucumbotu_kare(i, anim)
            # outline grew the frame by 2: crop back to BF keeping the anchor
            strip.alpha_composite(fr.crop((1, 1, BF + 1, BF + 1)), (i * BF, 0))
        strip.save(os.path.join(d, anim + '.png'))
        print('yazıldı', anim, strip.size)


if __name__ == '__main__':
    random.seed(3)
    tekne()
    kutuk()
    dal()
    kulube()
    mayin()
    varil()
    dusman_botu()
    hucumbotu()
