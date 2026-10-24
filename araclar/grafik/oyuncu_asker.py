"""The player's second and third look (v1.8): the red and the blue soldier
from the sheets the player added (kaynak/oyuncu_kirmizi.png, oyuncu_mavi.png:
frames in white boxes on a blue background, feet on the bottom edge of each
box, facing right). Chosen in AYARLAR > KARAKTER.

Keys (prefix pk = red, pm = blue; _0 normal, _1 the blink of the shield):
  <pre>_XX_p           every sprite code the game's Player uses (like p_XX_p)
  <pre>_kos_R_i_p      running, 6 frames: R = n (gun held), f (forward),
                      u (up-diagonal), y (up), d (down-diagonal), a (down)
  <pre>_kosa_R_i_p     the same while shooting (gun recoil)
  <pre>_zipla_A_p      in the air, aiming: A = f, u, y, d, a
  <pre>_ziplaa_A_p     the same while shooting
  (v1.9) <pre>_16_p / _17_p lying flat (the sheets only have a kneeling pose:
                      the helmet, shoulder pad and rifle are taken from it,
                      the body and legs are drawn in the sheet's colours)

    import oyuncu_asker; oyuncu_asker.frames() -> {key: (image, ox, oy)}
"""
import os

from PIL import Image, ImageDraw

from piksel import outlined

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'kaynak')
BG = (119, 136, 187)
WHITE = (255, 255, 255)
FOOT = 17           # the bottom pixel row is this far below the player's position

# box left x, bottom y of the sheet's frame boxes (boxes are 34 px wide)
STAND, DUCK, JUMP, HIT = (20, 112), (55, 112), (90, 112), (125, 112)
JUMP_AIM = {'u': (181, 112), 'y': (216, 112), 'd': (251, 112), 'a': (286, 112)}
STAND_AIM = {'u': (20, 177), 'y': (55, 177), 'd': (90, 177), 'a': (125, 177)}
DUCK_AIM = {'u': (181, 177), 'y': (216, 177), 'd': (251, 177), 'a': (286, 177)}
RUN_X = [19, 54, 89, 124, 159, 194]
RUN = {'n': ([20, 55, 90, 125, 160, 195], 253), 'f': (RUN_X, 326), 'u': (RUN_X, 390), 'y': (RUN_X, 448),
       'd': (RUN_X, 504), 'a': (RUN_X, 553)}
R_X = [412, 447, 482, 517, 552, 587]
R_STAND, R_DUCK, R_JUMP = (412, 122), (447, 122), (482, 122)
R_STAND_AIM = {'u': (412, 175), 'y': (447, 175), 'd': (482, 175), 'a': (517, 175)}
R_JUMP_AIM = {'u': (412, 274), 'y': (447, 274), 'd': (482, 274), 'a': (517, 274)}
R_RUN = {'f': (R_X, 328), 'u': (R_X, 383), 'y': (R_X, 439), 'd': (R_X, 495), 'a': (R_X, 553)}


class Sheet:
    def __init__(self, path):
        self.im = Image.open(path).convert('RGBA')
        self.px = self.im.load()
        self.w, self.h = self.im.size

    def frame(self, x0, y2):
        """The sprite in the box whose left edge is x0 and bottom edge y2:
        background and box lines made transparent, origin at the feet."""
        # find the box top: go up the left edge while it is white
        y0 = y2
        while y0 > 0 and self.px[x0, y0 - 1][:3] == WHITE:
            y0 -= 1
        im = Image.new('RGBA', (32, y2 - y0 - 1), (0, 0, 0, 0))
        out = im.load()
        for y in range(y0 + 1, y2):
            for x in range(x0 + 1, x0 + 33):
                c = self.px[x, y]
                if c[:3] == BG:
                    continue
                out[x - x0 - 1, y - y0 - 1] = c
        return im, 16, im.height - 1 - FOOT


def flash(im):
    """The shield blink: every colour lighter."""
    im = im.copy()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (min(255, r + 90), min(255, g + 90), min(255, b + 60), a)
    return im


def rot(fr, k):
    """Rotate a frame by k quarter turns around its middle (tumbling)."""
    im, ox, oy = fr
    r = im.rotate(-90 * k, expand=True)
    return r, r.width // 2, r.height // 2 + 2


def wet(fr, cut=10, ripple=0):
    """Waist deep in water: everything below the surface (origin +cut) gone,
    a ripple on top."""
    im, ox, oy = fr
    im = im.copy()
    px = im.load()
    for y in range(max(0, oy + cut), im.height):
        for x in range(im.width):
            px[x, y] = (0, 0, 0, 0)
    d = ImageDraw.Draw(im)
    y = oy + cut - 1
    if 0 <= y < im.height:
        for x in range(ox - 9, ox + 10):
            if 0 <= x < im.width and (x + ripple) % 4 != 0:
                d.point((x, y), fill=(220, 240, 255, 255))
    return im, ox, oy


# the sheet's colours (red look); the blue sheet swaps the three reds
K, DG, LG, WH = (34, 34, 51), (102, 102, 119), (170, 170, 187), (255, 255, 255)
R, DR, OR = (221, 51, 51), (153, 0, 0), (255, 136, 17)
BLUE = {R: (68, 68, 255), DR: (0, 0, 204), OR: (119, 119, 255)}


def prone(s, recoil, blue):
    """Lying flat, aiming forward (40x13, feet on the bottom row)."""
    duck = s.frame(*(R_DUCK if recoil else DUCK))[0]
    W, H = 40, 13
    c = (lambda col: BLUE.get(col, col)) if blue else (lambda col: col)
    body = Image.new('RGBA', (W - 2, H - 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(body)

    def r(x0, y0, x1, y1, col):
        d.rectangle([x0, y0, x1, y1], fill=c(col) + (255,))

    def p(x, y, col):
        d.point((x, y), fill=c(col) + (255,))
    # far leg with a grey knee plate, near leg lower with a white one
    r(3, 5, 12, 7, DR); r(4, 5, 11, 5, R)
    r(6, 5, 8, 6, DG); p(7, 5, LG)
    r(2, 7, 13, 9, R); r(3, 7, 12, 7, OR); r(2, 9, 13, 9, DR)
    r(7, 7, 9, 9, LG); r(7, 7, 9, 7, WH)
    # boots, toes down
    r(0, 5, 2, 7, DG); p(0, 5, LG); p(1, 5, LG)
    r(0, 8, 2, 10, LG); r(0, 10, 2, 10, DR); p(0, 8, WH)
    # hips and belt, the torso a little higher at the shoulders
    r(13, 5, 15, 9, DG); r(13, 5, 15, 5, LG)
    r(15, 4, 23, 10, R); r(16, 3, 23, 3, R)
    r(16, 4, 22, 5, OR); r(15, 9, 23, 10, DR); r(18, 6, 19, 7, DR); r(21, 7, 22, 8, DR)
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    im.alpha_composite(outlined(body, K), (0, 0))
    # helmet, shoulder pad and rifle from the kneeling frame
    im.alpha_composite(duck.crop((3, 6, 10, 11)), (19, 3))
    im.alpha_composite(duck.crop((8, 0, 19, 9)), (23, 0))
    im.alpha_composite(duck.crop((17, 11, 32, 16)), (25, 5))
    # origin: the muzzle ends 15 px in front, the feet row is FOOT below
    return im, 24, H - 1 - FOOT


def skin(path, blue=False):
    s = Sheet(path)
    f = {}

    def F(pos):
        return s.frame(*pos)

    run = {k: [s.frame(x, y) for x in xs] for k, (xs, y) in RUN.items()}
    rrun = {k: [s.frame(x, y) for x in xs] for k, (xs, y) in R_RUN.items()}
    for k, frames in run.items():
        for i, fr in enumerate(frames):
            f['kos_%s_%d' % (k, i)] = fr
    for k, frames in rrun.items():
        for i, fr in enumerate(frames):
            f['kosa_%s_%d' % (k, i)] = fr
    f['kosa_n_0'] = rrun['f'][0]
    for i in range(6):
        f['kosa_n_%d' % i] = rrun['f'][i]
    f['zipla_f'] = F(JUMP)
    f['ziplaa_f'] = F(R_JUMP)
    for a in 'uyda':
        f['zipla_' + a] = F(JUMP_AIM[a])
        f['ziplaa_' + a] = F(R_JUMP_AIM[a])
    # the classic sprite codes, so everything the game asks for exists
    stand, duck, hit = F(STAND), F(DUCK), F(HIT)
    for i, c in enumerate((0x01, 0x02, 0x03, 0x04, 0x05)):
        f['%02x' % c] = run['n'][[0, 1, 2, 3, 5][i]]
    for i, c in enumerate((0x06, 0x07, 0x08, 0x09, 0x0a)):
        f['%02x' % c] = rrun['f'][[0, 1, 2, 3, 5][i]]
    f['08'] = stand
    f['0b'] = F(R_STAND)
    for i, c in enumerate((0x0c, 0x0d, 0x0e, 0x0f, 0x10)):
        f['%02x' % c] = run['u'][[0, 1, 2, 3, 5][i]]
    for i, c in enumerate((0x11, 0x12, 0x13, 0x14, 0x15)):
        f['%02x' % c] = run['d'][[0, 1, 2, 3, 5][i]]
    f['16'] = prone(s, False, blue)
    f['17'] = prone(s, True, blue)
    f['18'] = F(STAND_AIM['y'])
    f['19'] = F(R_STAND_AIM['y'])
    for i in range(4):
        f['%02x' % (0x1a + i)] = F(JUMP)
        f['%02x' % (0x1e + i)] = rot(hit, i)
    lying = rot(hit, 1)
    f['22'] = (lying[0], lying[1], lying[0].height - 1 - FOOT)
    f['23'] = duck
    f['24'] = F(R_DUCK)
    f['25'] = wet(stand, 10, 0)
    f['26'] = wet(stand, 10, 2)
    f['27'] = wet(duck, 0, 0)
    f['28'] = wet(duck, 0, 2)
    f['29'] = wet(F(R_STAND), 10, 0)
    f['2a'] = wet(F(R_STAND_AIM['y']), 10, 1)
    f['2b'] = wet(F(R_STAND_AIM['u']), 10, 3)
    return f


def frames():
    out = {}
    for pre, file in (('pk', 'oyuncu_kirmizi.png'), ('pm', 'oyuncu_mavi.png')):
        for k, (im, ox, oy) in skin(os.path.join(SRC, file), pre == 'pm').items():
            out['%s_%s_0' % (pre, k)] = (im, ox, oy)
            out['%s_%s_1' % (pre, k)] = (flash(im), ox, oy)
    return out


if __name__ == '__main__':
    fr = frames()
    print(len(fr), 'frames')
    keys = ['pk_08_0', 'pk_0b_0', 'pk_16_0', 'pm_16_0', 'pk_17_0', 'pk_18_0', 'pk_zipla_f_0', 'pk_zipla_u_0', 'pk_zipla_y_0',
            'pk_zipla_d_0', 'pk_zipla_a_0', 'pk_1e_0', 'pk_22_0', 'pk_25_0'] + \
        ['pk_kos_n_%d_0' % i for i in range(6)] + ['pm_kos_u_%d_0' % i for i in range(6)]
    out = Image.new('RGBA', (len(keys) * 40, 80), (60, 70, 90, 255))
    d = ImageDraw.Draw(out)
    for i, k in enumerate(keys):
        im, ox, oy = fr[k]
        out.alpha_composite(im, (i * 40 + 20 - ox, 50 - oy))
        d.line([i * 40, 50 + 17, i * 40 + 39, 50 + 17], fill=(255, 255, 0, 120))
    out.resize((out.width * 2, out.height * 2), Image.NEAREST).save(
        os.path.join(os.environ.get('TMPDIR', '/tmp'), 'asker.png'))
