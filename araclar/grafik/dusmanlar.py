"""Enemy sprites: the robot troopers of the enemy army, their gear, the
weapon pods and items, bullets and explosions. All original drawings.
Keys are the sprite codes the game's enemy scripts use (base facing right)."""
import math
import random
from piksel import Part, Canvas, hexc, OUTLINE, outlined, recolor
from PIL import Image
import oyuncu

PAL = {
    'k': OUTLINE,
    'E': hexc('dcdce6'), 'e': hexc('9494aa'), 'D': hexc('55556e'), 'd': hexc('34344a'),
    'R': hexc('e2483e'), 'r': hexc('8e2232'), 'L': hexc('ff4a4a'), 'Y': hexc('fff070'),
    'P': hexc('b77ae6'), 'p': hexc('63329a'),
    'O': hexc('a6b84a'), 'o': hexc('5a6a26'),
    'h': hexc('d4dae6'), 'm': hexc('7c8496'), 'M': hexc('3e4454'),
    'f': hexc('fff6c0'), 'F': hexc('ffb030'), 'x': hexc('ff6a20'), 'X': hexc('c02810'),
    'W': hexc('ffffff'), 'w': hexc('b8c0d0'), 'g': hexc('5a463c'), 'G': hexc('30241e'),
    'b': hexc('6fd0ff'), 'B': hexc('2a70d0'), 's': hexc('ffe9a0'), 'S': hexc('d09020'),
    'c': hexc('48c870'), 'C': hexc('1e7a40'),
}
# robot legs reuse the player's leg drawings with these colours
LEG_PAL = dict(PAL)
LEG_PAL.update({'n': PAL['e'], 'N': PAL['D'], 'g': PAL['r'], 'G': PAL['d']})


def P(text, anchor=(0, 0), outline=True, pal=PAL):
    return Part(text, pal, anchor, outline)


# ------------------------------------------------------------ runner ------
RUNNER_TOP = """
...eeee....
..eEEEEe...
.eEEEEEEe..
.eEEdLLLLd.
.eEEdLYLLd.
..eEEEEEe..
...eDDDe...
..eRRRRRe..
.eRRRRRrRe.
eEdRRRRRrRE
eE.rRRRRrdE
.D.rRRRRr.D
...dDDDDd..
"""
RUNNER_JUMP_TOP = """
eE.eeee..Ee
eE.eEEEEeEe
.eeEEEEEEe.
.eEEdLLLLd.
.eEEdLYLLd.
..eEEEEEe..
...eDDDe...
..eRRRRRe..
.eRRRRRrRe.
.dRRRRRRrd.
..rRRRRRr..
..rRRRRRr..
...dDDDDd..
"""
TUCK = """
.eeee...
eeeeeee.
eeDDeeee
eD..DDee
eD...eee
Rr...rRR
rr....rr
"""


def runner(i):
    cv = Canvas()
    cv.put(P(oyuncu.RUN[i], pal=LEG_PAL), -6, 0)
    cv.put(P(RUNNER_TOP), -6, -13 + (1 if i in (1, 4) else 0))
    return cv


def runner_jump():
    cv = Canvas()
    cv.put(P(TUCK, pal=LEG_PAL), -4, 0)
    cv.put(P(RUNNER_JUMP_TOP), -6, -12)
    return cv


# ------------------------------------------------------------ sniper ------
SNIPER_TOP = """
...pppp....
..pPPPPp...
.pPPPPPPp..
.pPPdLLLLd.
.pPPdLYLLd.
..pPPPPPp..
...pDDDp...
..pDDDDDp..
.pDDDDDDDp.
.pDDDDDDdp.
.pDDDDDDdp.
..dDDDDDd..
...dDDDd...
"""
SNIPER_GUN = {
    0: ("""
........mh
.......mmh
......mmh.
.....Mmh..
....MMh...
...MMm....
..rMm.....
.rrk......
.rr.......
""", (0, -15)),
    1: ("""
......hhhhhhhh
rrkmmmmmmmmmmmm
rrMMMkMMMMMMk..
.rr..rr........
""", (-2, -8)),
    2: ("""
rrkhh.......
rrrmmhh.....
.rrMmmmhh...
...rkMmmmhh.
......MMmmh.
........MMm.
""", (-2, -8)),
}
SNIPER_LEGS = """
.eeeeee..
.eeeeeee.
.eeeDeee.
eeeD.eee.
eeD..Dee.
eeD...ee.
eeD...ee.
DeD...eeD
DDD...DeD
De....DeD
DD....DDD
rr.....rr
rrr....rrr
rrrr...rrrr
dddd...dddd
"""


def sniper(f):
    cv = Canvas()
    cv.put(P(SNIPER_LEGS), -6, 0)
    cv.put(P(SNIPER_TOP), -6, -13)
    g, (x, y) = SNIPER_GUN[f]
    cv.put(P(g), x, y + 3)
    return cv


# ------------------------------------------------------- grenade thrower --
HEAVY_TOP = """
....oooo.....
...oOOOOo....
..oOOOOOOo...
..oOOdLLLLd..
..oOOdLYLLd..
...oOOOOOo...
.ooooDDDoooo.
oOOOOOOOOOOOo
oOOdOOOOOdOOo
oOOdOOOOOdOOo
.ooddOOOddoo.
..oOOOOOOOo..
..ddDDDDDdd..
"""
HEAVY_ARM_HOLD = """
..oo..
.oOOo.
.oOOo.
..oOxX
...xXx
....X.
"""
HEAVY_ARM_UP = """
..Xx..
.xXxX.
..xX..
.oOo..
.oOo..
.oOo..
..oo..
"""
HEAVY_LEGS = """
.oooooooo.
.oOOOOOOo.
.oOOddOOo.
oOOd..dOOo
oOOd..dOOo
oOOd..dOOo
dOd....dOd
dDd....dDd
dDd....dDd
ddd....ddd
rrrr..rrrr
rrrrr.rrrrr
ddddd.ddddd
"""


def heavy(throwing):
    cv = Canvas()
    cv.put(P(HEAVY_LEGS), -6, 2)
    cv.put(P(HEAVY_TOP), -7, -11)
    if throwing:
        cv.put(P(HEAVY_ARM_UP), -9, -19)
    else:
        cv.put(P(HEAVY_ARM_HOLD), 3, -2)
    return cv


# -------------------------------------------------------- barricade gunner -
BARRICADE = """
......dDDDDDDDDDDDDDDDDd......
....dDeeeeeeeeeeeeeeeeeeDd....
...dDeEEEEEEEEEEEEEEEEEEeDd...
..dDeEeeeeeeeeeeeeeeeeeeEeDd..
.dDeEeDdddddddddddddddDeEeDd..
dDeEeDdRRRRRRRRRRRRRRRdDeEeDd.
DeEeDdRRrrrrrrrrrrrrrRRdDeEeD.
DeEeDdRrRRRRRRRRRRRRRrRdDeEeD.
DeEeDdRrRRRRRRRRRRRRRrRdDeEeD.
DeEeDdRRrrrrrrrrrrrrrRRdDeEeD.
DeEeDddRRRRRRRRRRRRRRRddDeEeD.
DeEeeDddddddddddddddddddeEeeD.
DDDDDDDDDDDDDDDDDDDDDDDDDDDDD.
"""
PEEK_HEAD = """
...eeee....
..eEEEEe...
.eEEEEEEe..
.eEEdLLLLd.
.eEEdLYLLd.
..eEEEEEe..
"""
PEEK_GUN = """
.....hhhhhh
rrkmmmmmmmmm
rrMMMkMMk...
"""


def barricade():
    cv = Canvas()
    cv.put(P(PEEK_HEAD), -5, -4)
    cv.put(P(PEEK_GUN), 1, 0)
    cv.put(P(BARRICADE), -15, 2)
    return cv


# ----------------------------------------------------------- flying pod ---
POD = """
.......dddddddd.......
....ddDeeeeeeeeDdd....
..dDeeEEEEEEEEEEeeDd..
.dDeEEEEdYYYYdEEEEeDd.
dDeEEEEdYYsYYYdEEEEeD.
dDeeeeeedYYYYdeeeeeeD.
.dDDDDDDDddddDDDDDDDd.
...dRd..........dRd...
....d............d....
"""
POD_FLAME = ["""
.xx.
xFFx
.xx.
""", """
.x..
xFFx
..x.
"""]


def pod(i):
    cv = Canvas()
    cv.put(P(POD), -11, -5)
    fl = P(POD_FLAME[i], outline=False)
    cv.put(fl, -9, 4)
    cv.put(fl, 6, 4)
    return cv


# ---------------------------------------------------------- weapon items --
# Hexagonal power-up badges. H hizli ates, Y yayilim, L lazer, A alev,
# T turbo (faster bullets), K kalkan (shield), * bomba (clears the screen).
LETTERS = {
    'H': ["X...X", "X...X", "XXXXX", "X...X", "X...X"],
    'Y': ["X...X", ".X.X.", "..X..", "..X..", "..X.."],
    'L': ["X....", "X....", "X....", "X....", "XXXXX"],
    'A': [".XXX.", "X...X", "XXXXX", "X...X", "X...X"],
    'T': ["XXXXX", "..X..", "..X..", "..X..", "..X.."],
    'K': ["X..X.", "X.X..", "XX...", "X.X..", "X..X."],
    '*': ["..X..", "XXXXX", ".XXX.", ".X.X.", "X...X"],
}
ITEM_ORDER = 'HYLATK*'   # weapon_item attrs 0..6
GEM_COLORS = [  # flashing: (light, mid, dark) per palette step
    (hexc('fff2a0'), hexc('ffc030'), hexc('a05a08')),
    (hexc('ffffff'), hexc('ffe070'), hexc('c07a10')),
    (hexc('fff2a0'), hexc('ffc030'), hexc('a05a08')),
    (hexc('ffd0a0'), hexc('ff8a30'), hexc('903010')),
]


def item(letter, step):
    light, mid, dark = GEM_COLORS[step]
    cv = Canvas()
    w, h = 15, 13
    x0, y0 = -7, -6
    for y in range(h):
        inset = abs(y - 6) // 2
        for x in range(inset, w - inset):
            edge = x in (inset, w - 1 - inset) or y in (0, h - 1)
            if edge:
                c = OUTLINE
            elif y == 1 or x == inset + 1:
                c = light
            elif y == h - 2 or x == w - 2 - inset:
                c = dark
            else:
                c = mid
            cv.pixel(x0 + x, y0 + y, c)
    for y, row in enumerate(LETTERS[letter]):
        for x, ch in enumerate(row):
            if ch == 'X':
                cv.pixel(-2 + x, -2 + y, hexc('3a1808'))
    return cv


# -------------------------------------------------------------- bullets ---
def disc(cv, cx, cy, r, color):
    for y in range(-r - 1, r + 2):
        for x in range(-r - 1, r + 2):
            if x * x + y * y <= r * r + r * 0.8:
                cv.pixel(cx + x, cy + y, color)


def bullet_player():
    cv = Canvas()
    disc(cv, 0, 0, 2, hexc('ffd860'))
    disc(cv, 0, 0, 1, hexc('ffffff'))
    return cv


def bullet_m():
    cv = Canvas()
    disc(cv, 0, 0, 3, hexc('ff9a30'))
    disc(cv, 0, 0, 2, hexc('ffe070'))
    disc(cv, 0, 0, 1, hexc('ffffff'))
    return cv


def bullet_s():
    cv = Canvas()
    disc(cv, 0, 0, 3, hexc('ff3a3a'))
    disc(cv, 0, 0, 2, hexc('ff9a9a'))
    disc(cv, -1, -1, 0, hexc('ffffff'))
    return cv


def bullet_f(step):
    cv = Canvas()
    rnd = random.Random(7 + step)
    disc(cv, 0, 0, 4, hexc('d02810'))
    disc(cv, 0, 0, 3, hexc('ff7a20'))
    disc(cv, 1, -1, 2, hexc('ffd040'))
    disc(cv, 1, -1, 0, hexc('ffffff'))
    for _ in range(3):
        cv.pixel(rnd.randint(-5, -3), rnd.randint(-3, 3), hexc('ff7a20'))
    return cv


ENEMY_BULLET = [  # palette cycling: red / orange / red / pink
    (hexc('ff3030'), hexc('ffd0d0')), (hexc('ff8a20'), hexc('fff0c0')),
    (hexc('ff3030'), hexc('ffd0d0')), (hexc('ff40a0'), hexc('ffe0f0'))]


def bullet_enemy(step):
    a, b = ENEMY_BULLET[step]
    cv = Canvas()
    disc(cv, 0, 0, 2, hexc('600810'))
    disc(cv, 0, 0, 2, a)
    disc(cv, 0, 0, 1, b)
    return cv


def bullet_silver(step):
    cv = Canvas()
    disc(cv, 0, 0, 3, hexc('303848'))
    disc(cv, 0, 0, 2, hexc('a0a8c0') if step & 1 else hexc('c8d0e0'))
    disc(cv, -1, -1, 0, hexc('ffffff'))
    return cv


def laser(angle):
    """A laser segment: 0 vertical, 1 diagonal up-right, 2 horizontal, 3 diagonal down-right."""
    cv = Canvas()
    dx, dy = [(0, 1), (1, -1), (1, 0), (1, 1)][angle]
    for t in range(-6, 7):
        x, y = t * dx, t * dy
        cv.pixel(x, y, hexc('ffffff'))
        for ox, oy in ((-dy, dx), (dy, -dx)):
            cv.pixel(x + ox, y + oy, hexc('ff4ac0') if abs(t) < 6 else hexc('a02080'))
    return cv


def spark():
    cv = Canvas()
    for (x, y) in [(0, -3), (0, 3), (-3, 0), (3, 0), (-2, -2), (2, 2), (2, -2), (-2, 2)]:
        cv.pixel(x, y, hexc('ffe080'))
    disc(cv, 0, 0, 1, hexc('ffffff'))
    return cv


def muzzle_flash():
    cv = Canvas()
    for r, c in ((5, hexc('ff8a20')), (3, hexc('ffe070')), (1, hexc('ffffff'))):
        for a in range(0, 360, 45):
            for t in range(r + 1):
                x = round(math.cos(math.radians(a)) * t)
                y = round(math.sin(math.radians(a)) * t)
                cv.pixel(x, y, c)
    disc(cv, 0, 0, 2, hexc('ffe070'))
    disc(cv, 0, 0, 1, hexc('ffffff'))
    return cv


# ----------------------------------------------------------- explosions ---
def blast(radius, seed, spiky, stage):
    """Procedural explosion: noisy layered fireball (circular) or a spiky burst."""
    rnd = random.Random(seed)
    cv = Canvas()
    cols = [hexc('7a1408'), hexc('d03010'), hexc('ff7a20'), hexc('ffd040'), hexc('fffbe0')]
    if stage >= 2:  # dissipating: darker and holed
        cols = [hexc('3a2a30'), hexc('7a1408'), hexc('c04010'), hexc('ff8a30'), hexc('ffd060')]
    spikes = [rnd.uniform(0.55, 1.0) for _ in range(12)]
    for y in range(-radius - 1, radius + 2):
        for x in range(-radius - 1, radius + 2):
            d = math.hypot(x, y)
            ang = (math.atan2(y, x) + math.pi) / (2 * math.pi) * 12
            i0 = int(ang) % 12
            fr = ang - int(ang)
            s = spikes[i0] * (1 - fr) + spikes[(i0 + 1) % 12] * fr
            lim = radius * (s if spiky else 0.85 + 0.15 * s)
            n = rnd.uniform(-0.8, 0.8)
            if d + n > lim:
                continue
            t = (d + n) / max(lim, 1)
            if stage >= 2 and rnd.random() < 0.18 * stage:
                continue
            idx = 4 if t < 0.25 else 3 if t < 0.5 else 2 if t < 0.75 else 1 if t < 0.92 else 0
            cv.pixel(x, y, cols[idx])
    return cv


# ------------------------------------------------------------- grenade ----
def grenade(step):
    cv = Canvas()
    disc(cv, 0, 0, 3, hexc('2a3020'))
    disc(cv, 0, 0, 2, hexc('6a7a40'))
    disc(cv, -1, -1, 0, hexc('b0c070'))
    a = math.radians(step * 45)
    x = round(math.cos(a) * 4)
    y = round(math.sin(a) * 4)
    cv.pixel(x, y, hexc('ffe070'))
    cv.pixel(round(math.cos(a) * 5), round(math.sin(a) * 5), hexc('ff8a20'))
    return cv


# ------------------------------------------------------------ turret ------
TURRET_BASE = """
..dDDDDDDDDDDDDd..
.dDeeeeeeeeeeeeDd.
dDeEEEEEEEEEEEEeDd
dDeEDDDDDDDDDDEeDd
dDeEDrrrrrrrrDEeDd
dDeeDDDDDDDDDDeeDd
dDDDDDDDDDDDDDDDDd
"""
TURRET_DOME = """
....dddddd....
..ddDeeeeeDd..
.dDeEEEEEEeDd.
dDeEEEdLLdEeDd
dDeEEdLYYLdeDd
dDeeEEdLLdeeDd
"""
BARREL = """
dMMMMMMMMMd
MmmmmmmmmmhM
dMMMMMMMMMd
"""


def turret(stage, aim=0):
    """Ground turret, standing on y +16. stage 0 closed hatch, 1-2 rising,
    3 open; aim 0 left, 1 up-left, 2 up, 3 up-right, 4 right."""
    cv = Canvas()
    rise = [0, 4, 8, 11][stage]
    if stage == 3:
        b = outlined(P(BARREL).image())
        ang = [180, 135, 90, 45, 0][aim]
        r = b.rotate(ang, expand=True, resample=Image.NEAREST)
        cx, cy = TURRET_PIVOT
        dx = math.cos(math.radians(ang)) * 9
        dy = -math.sin(math.radians(ang)) * 9
        cv.paste_image(r, round(cx + dx - r.size[0] / 2), round(cy + dy - r.size[1] / 2))
    if stage:
        cv.put(P(TURRET_DOME), -7, 9 - rise)
    cv.put(P(TURRET_BASE), -9, 8)
    return cv


TURRET_PIVOT = (0, 0)   # barrel pivot when open (bullets leave 14 px from it)


# ------------------------------------------------------------- drone ------
DRONE_BODY = """
...dDDDDd...
.dDeEEEEeDd.
dDeEEbbEEeDd
dDeEbBBbEeDd
.dDeEbbEeDd.
..dDDDDDDd..
...dMmmMd...
....dMMd....
"""
ROTOR = ["""
hhhhhh
""", """
.hh..
"""]


def drone(frame, tilt=0):
    """Attack drone: 0/1 hovering (rotor blur), tilt != 0 diving."""
    cv = Canvas()
    pal = dict(PAL)
    pal['b'] = hexc('4ad8ff')
    pal['B'] = hexc('1a70b0')
    body = outlined(Part(DRONE_BODY, pal, outline=False).image())
    if tilt:
        body = body.rotate(-20 * tilt, expand=True, resample=Image.NEAREST)
    cv.paste_image(body, -body.size[0] // 2, -body.size[1] // 2 + 1)
    # rotor arms and blades
    for side in (-1, 1):
        ax = side * 9
        cv.pixel(side * 6, -3, PAL['D'])
        cv.pixel(side * 7, -4, PAL['D'])
        cv.pixel(ax, -5, PAL['D'])
        r = ROTOR[frame].strip().split('\n')[0]
        for i, ch in enumerate(r):
            if ch == 'h':
                cv.pixel(ax - len(r) // 2 + i, -6, hexc('d4dae6') if frame == 0 else hexc('8890a8'))
    return cv


def frames():
    """enemy sprite code -> list of 4 canvases (palette variants)."""
    f = {}

    def same(cv):
        return [cv, cv, cv, cv]

    f[0x02] = same(muzzle_flash())
    f[0x04] = same(spark())
    f[0x05] = same(bullet_player())
    f[0x06] = same(bullet_s())
    f[0x19] = same(bullet_m())
    f[0x1a] = [bullet_f(i) for i in range(4)]
    # 15 vertical, 16 horizontal, 17 diagonal up-right, 18 diagonal down-right
    for code, a in ((0x15, 0), (0x16, 2), (0x17, 1), (0x18, 3)):
        f[code] = same(laser(a))
    f[0x07] = [pod(i & 1) for i in range(4)]
    for i, letter in enumerate(ITEM_ORDER):
        f[0x08 + i] = [item(letter, s) for s in range(4)]
    for i, code in enumerate((0x0f, 0x10, 0x11)):
        f[code] = same(blast([9, 14, 16][i], 11 + i, True, i))
    for i, code in enumerate((0x12, 0x13, 0x14)):
        f[code] = same(blast([8, 12, 15][i], 21 + i, False, i))
    for i, code in enumerate((0x1b, 0x1c, 0x1d, 0x1e, 0x1f)):
        f[code] = same(runner(i))
    f[0x20] = same(runner_jump())
    for i, code in enumerate((0x23, 0x24, 0x25)):
        f[code] = same(sniper(i))
    f[0x26] = same(barricade())
    f[0x27] = same(heavy(False))
    f[0x28] = same(heavy(True))
    for i in range(8):
        f[0x29 + i] = same(grenade(7 - i))
    f[0x31] = [bullet_enemy(i) for i in range(4)]
    f[0x32] = [bullet_silver(i) for i in range(4)]
    for s in range(3):
        f[0x40 + s] = same(turret(s))
    for a in range(5):
        f[0x43 + a] = same(turret(3, a))
    # 50/51 drone hovering, 52 drone diving
    f[0x50] = same(drone(0))
    f[0x51] = same(drone(1))
    f[0x52] = same(drone(0, 1))
    return f


if __name__ == '__main__':
    from piksel import preview
    fr = frames()
    keys = sorted(fr)
    ims = []
    for k in keys:
        im = fr[k][1].im.copy()
        im.putpixel((32, 32), (255, 0, 255, 255))
        ims.append(im)
    preview(ims, scale=4, cols=10).save(
        '/tmp/claude-0/-home-claude/8bde4b43-c482-52a6-8885-4cf5aa82d887/scratchpad/dusman.png')
    print([hex(k) for k in keys])
