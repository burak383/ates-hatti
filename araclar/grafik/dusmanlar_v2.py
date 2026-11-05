"""v2.0 (levels 5-10) enemy soldiers and flyers, from the "Sideview Sci-Fi"
collection by ansimuz (CC0, kaynak/v2/sideview/) and the "Space Shooter"
pack (CC0, kaynak/v2/uzay/):

  space-marine-*.png   the marine, recoloured for each front -> the enemy
                       sets "k" (Buzul Üssü, white parkas), "c" (Çöl
                       Rafinerisi, khaki), "o" (Bataklık, olive), "t" (Zırhlı
                       Tren, navy with red helmets), "u" (Yörünge, the
                       orange suits as drawn), "z" (Makine Çekirdeği, black
                       androids with red helmets): <set>_kos_0..10 (run),
                       <set>_XX_p frames for the soldier codes the enemy
                       scripts use, <set>_vurul, <set>_26_p (behind a barricade)
  alien-enemy-flying   the swamp wasp -> o_uc_0..7 / o_pike_0..7 (drones of
                       level 7)
  enemy1..5 (uzay)     the little red fighter -> u_uc / u_pike (level 9)
  the Reaperbot of level 3 (magma.py) recoloured -> k_, c_, t_, z_ uc / pike

    import dusmanlar_v2; dusmanlar_v2.frames() -> {key: (image, ox, oy)}
"""
import colorsys
import math
import os

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'kaynak', 'v2')

FOOT_DY = 15            # enemies stand with their bottom row at pos.y + 15
MARINE_OX = 17          # body centre in the 48 px cells
MARINE_FOOT = 47

# set -> (suit hue, saturation x, value x), (helmet hue, sat x, value x);
# None keeps the colours as drawn
SETLER = {
    'k': ((208, 0.18, 1.22), (205, 0.25, 1.0)),
    'c': ((38, 0.55, 1.0), (33, 0.55, 0.9)),
    'o': ((78, 0.62, 0.72), (70, 0.5, 0.78)),
    't': ((222, 0.42, 0.62), (46, 1.2, 0.95)),
    'u': None,
    'z': ((245, 0.12, 0.48), (356, 1.4, 0.9)),
    # v3.5, 2. aşama: soldiers taken over by the hive's spores - violet
    # suits, magenta helmets
    'x': ((282, 0.6, 0.62), (318, 1.3, 1.0)),
    # v4.0: level 3 (Proje Magma): black armour, a red visor
    'm': ((230, 0.15, 0.36), (2, 1.4, 1.0)),
}
# the barricade in front of the "B" sniper, per set: (fill, light, dark)
SIPER = {
    'k': ((214, 226, 238), (250, 252, 255), (120, 140, 168)),
    'c': ((176, 146, 98), (214, 186, 132), (110, 84, 52)),
    'o': ((84, 98, 58), (120, 136, 80), (44, 54, 32)),
    't': ((92, 96, 112), (140, 146, 160), (44, 46, 58)),
    'u': ((130, 120, 140), (180, 170, 190), (60, 52, 72)),
    'z': ((60, 30, 40), (200, 40, 60), (30, 12, 20)),
    'x': ((70, 40, 84), (150, 80, 170), (34, 18, 44)),
    'm': ((64, 58, 44), (128, 116, 82), (34, 30, 26)),
}
# Reaperbot recolours for the sets without a flyer of their own
UCAN_RENK = {'k': (200, 0.6, 1.1), 'c': (34, 0.9, 1.05), 't': (95, 0.3, 0.8), 'z': (352, 1.2, 0.9)}


def _img(*p):
    return Image.open(os.path.join(SRC, *p)).convert('RGBA')


def hsv_map(im, fn):
    im = im.copy()
    px = im.load()
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            r, g, b, a = px[x, y]
            if not a:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            out = fn(h * 360, s, v, x, y)
            if out is None:
                continue
            h, s, v = out
            rr, gg, bb = colorsys.hsv_to_rgb((h % 360) / 360, max(0, min(1, s)), max(0, min(1, v)))
            px[x, y] = (round(rr * 255), round(gg * 255), round(bb * 255), a)
    return im


def marine_renk(set_, flash_x=99):
    """Suit (saturated warm colours) and helmet (pale warm colours); the
    muzzle flash right of `flash_x` stays as drawn."""
    renk = SETLER[set_]

    def fn(h, s, v, x, y):
        if renk is None or (x >= flash_x and v > 0.9):
            return None
        warm = h < 36 or h >= 335
        if warm and s > 0.55:
            th, ts, tv = renk[0]
            return th, s * ts, v * tv
        if warm and s <= 0.55 and v > 0.34:
            th, ts, tv = renk[1]
            return th, min(0.9, (0.4 + s) * ts if ts > 1 else s * ts), v * tv
        return None
    return fn


def strip(name, w, n=None, h=None):
    im = _img('sideview', name)
    h = h or im.height
    n = n or im.width // w
    return [im.crop((i * w, 0, i * w + w, h)) for i in range(n)]


def barricade(top, set_):
    """Code 0x26: the soldier's head and gun over a barricade."""
    fill, light, dark = SIPER[set_]
    k = (22, 10, 31, 255)
    head = top.crop((0, 11, 52, 31))
    im = Image.new('RGBA', (52, 38), (0, 0, 0, 0))
    im.alpha_composite(head, (0, 0))
    d = ImageDraw.Draw(im)
    # three sacks / blocks
    for i, x in enumerate((1, 15, 29)):
        d.rounded_rectangle([x, 18 + (i % 2), x + 15, 37], radius=4, fill=fill + (255,), outline=k)
        d.line([x + 3, 20 + (i % 2), x + 12, 20 + (i % 2)], fill=light + (255,))
        d.line([x + 3, 35, x + 12, 35], fill=dark + (255,))
    return im, MARINE_OX, 37 - FOOT_DY


def soldier_set(set_):
    f = {}
    fn = marine_renk(set_)
    run = [hsv_map(im, fn) for im in strip('space-marine-run.png', 48)]
    shoot = [hsv_map(im, marine_renk(set_, 40)) for im in strip('space-marine-shoot.png', 64)]
    idle = [hsv_map(im, fn) for im in strip('space-marine-idle.png', 48)]
    die = [hsv_map(im, fn) for im in strip('space-marine-die.png', 80)]
    jump = [hsv_map(im, fn) for im in strip('space-marine-jump.png', 24)]
    oy = MARINE_FOOT - FOOT_DY

    def fr(im, ox=MARINE_OX, oy_=oy):
        return (im, ox, oy_)
    for i, im in enumerate(run):
        f['%s_kos_%d' % (set_, i)] = fr(im)
    aim = fr(shoot[0], 26)
    codes = {0x1b: fr(run[0]), 0x1c: fr(run[2]), 0x1d: fr(run[4]), 0x1e: fr(run[6]), 0x1f: fr(run[8]),
             0x20: (jump[min(3, len(jump) - 1)], 12, jump[0].height - 1 - FOOT_DY),
             0x23: aim, 0x24: aim, 0x25: aim, 0x27: fr(idle[0]), 0x28: aim}
    for code, v in codes.items():
        for p in range(4):
            f['%s_%02x_%d' % (set_, code, p)] = v
    bar = barricade(shoot[0], set_)
    for p in range(4):
        f['%s_26_%d' % (set_, p)] = bar
    f['%s_vurul' % set_] = (die[1], 52, 34 - FOOT_DY)
    f['%s_dur_0' % set_] = fr(idle[0])
    f['%s_dur_1' % set_] = fr(idle[2])
    f['%s_nisan' % set_] = aim
    return f


def flyers(magma_frames):
    f = {}
    # the swamp wasp (faces left as drawn)
    wasp = [_img('sideview', 'alien-enemy-flying%d.png' % i).transpose(Image.FLIP_LEFT_RIGHT) for i in range(1, 9)]
    for i, im in enumerate(wasp):
        f['o_uc_%d' % i] = (im, 44, 38)
        f['o_pike_%d' % i] = (im.rotate(-24, resample=Image.NEAREST, expand=False), 44, 38)
    # the red fighter (5 frames, faces left)
    ship = [_img('uzay', 'enemy%d.png' % i).transpose(Image.FLIP_LEFT_RIGHT) for i in range(1, 6)]
    for i in range(8):
        im = ship[[0, 1, 2, 3, 4, 3, 2, 1][i]]
        big = im.resize((im.width * 3 // 2, im.height * 3 // 2), Image.NEAREST)
        f['u_uc_%d' % i] = (big, big.width // 2, big.height // 2)
        f['u_pike_%d' % i] = (big.rotate(-30, resample=Image.NEAREST, expand=True),
                              big.width // 2 + 4, big.height // 2 + 4)
    # v3.5: the hive's eye-wasp (Dark Fantasy Platformer Bestiary, Redshrike /
    # Emcee Flesher, CC-BY 3.0) -> x_uc / x_pike, the drones of the 2nd stage
    ew = Image.open(os.path.join(HERE, 'kaynak', 'v35', 'yaratik',
                                 'redshrike-emceeflesher-eyewasp-alpha.png')).convert('RGBA')
    for i in range(8):
        k = [0, 1, 2, 3, 2, 1, 0, 1][i]
        im = ew.crop((k * 54, 0, k * 54 + 54, 36))
        f['x_uc_%d' % i] = (im, 27, 18)
        f['x_pike_%d' % i] = (im.rotate(-24, resample=Image.NEAREST, expand=False), 27, 18)
    for set_, (th, ts, tv) in UCAN_RENK.items():
        def fn(h, s, v, x, y, th=th, ts=ts, tv=tv):
            if s < 0.2 or v > 0.96:
                return None
            return th + (h % 40) * 0.2, s * ts, v * tv
        for i in range(8):
            for kind in ('uc', 'pike'):
                im, ox, oy = magma_frames['m_%s_%d' % (kind, i)]
                f['%s_%s_%d' % (set_, kind, i)] = (hsv_map(im, fn), ox, oy)
    return f


def frames():
    import magma
    f = {}
    for set_ in SETLER:
        if set_ != 'm':             # v4.0: magma.py adds the "m" set
            f.update(soldier_set(set_))
    f.update(flyers(magma.frames()))
    return f


if __name__ == '__main__':
    fr = frames()
    keys = []
    for s in SETLER:
        keys += ['%s_kos_0' % s, '%s_kos_5' % s, '%s_24_0' % s, '%s_26_0' % s, '%s_vurul' % s]
    keys2 = ['o_uc_0', 'o_pike_0', 'u_uc_0', 'u_pike_0', 'k_uc_0', 'c_uc_0', 't_uc_0', 'z_uc_0']
    cols = 10
    rows = (len(keys) + cols - 1) // cols + 1
    out = Image.new('RGBA', (cols * 64, rows * 70), (52, 60, 84, 255))
    d = ImageDraw.Draw(out)
    for i, k in enumerate(keys + keys2):
        im, ox, oy = fr[k]
        cx, cy = (i % cols) * 64 + 32, (i // cols) * 70 + 46
        out.alpha_composite(im, (cx - ox, cy - oy))
        d.line([cx - 20, cy + FOOT_DY, cx + 20, cy + FOOT_DY], fill=(255, 255, 0, 120))
    out.resize((out.width * 2, out.height * 2), Image.NEAREST).save(
        os.path.join(os.environ.get('TMPDIR', '/tmp'), 'dusmanlar_v2.png'))
    print(len(fr), 'frames')
