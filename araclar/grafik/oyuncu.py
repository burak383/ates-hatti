"""The player character: an armoured trooper with a white helmet and an orange
visor. Frames are built from an upper-body drawing (helmet, torso, weapon)
and a legs drawing, each auto-outlined, composited around the origin that
the game uses as the player's position (feet stand 17 px below it)."""
from piksel import Part, Canvas, hexc, OUTLINE, outlined, recolor
from PIL import Image

PAL = {
    'k': OUTLINE,
    'W': hexc('f2f2f8'), 'w': hexc('b9bfd4'), 'v': hexc('767e98'),   # helmet
    'y': hexc('ffe08a'), 'o': hexc('ff8a1c'), 'O': hexc('b8500c'),   # visor
    'b': hexc('86e6ec'), 'c': hexc('2aa6b6'), 'C': hexc('17606e'),   # armour
    'n': hexc('34468a'), 'N': hexc('1d2650'),                        # trousers
    'g': hexc('5a463c'), 'G': hexc('30241e'),                        # boots
    'h': hexc('d4dae6'), 'm': hexc('7c8496'), 'M': hexc('3e4454'),   # gun
    'f': hexc('fff6c0'), 'F': hexc('ffb030'),                        # muzzle flash
    'z': hexc('1a1830'), 'Z': hexc('3a3a70'),                        # visor glass
}
# player 2 / invincibility colours: armour turns gold
ALT = {PAL['b']: hexc('fff0a0'), PAL['c']: hexc('e8b030'), PAL['C']: hexc('9a6410'),
       PAL['o']: hexc('ff3c3c'), PAL['y']: hexc('ffb0a0')}

# ---------------------------------------------------------------- heads ----
# 9 x 7, top-left placed at (x, y)
HEAD = """
..wWWWw...
.wWWWWWWw.
wWWWWWWWWw
wWWWWzzzzz
vwWWzZyooz
vvwwzzzzOz
.vvwwvmm..
"""
HEAD_UP = """
..wWWWzz..
.wWWWzZyo.
wWWWWzzoOz
wWWWWWzzzz
vwWWWWWvmm
vvwwwwvm..
.vvwwww...
"""

# --------------------------------------------------------------- torsos ----
# torso + backpack, 11 x 10, top-left at (-8, -8)
TORSO = """
...CCcccc..
MMMCccccbb.
MmMCcccbbb.
MmMCcccccc.
MmMCCccccc.
MmMCCccccC.
MMMCCcccC..
...CCccCC..
...nnnnnN..
...NnnnnN..
"""

# --------------------------------------------------------------- weapons ---
# rifle held level, gloves (g) on the grip; muzzle at x +13
GUN_FWD = """
....hhhhhhhhh.
ggkmmmmmmmmmmm
ggMMMkgMMMMk..
.gg..gg.......
"""
# rifle down-forward (diagonal), muzzle near (+10, +4)
GUN_DOWN = """
ggkhh.....
gggmmhh...
.ggMmmmhh.
..ggkMmmmh
....gg.Mmm
.......MMm
........Mm
"""
# rifle up-forward (diagonal), muzzle near (+9, -14)
GUN_UPD = """
.........mh
........mmh
.......mmh.
......mmh..
.....Mmh...
....gMmh...
...gMmh....
..gMmh.....
.ggMk......
gggk.......
.gg........
"""
# rifle straight up above the helmet, front arm raised along the visor
GUN_UP = """
..h..
.mh..
.mh..
.mh..
.mh..
.mh..
.mh..
.mh..
.mh..
.Mm..
gMmg.
gMMgc
.ggcc
...cc
...cc
...cc
...cc
...cc
...cc
..ccC
"""
# rifle lowered while running without shooting
GUN_REST = """
ggkhhh.......
gggMmmmhhh...
.gg.MMmmmmhh.
.........MMm.
"""

# ----------------------------------------------------------------- legs ----
# waist at the top row; 15 rows tall, boots on the last 3-4 rows
LEGS_STAND = """
.nnnnnn..
.nnnnnnn.
.nnnNnnn.
nnnN.nnn.
nnN..Nnn.
nnN...nn.
nnN...nn.
NnN...nnN
NNN...NnN
Nn....NnN
NN....NNN
gg.....gg
ggg....ggg
gggg...gggg
GGGG...GGGG
"""
RUN = [
"""
.nnnnnn....
.nnnnnnn...
..nnnNnnn..
..nnN.nnnn.
..nnN..Nnnn
.nnN....Nnn
.nnN.....nn
nnN......NnG
nN.......gGG
nN.......gg.
nN.......g..
gg..........
ggg.........
gggg........
GGGG........
""",
"""
..nnnnnn...
..nnnnnnn..
..nnNnnnn..
...nNnnnn..
...nNnnn...
...nnNnn...
...nnNnn...
...nnNNn...
...nNnNN...
...nN.ggg..
..nN..gggg.
..gg..GGGG.
.ggg.......
.gggG......
..GG.......
""",
"""
...nnnnnn..
...nnnnnnn.
...nnnnnnn.
....nnnNn..
....nnnNn..
....nnnNn..
....NnnNn..
....NnnNn..
....NnnNn..
.....nnNn..
.....NnNn..
.....NNNN..
.....gggg..
.....ggggg.
.....GGGGG.
""",
"""
..nnnnnn....
..nnnnnnn...
..nnnNnnnn..
..nnN..nnnn.
.nnN....Nnnn
nnN......Nnn
nnN.......nn
nN........nn
gG........nn
gg........Nn
gG........NN
G.........gg
..........gggg
..........GGGG
..............
""",
"""
..nnnnnn...
..nnnnnnn..
..nnnNnnn..
..nnnNnnn..
..nnnNnnn..
...nnNnnn..
...nnNNnn..
...nnN.nn..
...nN..Nng.
...nN...ggg
..nN....GGg
..gg.....G.
.ggg.......
.gggG......
..GG.......
""",
]
# crouch for diagonal-down / water etc.
LEGS_JUMPFALL = LEGS_STAND

# ------------------------------------------------------- whole-body frames --
PRONE = """
...................hhhhhhhh
..wWWWw.......CCkmmmmmmmmmmm
.wWWWWWW....CCCcMMkMMMMk....
wWWWWWyyyy.Ccccbbcc.........
vWWWWoooOkcccccccccMMMMM....
.vvwwwmmkCCcccccccCMmmmM....
nnnnnnnnnnnnnnnnnnnMMMMM....
NnnnnnnnnnnnnnnnnnnnnNggg...
.NNNNNNNNNNNNNNNNNNNNNGGG...
"""
# kneeling on an incline, rifle forward
KNEEL = """
..wWWWw.........
.wWWWWWW........
wWWWWWWWW.......
wWWWWyyyyk......
vwWWWoooOk......
vvwwwvmmk.......
.vvwwmm.........
MMMCCcccc..hhhhhhhh
MmMCccccbbkmmmmmmmmmmm
MmMCcccbbbkMMkMMMMk...
MmMCcccccc.CC.........
MMMCCccccC............
..CCccccC.............
..nnnnnnN.............
.nnnnnnnnnn...........
.nnnnNnnnnnn..........
nnnN....NNnn..........
nnN.......nn..........
Nng.......Nng.........
NNgggg....gggg........
GGGGGG....GGGGG.......
"""
# somersault ball: 4 rotations of this
BALL = """
....wWWw....
..wWWWWWWy..
.wWWWWWyooo.
.vwWWWWoooO.
CCcvwwwwmmnn
CCccbbccmnnn
CCccccccnnng
.CCcccCCnngg
..CCCCnnngG.
...gggnnn...
....GGG.....
"""
# knocked back by a hit; the tumble rotates this in 90 degree steps
HURT = """
......wWWWw...
.....wWWWWWWw.
....wWWWWWWWWw
....wWWWWzzzzz
....vwWWzZyooz
gg..vvwwzzzzOz
ggc..vvwwvmm..
.ccCCcccc.....
..CCcccbbC....
..CCccbbbcC...
...CCccccccgg.
....CCcccC.gg.
....nnnnnn....
...nnnnnnnn...
..nnnN..Nnnn..
.nnnN....Nnnn.
.gg.......nngg
ggG.......Nggg
GG.........GGG
"""
DEAD = """
.......................
..........Mmm..........
.....hmmmmMmMMCC...ggg.
vvwwWWW.CCccbbcccnnnnngG
vwWWWWWWCcccbbccnnnNnnnnG
.mOoyWWWCCcccccNnnnnNNgg.
..OooWWw.CCCCCCNNNNNNNN..
"""
# just the helmet top peeking out (submerged)
DIVE = """
..wWWWw..
.wWWWWWW.
wvwWWWwwv
"""
RIPPLE = """
..hhh....hhh..
hh...hhhh...hh
"""
RIPPLE2 = """
hhh....hhh....
...hhhh...hhhh
"""

FLASH_H = """
.f.
fFf
FfF
.f.
"""


def P(text, anchor=(0, 0), outline=True):
    return Part(text, PAL, anchor, outline)


def legs_part(i):
    if i == 'stand':
        return P(LEGS_STAND)
    return P(RUN[i])


def upper(cv, head, gun, bob=0, head_dx=0):
    """Torso + head + weapon. bob shifts the whole upper body down by 1."""
    cv.put(P(TORSO), -8, -8 + bob)
    cv.put(P(head), -4 + head_dx, -15 + bob)
    gx, gy, g = gun
    if g is not None:
        cv.put(P(g), gx, gy + bob)


GUNS = {
    'fwd': (-3, -5, GUN_FWD),
    'down': (-3, -3, GUN_DOWN),
    'upd': (-3, -14, GUN_UPD),
    'up': (1, -27, GUN_UP),
    'rest': (-3, -3, GUN_REST),
}

# legs x offset and torso bob for the 5 run poses + standing
LEG_POS = {'stand': (-5, 2, 0), 0: (-5, 2, 0), 1: (-5, 2, 1), 2: (-5, 2, 0), 3: (-5, 2, 0), 4: (-5, 2, 1)}


def body(legs, gun, head=HEAD, flash=False):
    cv = Canvas()
    lx, ly, bob = LEG_POS[legs]
    cv.put(legs_part(legs), lx, ly)
    upper(cv, head, GUNS[gun], bob)
    if flash:
        add_flash(cv, gun, bob)
    return cv


MUZZLE = {'fwd': (14, -4), 'down': (11, 4), 'upd': (10, -16), 'up': (2, -29)}


def add_flash(cv, gun, bob=0):
    mx, my = MUZZLE[gun]
    cv.put(P(FLASH_H, outline=False), mx, my - 1 + bob)


def frames():
    """sprite code -> Canvas (facing right), as the game's Player uses them."""
    f = {}
    run = [0, 1, 2, 3, 1, 4]  # 6-step cycle over the 5 drawn poses
    # 01-05: running, rifle lowered (01 also = falling off a ledge)
    for i, code in enumerate([0x01, 0x02, 0x03, 0x04, 0x05]):
        f[code] = body([0, 1, 2, 3, 4][i], 'rest')
    # 06-0a: running and shooting forward; 08 is also the standing pose
    for i, code in enumerate([0x06, 0x07, 0x08, 0x09, 0x0a]):
        f[code] = body([0, 1, 2, 3, 4][i], 'fwd')
    f[0x08] = body('stand', 'fwd')
    f[0x0b] = body('stand', 'fwd', flash=True)
    # 0c-10: running, aiming up-forward
    for i, code in enumerate([0x0c, 0x0d, 0x0e, 0x0f, 0x10]):
        f[code] = body([0, 1, 2, 3, 4][i], 'upd', head=HEAD_UP)
    # 11-15: running, aiming down-forward
    for i, code in enumerate([0x11, 0x12, 0x13, 0x14, 0x15]):
        f[code] = body([0, 1, 2, 3, 4][i], 'down')
    # 16/17 prone, 18/19 aim up standing
    cv = Canvas()
    cv.put(P(PRONE), -14, 8)
    f[0x16] = cv
    cv = Canvas()
    cv.put(P(PRONE), -14, 8)
    cv.put(P(FLASH_H, outline=False), 14, 9)
    f[0x17] = cv
    f[0x18] = body('stand', 'up', head=HEAD_UP)
    f[0x19] = body('stand', 'up', head=HEAD_UP, flash=True)
    # 1a-1d somersault
    ball = P(BALL).image()
    ball = outlined(ball)
    for i in range(4):
        cv = Canvas()
        r = ball.rotate(-90 * i, expand=True)
        cv.paste_image(r, -r.size[0] // 2, -r.size[1] // 2 + 2)
        f[0x1a + i] = cv
    # 1e-21 tumbling (hurt pose rotated), 22 lying on the back
    hurt = outlined(P(HURT).image())
    for i in range(4):
        cv = Canvas()
        r = hurt.rotate(90 * i, expand=True)
        cv.paste_image(r, -r.size[0] // 2, -r.size[1] // 2 + 1)
        f[0x1e + i] = cv
    cv = Canvas()
    cv.put(P(DEAD), -12, 10)
    f[0x22] = cv
    # 23/24 kneeling on an incline
    cv = Canvas()
    cv.put(P(KNEEL), -8, -4)
    f[0x23] = cv
    cv = Canvas()
    cv.put(P(KNEEL), -8, -4)
    cv.put(P(FLASH_H, outline=False), 14, 4)
    f[0x24] = cv
    # 25-2b water: standing waist deep, the surface is at y +10
    def wet(cv, ripple=RIPPLE):
        clear_below(cv, 10)
        cv.put(P(ripple, outline=False), -7, 9)
        return cv
    f[0x25] = wet(body('stand', 'rest'))
    f[0x26] = wet(body('stand', 'rest'), RIPPLE2)
    for code, rp in ((0x27, RIPPLE), (0x28, RIPPLE2)):
        cv = Canvas()
        cv.put(P(DIVE), -4, 7)
        f[code] = wet(cv, rp)
    f[0x29] = wet(body('stand', 'fwd', flash=True))
    f[0x2a] = wet(body('stand', 'up', head=HEAD_UP, flash=True))
    f[0x2b] = wet(body('stand', 'upd', head=HEAD_UP, flash=True))
    f[0x00] = None
    return f


def clear_below(cv, y):
    px = cv.im.load()
    for yy in range(cv.oy + y, cv.im.size[1]):
        for xx in range(cv.im.size[0]):
            px[xx, yy] = (0, 0, 0, 0)


def alt(im):
    return recolor(im, ALT)


if __name__ == '__main__':
    from piksel import preview
    fr = frames()
    keys = sorted(k for k in fr if fr[k] is not None)
    ims = []
    for k in keys:
        c = fr[k]
        im = c.im.copy()
        # origin marker + ground line (feet stand on y = +18)
        for x in range(64):
            if not im.getpixel((x, 32 + 18))[3]:
                im.putpixel((x, 32 + 18), (255, 255, 0, 120))
        im.putpixel((32, 32), (255, 0, 255, 255))
        ims.append(im)
    preview(ims, scale=5, cols=8).save('/tmp/claude-0/-home-claude/8bde4b43-c482-52a6-8885-4cf5aa82d887/scratchpad/oyuncu.png')
    print(len(ims), [hex(k) for k in keys])
