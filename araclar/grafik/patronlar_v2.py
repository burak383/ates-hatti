"""v2.0 boss and mid-boss strips (game/enemies/genel_patron.gd) made from the
"Sideview Sci-Fi" collection by ansimuz (CC0) and "Warped Vehicles" by
ansimuz (CC0), recoloured for each front:

  kar_mekanigi       mech-unit, white armour and ice-blue core   (level 5 mid)
  buzul_tanki        tank-unit, frost-white with blue glass      (level 5)
  iki_ayakli         bipedal-unit, desert camouflage             (level 6 mid)
  bataklik_yaratigi  alien walker, swamp green                   (level 7 mid)
  avci_gemisi        hover vehicle 1, gunmetal and red           (level 8 mid)
  savas_gemisi       spaceship-unit, as drawn                    (level 9 mid)
  son_muhafiz        mech-unit, black armour and a red core      (level 10 mid)

Each goes to ../../assets/v2/patron/<name>/ as strips of square frames side
by side (Idle, Walk, Attack, Death); the art faces right. Frame size and
the anchor are in PATRON (the game reads them from the boss scripts).

    python3 patronlar_v2.py
"""
import colorsys
import os

from PIL import Image, ImageDraw, ImageEnhance

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'kaynak', 'v2')
OUT = os.path.join(HERE, '..', '..', 'assets', 'v2', 'patron')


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
            out = fn(h * 360, s, v)
            if out is None:
                continue
            h, s, v = out
            rr, gg, bb = colorsys.hsv_to_rgb((h % 360) / 360, max(0, min(1, s)), max(0, min(1, v)))
            px[x, y] = (round(rr * 255), round(gg * 255), round(bb * 255), a)
    return im


def cut(im, w, n=None, flip=False):
    n = n or im.width // w
    out = [im.crop((i * w, 0, i * w + w, im.height)) for i in range(n)]
    if flip:
        out = [f.transpose(Image.FLIP_LEFT_RIGHT) for f in out]
    return out


def square(frames, kare, dy=None):
    """Frames pasted bottom-aligned (or at `dy`) into kare x kare cells."""
    out = []
    for f in frames:
        c = Image.new('RGBA', (kare, kare), (0, 0, 0, 0))
        y = kare - f.height if dy is None else dy
        c.alpha_composite(f, ((kare - f.width) // 2, y))
        out.append(c)
    return out


def save(name, anim, frames):
    d = os.path.join(OUT, name)
    os.makedirs(d, exist_ok=True)
    k = frames[0].width
    s = Image.new('RGBA', (k * len(frames), frames[0].height), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        s.alpha_composite(f, (i * k, 0))
    s.save(os.path.join(d, anim + '.png'))


def shift(f, dx, dy):
    c = Image.new('RGBA', f.size, (0, 0, 0, 0))
    c.alpha_composite(f, (dx, dy))
    return c


def glow(f, box, col):
    """A bright spot over a part (charging an attack)."""
    f = f.copy()
    d = ImageDraw.Draw(f)
    x0, y0, x1, y1 = box
    d.ellipse([x0 - 1, y0 - 1, x1 + 1, y1 + 1], fill=col + (150,))
    d.ellipse([x0 + 1, y0 + 1, x1 - 1, y1 - 1], fill=(255, 255, 255, 230))
    return f


def death(frames, n=6):
    out = []
    for i in range(n):
        f = frames[min(i, len(frames) - 1)]
        k = 1.0 - 0.1 * i
        f = ImageEnhance.Brightness(f).enhance(k)
        out.append(shift(f, 0, i))
    return out


def write(name, idle, walk, attack, dead):
    save(name, 'Idle', idle)
    save(name, 'Walk', walk)
    save(name, 'Attack', attack)
    save(name, 'Death', dead)


# ------------------------------------------------------------- recolours --

def mech_ice(h, s, v):
    if 140 <= h < 200 and s > 0.3:               # visor and gem: ice blue
        return 196, s, min(1, v * 1.15)
    if 15 <= h < 60 and s > 0.25:                # orange armour: frost white
        return 205, s * 0.16, min(1, 0.35 + v * 0.75)
    if h < 15 or h >= 330:                        # dark red joints: steel blue
        return 220, s * 0.55, v * 0.95
    return None


def mech_dark(h, s, v):
    if 140 <= h < 200 and s > 0.3:               # visor and gem: red glow
        return 356, min(1, s * 1.2), min(1, v * 1.1)
    if 15 <= h < 60 and s > 0.25:                # armour: gunmetal black
        return 235, s * 0.18, v * 0.42
    if h < 15 or h >= 330:
        return 352, s * 0.9, v * 0.75
    return None


def tank_ice(h, s, v):
    if 140 <= h < 200 and s > 0.25:
        return 192, s, min(1, v * 1.15)
    if 10 <= h < 60 and s > 0.2:
        return 208, s * 0.2, min(1, 0.3 + v * 0.72)
    if h < 10 or h >= 330:
        return 215, s * 0.5, v
    return None


def desert(h, s, v):
    if 140 <= h < 200 and s > 0.25:               # dome: amber glass
        return 30, s, v
    if 10 <= h < 60 and s > 0.2:                   # yellow: sand camouflage
        return 38, s * 0.55, v * 0.9
    if h < 10 or h >= 330:
        return 18, s * 0.6, v * 0.8
    return None


def swamp(h, s, v):
    if 40 <= h < 90:                                # olive: slimy green
        return 98 + (h - 60) * 0.3, min(1, s * 1.1), v
    if 10 <= h < 40 and s > 0.3:                    # orange eyes: toxic yellow
        return 62, s, min(1, v * 1.1)
    return None


def gunmetal(h, s, v):
    if 30 <= h < 60 and s > 0.3:                    # yellow hull: gunmetal
        return 215, s * 0.2, v * 0.7
    if 10 <= h < 30 and s > 0.3:
        return 0, s * 0.95, v * 0.85                # orange trim: red
    return None


# ------------------------------------------------------------- the units --

def mech(name, fn):
    walk = [hsv_map(f, fn) for f in cut(_img('sideview', 'mech-unit.png'), 96)]
    walk = square(walk, 96)
    f0 = walk[0]
    idle = [f0, shift(f0, 0, 1), shift(f0, 0, 1), f0]
    core = (44, 46, 52, 54)          # the chest gem in the 96x96 cell
    gc = (120, 220, 255) if fn is mech_ice else (255, 60, 60)
    attack = [glow(f0, core, gc), shift(glow(f0, core, gc), -1, 0)]
    write(name, idle, walk, attack, death([f0, walk[5], walk[5]]))


def tank():
    fr = [hsv_map(f, tank_ice) for f in cut(_img('sideview', 'tank-unit.png'), 128)]
    fr = square(fr, 128)
    # firing: the hull rocks back a little
    attack = [shift(fr[0], -2, 0), shift(fr[1], -1, 0)]
    write('buzul_tanki', fr[:1] + fr[1:2], fr, attack, death([fr[0]] * 3))


def bipedal():
    fr = [hsv_map(f, desert) for f in cut(_img('sideview', 'bipedal-unit.png'), 80)]
    fr = square(fr, 80)
    f0 = fr[0]
    idle = [f0, shift(f0, 0, 1)]
    attack = [glow(f0, (60, 40, 66, 46), (255, 200, 90)), shift(f0, -1, 0)]
    write('iki_ayakli', idle, fr, attack, death([f0] * 3))


def alien():
    walk = [hsv_map(f, swamp) for f in cut(_img('sideview', 'alien-enemy-walk.png'), 57, flip=True)]
    idle = [hsv_map(f, swamp) for f in cut(_img('sideview', 'alien-enemy-idle.png'), 48, flip=True)]
    walk = square(walk, 60)
    idle = square(idle, 60)
    attack = [shift(walk[2], 0, 0), shift(walk[3], 1, 0)]
    write('bataklik_yaratigi', idle, walk, attack, death([idle[0]] * 3))


def hover():
    body = [hsv_map(_img('arac', 'vehicle-%d.png' % i), gunmetal) for i in (1, 2, 3)]
    thrust = [_img('arac', 'thrust%d.png' % i) for i in (1, 2, 3)]
    frames = []
    for i, b in enumerate(body):
        c = Image.new('RGBA', (176, 176), (0, 0, 0, 0))
        c.alpha_composite(thrust[i], (0, 40 + 30))
        c.alpha_composite(b, (0, 40))
        frames.append(c)
    f0 = frames[0]
    attack = [glow(f0, (150, 104, 162, 112), (255, 120, 80)), f0]
    write('avci_gemisi', frames, frames, attack, death(frames))


def ship():
    fr = cut(_img('sideview', 'ship-unit-with-thrusts.png'), 106)
    fr = square(fr, 106, dy=14)
    attack = [glow(fr[0], (88, 50, 96, 58), (120, 240, 255)), fr[1]]
    write('savas_gemisi', fr, fr, attack, death(fr))


def build():
    mech('kar_mekanigi', mech_ice)
    mech('son_muhafiz', mech_dark)
    tank()
    bipedal()
    alien()
    hover()
    ship()
    print('patronlar_v2: 7')


if __name__ == '__main__':
    build()
    # preview
    names = ['kar_mekanigi', 'son_muhafiz', 'buzul_tanki', 'iki_ayakli', 'bataklik_yaratigi', 'avci_gemisi',
             'savas_gemisi']
    ims = []
    for n in names:
        for a in ('Idle', 'Attack'):
            s = Image.open(os.path.join(OUT, n, a + '.png'))
            k = s.height
            ims.append(s.crop((0, 0, k, k)))
    w = sum(i.width for i in ims) + 4 * len(ims)
    out = Image.new('RGBA', (w, max(i.height for i in ims)), (52, 60, 84, 255))
    x = 0
    for i in ims:
        out.alpha_composite(i, (x, out.height - i.height))
        x += i.width + 4
    out.save(os.path.join(os.environ.get('TMPDIR', '/tmp'), 'patronlar_v2.png'))
