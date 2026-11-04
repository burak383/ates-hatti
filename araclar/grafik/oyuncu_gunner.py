"""v3.6: the new main look "KOMANDO" (prefix pg) from Master484's "Open
Gunner Hero Version 2" (CC-BY 3.0, kaynak/v36/gunner/OpenGunnerHeroVer2.png):
an armoured commando, 8-frame runs in every aim direction, a proper
prone pose, ladder climbing and shooting.

Same keys as oyuncu_asker.py (pk / pm), so the Player shows it without
changes, plus:
  pg_kos_R_i / pg_kosa_R_i   8 frames (the Player reads KOS_KARE)
  pg_merdiven_i              climbing a ladder, 4 frames
  pg_merdiven_ates           shooting from a ladder (facing right)

The pack's frames sit in white boxes on a violet background, facing right
in the first row / block, feet on the box's bottom edge.

    import oyuncu_gunner; oyuncu_gunner.frames() -> {key: (image, ox, oy)}
"""
import os

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'kaynak', 'v36', 'gunner', 'OpenGunnerHeroVer2.png')
BG = (77, 75, 118)
FOOT = 17           # the bottom pixel row is this far below the player's position

# box corners (x, y, x2, y2) from the sheet
STAND, DUCK, JUMP, HIT = (23, 142, 74, 193), (74, 142, 125, 193), (125, 142, 176, 193), (201, 142, 252, 193)
RUN = [(23 + 51 * i, 314, 74 + 51 * i, 365) for i in range(8)]
LADDER = [(478 + 51 * i, 288, 529 + 51 * i, 346) for i in range(4)]
LADDER_SHOOT = (478, 370, 546, 428)
GROUND = (24, 498, 95, 549)
# standing gun directions: top row up (diag, steep, straight), bottom down
S_UP = [(24, 675, 75, 733), (80, 675, 131, 733), (136, 675, 187, 733)]
S_DOWN = [(24, 738, 75, 796), (80, 738, 131, 796), (136, 738, 187, 796)]
# running gun directions, 8 frames each: left block = up, right block = down
R_ROW = {'u': 855, 'y': 924, 'd': 855, 'a': 924}
R_X0 = {'u': 24, 'y': 24, 'd': 453, 'a': 453}


class Sheet:
    def __init__(self):
        self.im = Image.open(SRC).convert('RGBA')

    def box(self, b):
        x, y, x2, y2 = b
        c = self.im.crop((x + 1, y + 1, x2, y2)).copy()
        px = c.load()
        for yy in range(c.height):
            for xx in range(c.width):
                if px[xx, yy][:3] == BG:
                    px[xx, yy] = (0, 0, 0, 0)
        return c

    def frame(self, b, ox=None):
        """(image, ox, oy): feet on the box's bottom row."""
        im = self.box(b)
        return im, (25 if ox is None else ox), im.height - 1 - FOOT


def run_box(row, i):
    x0 = R_X0[row]
    return (x0 + 51 * i, R_ROW[row], x0 + 51 * (i + 1), R_ROW[row] + 58)


def flash(im):
    im = im.copy()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (min(255, r + 90), min(255, g + 90), min(255, b + 60), a)
    return im


def recoil(fr, k=1):
    """Shooting: the whole body pushed back k pixels."""
    im, ox, oy = fr
    return im, ox + k, oy


def rot(fr, k):
    im, ox, oy = fr
    bb = im.getbbox()
    im = im.crop(bb)
    r = im.rotate(-90 * k, expand=True)
    return r, r.width // 2, r.height // 2 + 2


def wet(fr, cut=10, ripple=0):
    im, ox, oy = fr
    im = im.copy()
    px = im.load()
    for y in range(max(0, oy + cut), im.height):
        for x in range(im.width):
            px[x, y] = (0, 0, 0, 0)
    for x in range(ox - 11, ox + 12):
        y = oy + cut - 1
        if 0 <= x < im.width and 0 <= y < im.height and (x + ripple) % 4 != 0:
            px[x, y] = (220, 240, 255, 255)
    return im, ox, oy


def air(aim, legs, hip_aim, hip_legs):
    """In the air while aiming: the upper body of a standing aim frame on
    the tucked legs of the jump frame."""
    a, aox, aoy = aim
    l, lox, loy = legs
    top = a.crop((0, 0, a.width, hip_aim))
    bottom = l.crop((0, hip_legs, l.width, l.height))
    h = top.height + bottom.height
    im = Image.new('RGBA', (max(a.width, l.width), h), (0, 0, 0, 0))
    im.alpha_composite(top, (0, 0))
    im.alpha_composite(bottom, (aox - lox, top.height))
    return im, aox, h - 1 - FOOT


def skin():
    s = Sheet()
    f = {}
    F = s.frame
    run = {'n': [F(b) for b in RUN], 'f': [F(b) for b in RUN]}
    for k in 'uyda':
        run[k] = [F(run_box(k, i)) for i in range(8)]
    for k, frames in run.items():
        for i, fr in enumerate(frames):
            f['kos_%s_%d' % (k, i)] = fr
            f['kosa_%s_%d' % (k, i)] = recoil(fr)
    stand, duck, jump, hit = F(STAND), F(DUCK), F(JUMP), F(HIT)
    up = {'u': F(S_UP[0]), 'y': F(S_UP[2])}
    down = {'d': F(S_DOWN[0]), 'a': F(S_DOWN[2])}
    aims = dict(up, **down)
    # in the air: tucked legs under the aiming upper body
    f['zipla_f'] = jump
    f['ziplaa_f'] = recoil(jump)
    for a, fr in aims.items():
        # aiming down, the gun reaches below the hips: the standing frame
        c = air(fr, jump, 37, 33) if a in 'uy' else fr
        f['zipla_' + a] = c
        f['ziplaa_' + a] = recoil(c)
    # the classic sprite codes
    for i, c in enumerate((0x01, 0x02, 0x03, 0x04, 0x05)):
        f['%02x' % c] = run['n'][[0, 2, 4, 6, 7][i]]
    for i, c in enumerate((0x06, 0x07, 0x08, 0x09, 0x0a)):
        f['%02x' % c] = recoil(run['f'][[0, 2, 4, 6, 7][i]])
    f['08'] = stand
    f['0b'] = recoil(stand)
    for i, c in enumerate((0x0c, 0x0d, 0x0e, 0x0f, 0x10)):
        f['%02x' % c] = run['u'][[0, 2, 4, 6, 7][i]]
    for i, c in enumerate((0x11, 0x12, 0x13, 0x14, 0x15)):
        f['%02x' % c] = run['d'][[0, 2, 4, 6, 7][i]]
    g = s.box(GROUND)
    bb = g.getbbox()
    prone = (g, bb[2] - 1 - 15, g.height - 1 - FOOT)
    f['16'] = prone
    f['17'] = recoil(prone)
    f['18'] = up['y']
    f['19'] = recoil(up['y'])
    for i in range(4):
        f['%02x' % (0x1a + i)] = rot(duck, i)          # the somersault
        f['%02x' % (0x1e + i)] = rot(hit, i)
    lying = rot(hit, 1)
    f['22'] = (lying[0], lying[1], lying[0].height - 1 - FOOT)
    f['23'] = duck
    f['24'] = recoil(duck)
    f['25'] = wet(stand, 10, 0)
    f['26'] = wet(stand, 10, 2)
    f['27'] = wet(duck, 0, 0)
    f['28'] = wet(duck, 0, 2)
    f['29'] = wet(recoil(stand), 10, 0)
    f['2a'] = wet(up['y'], 10, 1)
    f['2b'] = wet(up['u'], 10, 3)
    for i, b in enumerate(LADDER):
        f['merdiven_%d' % i] = F(b)
    f['merdiven_ates'] = F(LADDER_SHOOT)
    return f


def frames():
    out = {}
    for k, (im, ox, oy) in skin().items():
        out['pg_%s_0' % k] = (im, ox, oy)
        out['pg_%s_1' % k] = (flash(im), ox, oy)
    return out


if __name__ == '__main__':
    from PIL import ImageDraw
    fr = frames()
    print(len(fr), 'frames')
    keys = ['08', '0b', '23', '16', '18', 'zipla_f', 'zipla_u', 'zipla_y', 'zipla_d', 'zipla_a', '1a', '1b', '1e',
            '22', '25', 'merdiven_0', 'merdiven_ates'] + ['kos_f_%d' % i for i in range(8)] + \
        ['kos_u_%d' % i for i in range(8)] + ['kos_a_%d' % i for i in range(8)]
    out = Image.new('RGBA', (len(keys) * 56, 90), (60, 70, 90, 255))
    d = ImageDraw.Draw(out)
    for i, k in enumerate(keys):
        im, ox, oy = fr['pg_%s_0' % k]
        out.alpha_composite(im, (i * 56 + 28 - ox, 55 - oy))
        d.line([i * 56, 55 + FOOT, i * 56 + 55, 55 + FOOT], fill=(255, 255, 0, 120))
        d.point((i * 56 + 28, 55), fill=(255, 0, 0, 255))
    out.resize((out.width * 2, out.height * 2), Image.NEAREST).save(
        os.path.join(os.environ.get('TMPDIR', '/tmp'), 'gunner.png'))
