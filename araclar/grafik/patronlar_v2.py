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
import math
import os
import random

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
    # the idle frames are narrower: line their heads up with the walk's
    idle = [shift(f, 5, 0) for f in square(idle, 60)]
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


# ------------------------------------------------- built bosses (1x) --

def _arka(name):
    return Image.open(os.path.join(SRC, 'arka', name + '.png')).convert('RGBA')


def _blob(d, cx, cy, r, pulse, pal):
    """The biomass heart: a lumpy organic ball with veins and an eye."""
    for k, c in enumerate(pal):
        rr = r - k * 3 + pulse
        pts = []
        for i in range(20):
            a = i / 20 * math.tau
            w = rr + 2.5 * math.sin(a * 3 + k) + 1.5 * math.sin(a * 5 + pulse)
            pts.append((cx + math.cos(a) * w, cy + math.sin(a) * w * 1.1))
        d.polygon(pts, fill=c + (255,))


def biyo(pulse, glow):
    """BİYO-ÇEKİRDEK, 176 x 176: two cloning tubes from the lab pack and a
    big vat with the biomass heart between them, on a steel base."""
    k = 176
    im = Image.new('RGBA', (k, k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    tube_l = _arka('lab_tank-1')
    tube_r = _arka('lab_tank-1').transpose(Image.FLIP_LEFT_RIGHT)
    base_y = k - 16
    # steel base and cables
    d.rectangle([4, base_y, k - 4, k - 1], fill=(28, 40, 58, 255), outline=(10, 14, 24, 255))
    for x in range(8, k - 8, 12):
        d.rectangle([x, base_y + 4, x + 6, base_y + 8], fill=(60, 86, 110, 255))
    im.alpha_composite(tube_l, (0, base_y - 122 + 6))
    im.alpha_composite(tube_r, (k - 48, base_y - 122 + 6))
    for y, col in ((60, (40, 70, 60)), (84, (30, 52, 46))):
        d.line([40, y, 64, y + 6], fill=col + (255,), width=4)
        d.line([k - 40, y, k - 64, y + 6], fill=col + (255,), width=4)
    # the vat
    x0, x1, y0, y1 = 46, k - 46, 22, base_y
    d.rectangle([x0 - 4, y0 - 14, x1 + 4, y0], fill=(30, 46, 70, 255), outline=(10, 14, 24, 255))
    for x in range(x0, x1, 8):
        d.line([x, y0 - 10, x, y0 - 4], fill=(90, 130, 160, 255))
    d.rectangle([x0 - 4, y1 - 14, x1 + 4, y1], fill=(30, 46, 70, 255), outline=(10, 14, 24, 255))
    liquid = (40, 150, 90) if not glow else (90, 220, 120)
    d.rectangle([x0, y0, x1, y1 - 14], fill=liquid + (255,), outline=(10, 14, 24, 255))
    # glass shine
    d.rectangle([x0 + 4, y0 + 4, x0 + 7, y1 - 20], fill=(170, 255, 220, 255))
    d.rectangle([x1 - 8, y0 + 6, x1 - 7, y1 - 22], fill=(120, 220, 180, 255))
    # bubbles
    rnd = random.Random(pulse * 3 + 1)
    for _ in range(9):
        bx = rnd.randint(x0 + 8, x1 - 8)
        by = rnd.randint(y0 + 6, y1 - 20)
        d.ellipse([bx, by, bx + 3, by + 3], outline=(200, 255, 220, 255))
    # the heart, its tentacles to the walls of the vat
    cx, cy = k // 2, 82
    for a in (0.3, 1.2, 2.0, 2.9, 3.6, 4.4, 5.3):
        ex = cx + math.cos(a) * 40
        ey = cy + math.sin(a) * 50
        d.line([cx, cy, ex, ey], fill=(120, 40, 90, 255), width=3)
        d.line([cx, cy, ex, ey], fill=(190, 80, 140, 255), width=1)
    _blob(d, cx, cy, 24, pulse, [(70, 20, 60), (140, 40, 100), (200, 80, 150), (240, 140, 190)])
    # its eye
    eye = (255, 230, 80) if not glow else (255, 255, 220)
    d.ellipse([cx - 9, cy - 7, cx + 9, cy + 7], fill=(30, 10, 20, 255))
    d.ellipse([cx - 6, cy - 5, cx + 6, cy + 5], fill=eye + (255,))
    d.ellipse([cx - 2, cy - 4, cx + 2, cy + 4], fill=(30, 10, 20, 255))
    return im


def biyo_cekirdek():
    idle = [biyo(p, False) for p in (0, 1, 2, 1)]
    attack = [biyo(2, True), biyo(1, True)]
    write('biyo_cekirdek', idle, idle, attack, death(idle))


def _rivets(d, x0, x1, y, col, step=6):
    for x in range(x0, x1, step):
        d.point((x, y), fill=col)


def loco(frame, glow, light):
    """LOKOMOTİF, 208 x 208 (drawn facing right; the game turns it to face
    the player): the armoured engine pulling the rocket train. Boiler with
    Demir Zihin's red eye, smokestack mortar, a gun turret on the cab roof,
    a searchlight at the back of the cab, big driving wheels."""
    k = 208
    im = Image.new('RGBA', (k, k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    K = (14, 12, 22, 255)
    steel = [(150, 156, 176), (104, 110, 132), (70, 74, 96), (44, 46, 64)]
    red = [(220, 60, 50), (160, 30, 34), (100, 16, 24)]
    by = k - 1                      # rails / feet
    # chassis and wheels
    d.rectangle([6, by - 40, 202, by - 26], fill=steel[3] + (255,), outline=K)
    d.line([8, by - 39, 200, by - 39], fill=steel[2] + (255,))
    rot = frame * math.pi / 4
    for cx in (34, 74, 114, 154, 186):
        r = 16 if cx < 170 else 11
        cy = by - r
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=steel[2] + (255,), outline=K)
        d.ellipse([cx - r + 3, cy - r + 3, cx + r - 3, cy + r - 3], fill=steel[3] + (255,))
        for a in range(4):
            aa = rot + a * math.pi / 2
            d.line([cx, cy, cx + math.cos(aa) * (r - 3), cy + math.sin(aa) * (r - 3)], fill=steel[1] + (255,))
        d.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=red[1] + (255,))
    # connecting rod
    ox = math.cos(rot) * 8
    oy = math.sin(rot) * 8
    d.line([34 + ox, by - 16 + oy, 154 + ox, by - 16 + oy], fill=steel[0] + (255,), width=3)
    # boiler
    d.rounded_rectangle([12, by - 104, 140, by - 40], radius=26, fill=steel[2] + (255,), outline=K)
    d.rounded_rectangle([16, by - 100, 136, by - 84], radius=12, fill=steel[1] + (255,))
    d.line([20, by - 96, 132, by - 96], fill=steel[0] + (255,))
    for x in (40, 72, 104):
        d.rectangle([x, by - 104, x + 5, by - 40], fill=red[1] + (255,), outline=K)
    _rivets(d, 18, 136, by - 46, steel[0] + (255,))
    # the red eye on the boiler front... here on its flank
    ex, ey = 88, by - 72
    eye = (255, 70, 60) if not glow else (255, 220, 200)
    d.ellipse([ex - 15, ey - 13, ex + 15, ey + 13], fill=K)
    d.ellipse([ex - 12, ey - 10, ex + 12, ey + 10], fill=red[2] + (255,))
    d.ellipse([ex - 8, ey - 7, ex + 8, ey + 7], fill=eye + (255,))
    d.ellipse([ex - 3, ey - 6, ex + 3, ey + 6], fill=K)
    # smokestack (the mortar) near the cab
    sx = 110
    d.rectangle([sx - 9, by - 140, sx + 9, by - 102], fill=steel[3] + (255,), outline=K)
    d.rectangle([sx - 13, by - 150, sx + 13, by - 138], fill=steel[2] + (255,), outline=K)
    d.line([sx - 11, by - 148, sx + 11, by - 148], fill=steel[0] + (255,))
    if glow:
        d.ellipse([sx - 8, by - 158, sx + 8, by - 146], fill=(255, 190, 80, 255))
    # cab
    d.rectangle([142, by - 128, 200, by - 40], fill=steel[2] + (255,), outline=K)
    d.rectangle([146, by - 124, 196, by - 112], fill=steel[1] + (255,))
    d.rectangle([150, by - 104, 192, by - 96], fill=K)                      # window slit
    d.line([152, by - 101, 190, by - 101], fill=(255, 120, 60, 255) if glow else (180, 50, 40, 255))
    d.rectangle([142, by - 70, 200, by - 64], fill=red[1] + (255,), outline=K)
    _rivets(d, 146, 198, by - 116, steel[0] + (255,), 5)
    _rivets(d, 146, 198, by - 46, steel[0] + (255,), 5)
    # turret on the cab roof, gun pointing back (right)
    d.rectangle([152, by - 146, 188, by - 128], fill=steel[1] + (255,), outline=K)
    d.rectangle([156, by - 142, 184, by - 136], fill=steel[0] + (255,))
    d.rectangle([186, by - 140, 206, by - 134], fill=steel[3] + (255,), outline=K)
    if glow:
        d.ellipse([200, by - 143, 207, by - 131], fill=(255, 230, 140, 255))
    # searchlight on the back of the cab
    d.rectangle([194, by - 86, 205, by - 72], fill=steel[3] + (255,), outline=K)
    lamp = (255, 250, 200) if light else (190, 170, 110)
    d.ellipse([197, by - 84, 205, by - 74], fill=lamp + (255,))
    return im


def lokomotif():
    idle = [loco(f, False, False) for f in range(8)]
    attack = [loco(0, True, True), loco(1, True, True)]
    write('lokomotif', idle, idle, attack, death(idle[:3]))


def laser_gun(phase, glow):
    """YÖRÜNGE LAZERİ, 208 x 208 (drawn facing right): the station's big
    gun - a long barrel with coils and a lens, two capacitor batteries above
    and below it, the power plant of the "Sideview Sci-Fi" props behind."""
    k = 208
    im = Image.new('RGBA', (k, k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    K = (8, 10, 20, 255)
    steel = [(200, 210, 230), (140, 150, 176), (90, 98, 124), (52, 58, 80)]
    by = k - 1
    comp = _arka('prop_big-computer')
    srv = _arka('prop_server-gabinetes')
    im.alpha_composite(comp, (0, by - 123))
    im.alpha_composite(srv, (40, by - 55))
    # the mount
    d.polygon([(70, by), (110, by - 70), (130, by - 70), (120, by)], fill=steel[3] + (255,), outline=K)
    d.rectangle([60, by - 12, 150, by], fill=steel[2] + (255,), outline=K)
    # barrel
    cy = by - 96
    d.rectangle([80, cy - 16, 194, cy + 16], fill=steel[2] + (255,), outline=K)
    d.rectangle([80, cy - 14, 194, cy - 8], fill=steel[1] + (255,))
    d.line([82, cy - 12, 192, cy - 12], fill=steel[0] + (255,))
    for i, x in enumerate(range(96, 186, 14)):
        c = (80, 220, 255) if (i + phase) % 4 == 0 or glow else (40, 110, 160)
        d.rectangle([x, cy - 19, x + 6, cy + 19], fill=steel[3] + (255,), outline=K)
        d.line([x + 3, cy - 17, x + 3, cy + 17], fill=c + (255,))
    # lens at the muzzle
    lens = (255, 255, 255) if glow else (120, 230, 255)
    d.ellipse([186, cy - 18, 206, cy + 18], fill=steel[3] + (255,), outline=K)
    d.ellipse([191, cy - 13, 205, cy + 13], fill=lens + (255,))
    d.ellipse([195, cy - 7, 201, cy + 1], fill=(255, 255, 255, 255))
    # batteries above and below
    for y0 in (cy - 58, cy + 28):
        d.rounded_rectangle([96, y0, 160, y0 + 30], radius=8, fill=steel[2] + (255,), outline=K)
        for j in range(4):
            on = (j + phase) % 4 != 3 or glow
            c = (255, 210, 80) if on else (120, 90, 40)
            d.rectangle([102 + j * 14, y0 + 6, 110 + j * 14, y0 + 24], fill=c + (255,), outline=K)
        d.line([128, y0 + (30 if y0 < cy else 0), 128, cy + (-16 if y0 < cy else 16)], fill=steel[3] + (255,), width=4)
    return im


def yorunge_lazeri():
    idle = [laser_gun(p, False) for p in range(4)]
    attack = [laser_gun(0, True), laser_gun(2, True)]
    write('yorunge_lazeri', idle, idle, attack, death(idle[:3]))


def zihin(phase, glow, broken):
    """DEMİR ZİHİN, 208 x 208: the machine's face - a steel mask with two red
    eyes and a grille mouth, cables and pipes round it. `broken`: the eyes
    put out, the mask cracked and the mouth torn open on the white-hot
    core."""
    k = 208
    im = Image.new('RGBA', (k, k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    K = (10, 6, 12, 255)
    steel = [(170, 160, 176), (120, 110, 130), (78, 70, 90), (46, 40, 56), (28, 22, 34)]
    red = [(255, 230, 220), (255, 120, 110), (230, 40, 60), (140, 16, 34), (70, 8, 20)]
    by = k - 1
    # cables and pipes behind
    for i, x in enumerate((30, 50, 158, 178)):
        d.line([x, 20, x + (8 if i < 2 else -8), by], fill=steel[4] + (255,), width=7)
        d.line([x, 20, x + (8 if i < 2 else -8), by], fill=steel[3] + (255,), width=3)
    for x in range(40, 170, 16):
        d.rectangle([x, 6, x + 8, 34], fill=steel[3] + (255,), outline=K)
        d.point((x + 4, 12 + (x + phase * 5) % 14), fill=red[2] + (255,))
    # the mask
    mask = [(30, 40), (104, 24), (178, 40), (186, 120), (160, 196), (104, 206), (48, 196), (22, 120)]
    d.polygon(mask, fill=steel[2] + (255,), outline=K)
    d.polygon([(40, 46), (104, 32), (168, 46), (174, 110), (104, 96), (34, 110)], fill=steel[1] + (255,))
    d.polygon([(56, 50), (104, 38), (150, 50), (104, 60)], fill=steel[0] + (255,))
    # brow ridge
    d.line([44, 70, 96, 80], fill=K, width=4)
    d.line([164, 70, 112, 80], fill=K, width=4)
    # eyes
    for cx in (70, 138):
        d.ellipse([cx - 19, 92 - 15, cx + 19, 92 + 15], fill=K)
        if broken:
            d.ellipse([cx - 14, 92 - 10, cx + 14, 92 + 10], fill=steel[4] + (255,))
            d.line([cx - 10, 86, cx + 6, 98], fill=red[3] + (255,), width=2)
        else:
            e = red[0] if glow else red[1]
            d.ellipse([cx - 15, 92 - 11, cx + 15, 92 + 11], fill=red[3] + (255,))
            d.ellipse([cx - 11, 92 - 8, cx + 11, 92 + 8], fill=red[2] + (255,))
            d.ellipse([cx - 6, 92 - 5 + (phase % 2), cx + 6, 92 + 5], fill=e + (255,))
    # cheeks: vents
    for x0 in (36, 152):
        for y in range(118, 168, 8):
            d.line([x0, y, x0 + 20, y + 3], fill=steel[4] + (255,), width=2)
    # mouth / core
    if broken:
        d.polygon([(70, 128), (138, 128), (148, 176), (104, 196), (60, 176)], fill=K)
        for r, c in ((26, red[3]), (20, red[2]), (14, red[1]), (8, red[0])):
            rr = r + (2 if glow else 0) + (phase % 2)
            d.ellipse([104 - rr, 156 - rr, 104 + rr, 156 + rr], fill=c + (255,))
        # cracks across the mask
        for pts in ([(104, 34), (96, 60), (108, 82), (100, 126)], [(150, 50), (160, 80), (176, 96)],
                    [(40, 140), (56, 150), (52, 176)], [(70, 92), (60, 112), (66, 124)]):
            d.line(pts, fill=K, width=2)
            d.line(pts, fill=red[2] + (255,), width=1)
    else:
        d.rounded_rectangle([72, 134, 136, 178], radius=6, fill=steel[4] + (255,), outline=K)
        glowc = red[1] if glow else red[3]
        for y in range(140, 176, 6):
            d.line([76, y, 132, y], fill=steel[2] + (255,), width=2)
            d.line([78, y + 3, 130, y + 3], fill=glowc + (255,))
    # chin plate and base
    d.rectangle([62, 196, 146, by], fill=steel[3] + (255,), outline=K)
    d.line([64, 199, 144, 199], fill=steel[1] + (255,))
    return im


def demir_zihin():
    idle = [zihin(p, False, False) for p in range(4)]
    attack = [zihin(0, True, False), zihin(1, True, False)]
    write('demir_zihin', idle, idle, attack, death(idle[:3]))
    idle2 = [zihin(p, False, True) for p in range(4)]
    attack2 = [zihin(0, True, True), zihin(1, True, True)]
    write('demir_zihin_hasar', idle2, idle2, attack2, death(idle2[:3]))


def build():
    mech('kar_mekanigi', mech_ice)
    mech('son_muhafiz', mech_dark)
    tank()
    bipedal()
    alien()
    hover()
    ship()
    biyo_cekirdek()
    lokomotif()
    yorunge_lazeri()
    demir_zihin()
    print('patronlar_v2: 12')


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
