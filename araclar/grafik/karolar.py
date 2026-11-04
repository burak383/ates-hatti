"""Level tiles (16x16) for the canyon outpost and the enemy base, plus the
decoration and background-wall tiles. Collision codes follow the game:
0 empty, 1 floating platform, 2 solid, 4 water, 6-8 rising incline,
9-11 falling incline. The walkable surface of solid and platform cells is
drawn at row 6 (the game stands objects 6 px into the top cell).

Writes ../../assets/tiles.png and tiles.json (name -> atlas cell + code)."""
import json
import math
import random
from PIL import Image
from piksel import hexc

T = 16
COLS = 16

C = {
    'g0': hexc('a6e860'), 'g1': hexc('6cc040'), 'g2': hexc('3e8a2c'), 'g3': hexc('22562a'),
    'd0': hexc('c89060'), 'd1': hexc('a86e44'), 'd2': hexc('844e32'), 'd3': hexc('5e3424'),
    'd4': hexc('3c1e18'),
    's0': hexc('cfc4bc'), 's1': hexc('9a8c86'), 's2': hexc('6a5c5c'), 's3': hexc('443a40'),
    'm0': hexc('dce2ea'), 'm1': hexc('a8b2c2'), 'm2': hexc('77829a'), 'm3': hexc('4c5468'),
    'm4': hexc('2e3344'), 'm5': hexc('1c1f2c'),
    'y0': hexc('ffd040'), 'y1': hexc('c08a10'), 'k': hexc('16141e'),
    'w0': hexc('d8f6ff'), 'w1': hexc('7ad0f0'), 'w2': hexc('3a8ad0'), 'w3': hexc('1c4a8a'),
    'w4': hexc('102a5a'),
    'b0': hexc('d09050'), 'b1': hexc('a86a34'), 'b2': hexc('6e4020'), 'b3': hexc('3e2412'),
    'r0': hexc('ff5a4a'), 'r1': hexc('b02838'), 'l0': hexc('fff2a0'), 'l1': hexc('ffb040'),
    'f0': hexc('5aa840'), 'f1': hexc('357a30'), 'f2': hexc('1e4a28'),
    'p0': hexc('ff9aa0'), 'p1': hexc('e05a8a'),
}
SURF = 6   # row of the walkable surface inside a top cell


class Tile:
    def __init__(self):
        self.im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
        self.px = self.im.load()

    def set(self, x, y, c):
        if 0 <= x < T and 0 <= y < T:
            self.px[x, y] = tuple(c) + (255,)

    def get(self, x, y):
        return self.px[x, y]

    def fill(self, c, x0=0, y0=0, x1=T - 1, y1=T - 1):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.set(x, y, c)


# ------------------------------------------------------------- textures ---
BAYER4 = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def _alan(seed, harmonics=4):
    """A smooth field over the 16x16 cell that wraps at its edges (whole
    periods only), values about -1..1."""
    rnd = random.Random(seed)
    waves = [(rnd.randint(1, 3), rnd.randint(-3, 3), rnd.random() * math.tau, rnd.uniform(0.5, 1.0))
             for _ in range(harmonics)]
    tot = sum(w[3] for w in waves)

    def f(x, y):
        return sum(a * math.sin(math.tau * (kx * x + ky * y) / T + ph) for kx, ky, ph, a in waves) / tot
    return f


_ORTAK = _alan(9001, 5)     # one field shared by every earth tile: seams match


def dirt(t, seed, y0=0, rim=None):
    """v3.6 earth, drawn like a sprite artist would: clumps of packed soil
    lit from the upper left (a light rim on top, a dark one underneath),
    a few dithered speckles, rounded stones with a highlight and a contact
    shadow, thin roots. The clump field is shared at the cell's edges, so
    neighbouring earth tiles join without seams. rim: 'l'/'r' darkens a
    cliff side."""
    rnd = random.Random(seed)
    own = _alan(seed * 7 + 3, 4)

    def kesek(x, y):
        bx = min(x, T - 1 - x, y, T - 1 - y)
        w = max(0.0, min(1.0, (bx - 1) / 3.0))          # own detail only inside
        return _ORTAK(x, y) * 0.75 + own(x, y) * 0.55 * w

    inn = {}
    for y in range(y0, T):
        for x in range(T):
            inn[x, y] = kesek(x, y) > 0.18
    for y in range(y0, T):
        for x in range(T):
            b = BAYER4[y % 4][x % 4] / 16.0
            v = kesek(x, y)
            if inn[x, y]:
                up = inn.get((x, (y - 1) % T), True) if y - 1 >= y0 else True
                lf = inn.get(((x - 1) % T, y), True)
                dn = inn.get((x, (y + 1) % T), True) if y + 1 < T else True
                if not up or (not lf and b < 0.5):
                    c = C['d0']                              # lit rim of a clump
                elif not dn:
                    c = C['d3']                              # its shadow side
                else:
                    c = C['d1']
            else:
                c = C['d2'] if v < -0.35 + b * 0.25 else C['d1']
                if v < -0.62:
                    c = C['d3']
            t.set(x, y, c)
    # speckles (sparse, ordered)
    for y in range(y0, T):
        for x in range(T):
            q = rnd.random()
            if q < 0.035:
                t.set(x, y, C['d0'])
            elif q < 0.07:
                t.set(x, y, C['d3'])
    # stones: rounded, lit top-left, darker bottom-right, contact shadow
    for _ in range(rnd.randint(1, 2)):
        w, h = rnd.randint(2, 4), rnd.randint(2, 3)
        sx, sy = rnd.randint(2, T - 2 - w), rnd.randint(max(y0 + 2, 2), T - 2 - h)
        for y in range(sy, sy + h):
            for x in range(sx, sx + w):
                corner = (x in (sx, sx + w - 1)) and (y in (sy, sy + h - 1)) and w > 2
                if corner and not (x == sx and y == sy):
                    continue
                if y == sy and x < sx + w - 1:
                    c = C['s0'] if x == sx + (1 if w > 2 else 0) else C['s1']
                elif x == sx + w - 1 or y == sy + h - 1:
                    c = C['s3']
                else:
                    c = C['s2'] if (x + y) % 2 else C['s1']
                t.set(x, y, c)
        for x in range(sx, sx + w):
            t.set(x, sy + h, C['d4'] if x > sx else C['d3'])
        t.set(sx + w, sy + h - 1, C['d3'])
    # a thin root now and then
    if rnd.random() < 0.4:
        x, y = rnd.randint(2, 13), max(y0 + 1, rnd.randint(1, 6))
        for _ in range(rnd.randint(3, 6)):
            if y >= T:
                break
            t.set(x, y, C['d3'])
            y += 1
            x = max(0, min(T - 1, x + rnd.choice((-1, 0, 0, 1))))
    if rim == 'l':
        for y in range(y0, T):
            t.set(0, y, C['d4'])
            t.set(1, y, C['d3'])
            if (y + rnd.randint(0, 1)) % 3 == 0:
                t.set(2, y, C['d3'])
            if y % 4 == 1:
                t.set(1, y, C['d2'])
    if rim == 'r':
        for y in range(y0, T):
            t.set(T - 1, y, C['d4'])
            t.set(T - 2, y, C['d3'])
            if (y + rnd.randint(0, 1)) % 3 == 0:
                t.set(T - 3, y, C['d3'])


def grass_line(t, ys, seed, tufts=True):
    """Grass band whose top follows ys[x] (may be fractional / outside the
    tile). v3.6: blades in three tones, a sheen on the lit top, dark blade
    strokes inside the mat, flowers, roots, and the shadow the mat throws
    on the earth under it."""
    rnd = random.Random(seed)
    for x in range(T):
        top = math.floor(ys[x])
        for y in range(top, top + 4):
            d = y - top
            c = C['g0'] if d == 0 else C['g1'] if d == 1 else C['g2'] if d == 2 else C['g3']
            if d == 1 and (x + top) % 3 == 0:
                c = C['g0']                                  # sheen
            if d == 2 and rnd.random() < 0.3:
                c = C['g3']                                  # a blade's dark side
            if d == 3 and rnd.random() < 0.4:
                continue
            t.set(x, y, c)
        # the mat's shadow on the earth
        for k, yy in enumerate((top + 4, top + 5)):
            if 0 <= yy < T and t.px[x, yy][3] and (k == 0 or (x + yy) % 2 == 0):
                r_, g_, b_, _ = t.px[x, yy]
                t.set(x, yy, (int(r_ * 0.62), int(g_ * 0.6), int(b_ * 0.68)))
        if tufts and rnd.random() < 0.5:
            h = rnd.randint(1, 3)
            for y in range(top - h, top):
                t.set(x, y, C['g0'] if y == top - h else C['g1'])
            if h >= 2 and x + 1 < T and rnd.random() < 0.4:   # a leaning blade
                t.set(x + 1, top - h + 1, C['g2'])
            if rnd.random() < 0.07:                            # a flower
                t.set(x, top - h - 1, rnd.choice([C['y0'], C['p0'], (255, 255, 255)]))
                t.set(x, top - h, C['f1'])
        # hanging roots under the band
        if rnd.random() < 0.2:
            t.set(x, top + 4, C['g3'])
            if rnd.random() < 0.5:
                t.set(x, top + 5, C['d3'])


def ground_below(t, ys, seed, rim=None):
    rnd = random.Random(seed)
    tmp = Tile()
    dirt(tmp, seed, 0, rim)
    for x in range(T):
        for y in range(max(0, math.floor(ys[x]) + 2), T):
            t.px[x, y] = tmp.px[x, y]


# ------------------------------------------------------------ tile makers -
def grass_top(seed, rim=None):
    t = Tile()
    ys = [SURF] * T
    ground_below(t, ys, seed, rim)
    grass_line(t, ys, seed + 1)
    if rim == 'l':   # grass curls over the cliff edge
        for y in range(SURF, SURF + 7):
            t.set(0, y, C['g2'] if y < SURF + 5 else C['g3'])
            if y < SURF + 4:
                t.set(1, y, C['g1'])
    if rim == 'r':
        for y in range(SURF, SURF + 7):
            t.set(T - 1, y, C['g2'] if y < SURF + 5 else C['g3'])
            if y < SURF + 4:
                t.set(T - 2, y, C['g1'])
    return t


def dirt_tile(seed, rim=None):
    t = Tile()
    dirt(t, seed, 0, rim)
    return t


def slope_tile(line, seed):
    """line(x) -> visual surface row (float) for this cell."""
    t = Tile()
    ys = [line(x) for x in range(T)]
    ground_below(t, ys, seed)
    grass_line(t, ys, seed + 1, tufts=True)
    return t


def cap_tile(line_below, seed):
    """Grass/tufts that poke into the empty cell above a steep slope piece."""
    t = Tile()
    ys = [line_below(x) + T for x in range(T)]   # same line seen from the cell above
    grass_line(t, ys, seed, tufts=True)
    return t


def water_top(frame):
    t = Tile()
    for y in range(T):
        for x in range(T):
            c = C['w2'] if y < 6 else C['w3']
            if y >= 12:
                c = C['w4'] if (x + y) % 3 == 0 else C['w3']
            t.set(x, y, c)
    for x in range(T):
        wave = math.sin((x + frame * 4) * math.pi / 8)
        top = 0 if wave > 0.3 else 1
        for y in range(top):
            t.px[x, y] = (0, 0, 0, 0)
        t.set(x, top, C['w0'] if wave > 0.7 else C['w1'])
        t.set(x, top + 1, C['w1'])
        if (x * 7 + frame * 5) % 16 < 3:
            t.set(x, 4 + (x + frame) % 3, C['w1'])
    return t


def water_deep(seed):
    rnd = random.Random(seed)
    t = Tile()
    for y in range(T):
        for x in range(T):
            t.set(x, y, C['w4'] if rnd.random() < 0.25 else C['w3'])
    return t


def bridge(part):
    """Steel bridge deck (floating platform, code 1). part: l, m, r."""
    t = Tile()
    for x in range(T):
        t.set(x, SURF, C['m0'])
        t.set(x, SURF + 1, C['m1'])
        t.set(x, SURF + 2, C['m2'])
        t.set(x, SURF + 3, C['m3'])
        t.set(x, SURF + 4, C['k'])
    # truss below the deck
    for x in range(T):
        y = SURF + 5 + (abs((x % 8) - 4) if part != 'x' else 0)
        if y < T:
            t.set(x, y, C['m3'])
            t.set(x, y + 1 if y + 1 < T else y, C['m4'])
    for x in range(0, T, 4):
        t.set(x + 1, SURF + 2, C['m3'])   # rivets
    if part == 'l':
        for y in range(SURF, T):
            t.set(0, y, C['m4'])
            t.set(1, y, C['m2'])
        t.fill(C['y0'], 2, SURF + 1, 4, SURF + 2)
    if part == 'r':
        for y in range(SURF, T):
            t.set(T - 1, y, C['m4'])
            t.set(T - 2, y, C['m2'])
        t.fill(C['y0'], T - 5, SURF + 1, T - 3, SURF + 2)
    return t


def ledge(part, seed):
    """Floating rock ledge (code 1)."""
    rnd = random.Random(seed)
    t = Tile()
    for x in range(T):
        depth = 5 + rnd.randint(0, 3)
        if part == 'l':
            depth = min(depth, 2 + x)
        if part == 'r':
            depth = min(depth, 2 + (T - 1 - x))
        for y in range(SURF + 2, SURF + 2 + depth):
            v = rnd.random()
            t.set(x, y, C['s1'] if v < 0.5 else C['s2'] if v < 0.85 else C['s0'])
        t.set(x, SURF + 2 + depth, C['s3'])
    ys = [SURF] * T
    grass_line(t, ys, seed + 3)
    if part == 'l':
        for y in range(0, SURF + 4):
            for x in range(0, 2):
                t.px[x, y] = (0, 0, 0, 0)
    if part == 'r':
        for y in range(0, SURF + 4):
            for x in range(T - 2, T):
                t.px[x, y] = (0, 0, 0, 0)
    return t


def metal_top(seed, rim=None):
    t = Tile()
    t.fill(C['m3'], 0, SURF, T - 1, T - 1)
    for x in range(T):
        t.set(x, SURF, C['m0'])
        t.set(x, SURF + 1, C['m1'])
        t.set(x, SURF + 2, C['m2'])
        t.set(x, T - 1, C['m4'])
    # hazard stripe band
    for x in range(T):
        for y in range(SURF + 4, SURF + 7):
            t.set(x, y, C['y0'] if ((x + y) // 2) % 2 == 0 else C['k'])
    t.set(3, T - 4, C['m1'])
    t.set(12, T - 4, C['m1'])
    if rim == 'l':
        for y in range(SURF, T):
            t.set(0, y, C['m4'])
            t.set(1, y, C['m2'])
    if rim == 'r':
        for y in range(SURF, T):
            t.set(T - 1, y, C['m4'])
            t.set(T - 2, y, C['m2'])
    return t


def metal_block(seed, rim=None):
    t = Tile()
    t.fill(C['m3'])
    for i in range(T):
        t.set(i, 0, C['m2'])
        t.set(0, i, C['m2'])
        t.set(i, T - 1, C['m5'])
        t.set(T - 1, i, C['m5'])
    for (x, y) in ((2, 2), (13, 2), (2, 13), (13, 13)):
        t.set(x, y, C['m1'])
        t.set(x + 1, y + 1, C['m4'])
    t.fill(C['m4'], 5, 6, 10, 9)
    t.fill(C['m2'], 5, 6, 10, 6)
    return t


def bg_wall(kind, seed):
    """Background base walls (code 0): dark, lower contrast than the floor."""
    rnd = random.Random(seed)
    t = Tile()
    t.fill(C['m4'])
    for i in range(T):
        t.set(i, 0, C['m3'])
        t.set(i, T - 1, C['m5'])
    for y in (5, 10):
        for x in range(T):
            if x % 8 != 7:
                t.set(x, y, C['m5'])
    if kind == 'window':
        t.fill(C['m5'], 3, 3, 12, 9)
        t.fill(C['l1'], 4, 4, 11, 8)
        t.fill(C['l0'], 4, 4, 6, 5)
        for x in range(4, 12, 3):
            for y in range(4, 9):
                t.set(x, y, C['m5'])
    if kind == 'vent':
        for y in range(3, 12, 2):
            for x in range(3, 13):
                t.set(x, y, C['m5'])
    if kind == 'stripe':
        for x in range(T):
            for y in range(6, 10):
                t.set(x, y, C['y1'] if ((x + y) // 2) % 2 == 0 else C['m5'])
    if kind == 'top':   # wall top edge (parapet)
        for x in range(T):
            t.set(x, 0, C['m1'])
            t.set(x, 1, C['m2'])
            t.set(x, 2, C['m3'])
            for y in range(0, 3):
                pass
        for x in range(0, T, 8):
            for y in range(0, 4):
                t.set(x, y, C['m5'])
    if kind == 'pipe':
        for x in range(T):
            t.set(x, 6, C['m1'])
            t.set(x, 7, C['m2'])
            t.set(x, 8, C['m3'])
            t.set(x, 9, C['m5'])
        t.fill(C['m2'], 6, 5, 8, 10)
    return t


def door(part):
    """2x3 blast door on the background wall: tl, tr, ml, mr, bl, br."""
    t = Tile()
    t.fill(C['m4'])
    col = part[1]
    row = part[0]
    for y in range(T):
        for x in range(T):
            gx = x + (0 if col == 'l' else T)
            gy = y + {'t': 0, 'm': T, 'b': 2 * T}[row]
            if 3 <= gx <= 28 and 4 <= gy:
                c = C['m3']
                if gx in (3, 28) or gy == 4:
                    c = C['m1']
                elif gx == 15 or gx == 16:
                    c = C['m5']
                elif (gy - 6) % 6 == 0:
                    c = C['m4']
                if 8 <= gy <= 11 and (gx in range(6, 13) or gx in range(19, 26)):
                    c = C['r1'] if gy in (8, 11) else C['r0']
                t.set(x, y, c)
            if gy in (1, 2) and 10 <= gx <= 21:
                t.set(x, y, C['y0'] if (gx // 2) % 2 == 0 else C['k'])
    return t


def crate(part):
    """2x2 wooden crate, solid. Top cells start at the surface row; the crate
    is 32 px tall, so its last 6 rows go into an extra tile (part 'xl' /
    'xr') drawn over the open top of the floor cell below - the crate then
    stands on the floor's surface instead of on the cell edge (v1.4.1)."""
    t = Tile()
    col, row = part[1], part[0]
    bot = SURF + 31
    for y in range(T):
        for x in range(T):
            gx = x + (0 if col == 'l' else T)
            gy = y + {'t': 0, 'b': T, 'x': 2 * T}[row]
            if gy < SURF or gy > bot:
                continue
            edge = gx in (0, 31) or gy in (SURF, bot)
            plank = (gy - SURF) % 6 == 5
            cross = abs((gx - 2) - (gy - SURF - 2) * 28 / 27) < 1.2 or \
                abs((29 - gx) - (gy - SURF - 2) * 28 / 27) < 1.2
            c = C['b1']
            if plank:
                c = C['b2']
            if cross and 3 <= gx <= 28 and SURF + 3 <= gy <= bot - 3:
                c = C['b0']
            if edge:
                c = C['b3'] if gy == bot or gx == 31 else C['b2']
            if gx in (1, 30) or gy in (SURF + 1, bot - 1):
                c = C['b2'] if not edge else c
            t.set(x, y, c)
    return t


# ------------------------------------------------------- decoration tiles -
# These sit in the "Dekor" layer which is drawn 6 px lower, so a drawing
# whose bottom is the tile's last row stands on the surface below it.
def bush(seed, wide=0):
    rnd = random.Random(seed)
    t = Tile()
    cx = 8
    for y in range(T):
        for x in range(T):
            dx = (x - cx) / (7.5 if wide else 6.0)
            dy = (y - 15) / 9.0
            r = dx * dx + dy * dy
            n = rnd.uniform(-0.15, 0.15)
            if r + n < 1.0 and y <= 15:
                c = C['f0'] if (r < 0.35 and y < 11) else C['f1'] if r < 0.75 else C['f2']
                if rnd.random() < 0.12:
                    c = C['g0'] if r < 0.5 else C['f1']
                t.set(x, y, c)
    if seed % 3 == 0:   # a few flowers
        for _ in range(3):
            x, y = rnd.randint(3, 12), rnd.randint(8, 13)
            if t.get(x, y)[3]:
                t.set(x, y, C['p0'])
    return t


def rock(seed):
    rnd = random.Random(seed)
    t = Tile()
    for y in range(6, T):
        for x in range(1, 15):
            dx = (x - 7.5) / 7
            dy = (y - 15) / 9
            if dx * dx + dy * dy < 1 + rnd.uniform(-0.1, 0.1):
                c = C['s1'] if (x < 8 and y < 12) else C['s2']
                if x + (y - 6) < 8:
                    c = C['s0']
                t.set(x, y, c)
    for x in range(T):
        for y in range(T):
            if t.get(x, y)[3] and (y == T - 1 or not t.get(x, min(y + 1, T - 1))[3]):
                t.set(x, y, C['s3'])
    return t


def sign_post(part):
    t = Tile()
    if part == 'top':
        t.fill(C['b2'], 1, 3, 14, 12)
        t.fill(C['b1'], 2, 4, 13, 11)
        t.fill(C['y0'], 4, 6, 11, 9)       # arrow pointing right
        for i in range(4):
            t.set(11 + i, 7, C['y0'])
            t.set(11 + i, 8, C['y0'])
        t.fill(C['b1'], 4, 6, 6, 9)
        t.fill(C['y0'], 5, 7, 12, 8)
        t.fill(C['b3'], 7, 13, 8, 15)
    else:
        t.fill(C['b2'], 7, 0, 8, 15)
        t.fill(C['b3'], 8, 0, 8, 15)
    return t


def lamp(part):
    t = Tile()
    if part == 'top':
        t.fill(C['m3'], 4, 6, 11, 8)
        t.fill(C['l0'], 5, 9, 10, 10)
        t.fill(C['m2'], 7, 11, 8, 15)
        t.set(6, 9, C['w0'])
    else:
        t.fill(C['m2'], 7, 0, 8, 12)
        t.fill(C['m3'], 5, 13, 10, 15)
    return t


def fence(seed):
    t = Tile()
    for x in (1, 14):
        t.fill(C['m2'], x, 3, x, 15)
        t.set(x, 3, C['m0'])
    for y in (5, 10):
        for x in range(T):
            t.set(x, y, C['m1'])
    for x in range(T):     # barbed wire on top
        if x % 3 == 0:
            t.set(x, 2, C['m1'])
            t.set(x, 1, C['m3'])
    return t


def barrel(part):
    t = Tile()
    for y in range(4, T):
        for x in range(3, 13):
            c = C['r1'] if x < 10 else hexc('701828')
            if x in (3, 4):
                c = C['r0']
            if y in (6, 11):
                c = C['m2']
            t.set(x, y, c)
    t.fill(C['m3'], 3, 4, 12, 4)
    t.fill(C['y0'], 6, 8, 8, 9)
    return t


def tree(part, seed):
    """Two-tile pine tree for the foreground decor."""
    rnd = random.Random(seed)
    t = Tile()
    if part == 'bot':
        t.fill(C['b2'], 7, 8, 8, 15)
        t.fill(C['b3'], 8, 8, 8, 15)
        for y in range(0, 10):
            w = 6 - y // 3 + (y % 3)
            w = 2 + (y + 6) // 2
            for x in range(8 - w, 8 + w):
                if 0 <= x < T:
                    t.set(x, y, C['f2'] if x > 8 + w // 3 else C['f1'])
    else:
        for y in range(2, T):
            w = 1 + (y - 2) // 2 + (1 if y % 4 > 1 else 0)
            for x in range(8 - w, 8 + w):
                if 0 <= x < T:
                    c = C['f0'] if x < 8 - w // 2 else C['f1']
                    if x > 8 + w // 3:
                        c = C['f2']
                    t.set(x, y, c)
        t.set(7, 1, C['f1'])
        t.set(8, 1, C['f1'])
    return t


# ------------------------------------------------------------------ list --
def rising_lines():
    # visual lines (surface - 3) of the incline pieces, see level.gd landing_y
    l8 = lambda x: 14 - x // 2    # code 8 (lower half), over code 7
    l6 = lambda x: 6 - x // 2     # code 6
    return l8, l6


def falling_lines():
    l11 = lambda x: 7 + x // 2    # code 11 (lower half), over code 10
    l9 = lambda x: -1 + x // 2    # code 9
    return l11, l9


def tiles():
    """[(name, Tile or [frames], code)] in atlas order."""
    l8, l6 = rising_lines()
    l11, l9 = falling_lines()
    out = []
    out += [('ot_a', grass_top(1), 2), ('ot_b', grass_top(2), 2), ('ot_c', grass_top(3), 2),
            ('ot_sol', grass_top(4, 'l'), 2), ('ot_sag', grass_top(5, 'r'), 2),
            ('toprak_a', dirt_tile(6), 2), ('toprak_b', dirt_tile(7), 2), ('toprak_c', dirt_tile(8), 2),
            ('toprak_sol', dirt_tile(9, 'l'), 2), ('toprak_sag', dirt_tile(10, 'r'), 2)]
    out += [('rampa_yukari_8', slope_tile(l8, 11), 8), ('rampa_yukari_6', slope_tile(l6, 12), 6),
            ('rampa_yukari_7', dirt_tile(13), 7), ('rampa_yukari_ust', cap_tile(l6, 14), 0),
            ('rampa_asagi_11', slope_tile(l11, 15), 11), ('rampa_asagi_9', slope_tile(l9, 16), 9),
            ('rampa_asagi_10', dirt_tile(17), 10), ('rampa_asagi_ust', cap_tile(l9, 18), 0)]
    out += [('kopru_sol', bridge('l'), 1), ('kopru', bridge('m'), 1), ('kopru_sag', bridge('r'), 1),
            ('kaya_sol', ledge('l', 21), 1), ('kaya', ledge('m', 22), 1), ('kaya_sag', ledge('r', 23), 1)]
    out += [('su', [water_top(i) for i in range(4)], 4), ('su_derin', water_deep(30), 2)]
    out += [('metal_ust', metal_top(40), 2), ('metal_ust_sol', metal_top(41, 'l'), 2),
            ('metal_ust_sag', metal_top(42, 'r'), 2), ('metal_blok', metal_block(43), 2)]
    out += [('sandik_us', crate('tl'), 2), ('sandik_ss', crate('tr'), 2),
            ('sandik_as', crate('bl'), 2), ('sandik_sa', crate('br'), 2)]
    out += [('duvar', bg_wall('plain', 50), 0), ('duvar_pencere', bg_wall('window', 51), 0),
            ('duvar_izgara', bg_wall('vent', 52), 0), ('duvar_serit', bg_wall('stripe', 53), 0),
            ('duvar_ust', bg_wall('top', 54), 0), ('duvar_boru', bg_wall('pipe', 55), 0)]
    out += [('kapi_' + p, door(p), 0) for p in ('tl', 'tr', 'ml', 'mr', 'bl', 'br')]
    out += [('cali_a', bush(60), 0), ('cali_b', bush(61, 1), 0), ('cali_c', bush(63), 0),
            ('tas', rock(62), 0), ('tabela_ust', sign_post('top'), 0), ('tabela_alt', sign_post('bot'), 0),
            ('lamba_ust', lamp('top'), 0), ('lamba_alt', lamp('bot'), 0), ('cit', fence(64), 0),
            ('varil', barrel(0), 0), ('cam_ust', tree('top', 65), 0), ('cam_alt', tree('bot', 66), 0)]
    # v1.4.1: the crate's bottom rows over the floor cell below it
    out += [('sandik_alt_sol', crate('xl'), 0), ('sandik_alt_sag', crate('xr'), 0)]
    return out


def build(out_png, out_json, items=None):
    items = items if items is not None else tiles()
    cells = []
    x = y = 0
    for name, t, code in items:
        frames = t if isinstance(t, list) else [t]
        if x + len(frames) > COLS:
            x = 0
            y += 1
        cells.append((name, x, y, code, frames))
        x += len(frames)
    rows = y + 1
    atlas = Image.new('RGBA', (COLS * T, rows * T), (0, 0, 0, 0))
    index = {}
    for name, cx, cy, code, frames in cells:
        for i, fr in enumerate(frames):
            atlas.paste(fr.im, ((cx + i) * T, cy * T))
        index[name] = {'x': cx, 'y': cy, 'col': code, 'frames': len(frames)}
    atlas.save(out_png)
    json.dump(index, open(out_json, 'w'), indent=1)
    return atlas, index


if __name__ == '__main__':
    import os
    here = os.path.dirname(os.path.abspath(__file__))
    a, idx = build(os.path.join(here, '../../assets/tiles.png'), os.path.join(here, '../../assets/tiles.json'))
    a.resize((a.size[0] * 4, a.size[1] * 4), Image.NEAREST).save(
        '/tmp/claude-0/-home-claude/8bde4b43-c482-52a6-8885-4cf5aa82d887/scratchpad/tiles.png')
    print(len(idx), a.size)
