"""v2.0 (levels 5-10) hazards and projectiles, drawn here pixel by pixel,
and the swamp alien (kaynak/v2/sideview/alien-enemy-*.png, ansimuz, CC0):

  saplit, saplit_parca_0..2   icicle hanging from a ledge, its shards
  dusen_1, dusen_2            falling debris: a steel plate, an acid drop
  jet_agiz, jet_alev_0..3     fire-jet vent in the floor and its flame column
  baca_0..1                   gas vent (puffs poison clouds)
  kiris_0..1                  the signal gantry the train passes under
  elektrik_0..3               a lightning arc over an electric floor (16 wide)
  elektrik_kapali             the floor's idle plates
  uzayli_yuru_0..5, uzayli_dur_0..3, uzayli_zipla
                              the swamp alien (walks, leaps)

    import mermiler_v2; mermiler_v2.frames() -> {key: (image, ox, oy)}
"""
import math
import os
import random

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'kaynak', 'v2')
K = (22, 10, 31, 255)


def _new(w, h):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def icicle():
    im, d = _new(12, 26)
    d.polygon([(1, 0), (10, 0), (8, 9), (6, 25), (4, 10)], fill=(180, 226, 255, 255), outline=K)
    d.line([4, 1, 5, 14], fill=(240, 252, 255, 255))
    d.line([7, 2, 7, 8], fill=(120, 170, 220, 255))
    d.line([1, 0, 10, 0], fill=(250, 255, 255, 255))
    return im, 6, 0


def shards():
    out = []
    for i in range(3):
        im, d = _new(8, 8)
        pts = [[(1, 1), (6, 2), (3, 7)], [(0, 3), (7, 0), (5, 6)], [(2, 0), (7, 5), (0, 6)]][i]
        d.polygon(pts, fill=(200, 236, 255, 255), outline=(90, 140, 200, 255))
        out.append((im, 4, 4))
    return out


def plate():
    im, d = _new(18, 12)
    d.polygon([(0, 3), (14, 0), (17, 8), (3, 11)], fill=(110, 116, 132, 255), outline=K)
    d.line([3, 4, 14, 2], fill=(170, 176, 196, 255))
    d.point((5, 7), fill=K)
    d.point((12, 5), fill=K)
    return im, 9, 6


def drop():
    im, d = _new(10, 14)
    d.polygon([(5, 0), (9, 8), (7, 13), (3, 13), (1, 8)], fill=(120, 230, 60, 255), outline=(30, 70, 20, 255))
    d.line([3, 7, 4, 10], fill=(220, 255, 170, 255))
    return im, 5, 7


def vent():
    im, d = _new(26, 8)
    d.rectangle([0, 2, 25, 7], fill=(58, 50, 52, 255), outline=K)
    d.rectangle([3, 0, 22, 3], fill=(92, 80, 78, 255), outline=K)
    for x in range(6, 21, 4):
        d.line([x, 1, x, 2], fill=(30, 20, 20, 255))
    d.line([1, 4, 24, 4], fill=(130, 110, 100, 255))
    return im, 13, 7


def flame(f):
    """A flame column 18 x 64, base at the bottom."""
    rnd = random.Random(f * 13 + 5)
    im = Image.new('RGBA', (18, 64), (0, 0, 0, 0))
    px = im.load()
    pal = [(255, 255, 220), (255, 230, 120), (255, 170, 50), (240, 90, 30), (170, 40, 30)]
    for y in range(64):
        k = y / 63.0                      # 0 top .. 1 base
        half = 2.0 + 6.5 * math.sqrt(k) + math.sin(y * 0.5 + f * 1.7) * 1.4
        cx = 9 + math.sin(y * 0.23 + f) * (1.0 - k) * 2.5
        for x in range(18):
            dx = abs(x + 0.5 - cx)
            if dx > half:
                continue
            heat = (1 - dx / half) * 0.7 + k * 0.5 + rnd.random() * 0.15
            i = 4 - min(4, int(heat * 4.2))
            a = 255 if y > 6 or rnd.random() < 0.6 else 0
            if a:
                px[x, y] = pal[i] + (a,)
    return im, 9, 63


def gas_vent(f):
    im, d = _new(24, 10)
    d.rectangle([1, 3, 22, 9], fill=(60, 70, 50, 255), outline=K)
    d.rectangle([5, 0, 18, 4], fill=(86, 100, 66, 255), outline=K)
    glow = (150, 230, 80, 255) if f else (90, 150, 60, 255)
    for x in range(7, 17, 3):
        d.point((x, 2), fill=glow)
    d.line([2, 5, 21, 5], fill=(110, 124, 90, 255))
    return im, 12, 9


def gantry(f):
    """The low signal gantry over the track: a steel beam with lamps."""
    im, d = _new(44, 18)
    d.rectangle([0, 3, 43, 13], fill=(70, 74, 90, 255), outline=K)
    d.line([1, 4, 42, 4], fill=(140, 146, 168, 255))
    for x in range(2, 42, 8):
        d.line([x, 6, x + 5, 11], fill=(40, 42, 54, 255))
    lamp = (255, 60, 50, 255) if f == 0 else (255, 210, 80, 255)
    d.ellipse([3, 6, 9, 12], fill=lamp, outline=K)
    d.ellipse([34, 6, 40, 12], fill=lamp, outline=K)
    d.rectangle([0, 14, 43, 17], fill=(240, 200, 40, 255))
    for x in range(0, 44, 8):
        d.polygon([(x, 14), (x + 4, 14), (x + 1, 17), (x - 3, 17)], fill=K)
    return im, 22, 9


def arc(f):
    """Lightning arcs over a 16 px piece of floor, 16 x 22."""
    rnd = random.Random(f * 31 + 7)
    im, d = _new(16, 22)
    for k in range(2):
        x = rnd.randint(2, 13)
        y = 21
        pts = [(x, y)]
        while y > 2:
            y -= rnd.randint(3, 5)
            x = max(0, min(15, x + rnd.randint(-3, 3)))
            pts.append((x, y))
        d.line(pts, fill=(120, 200, 255, 255), width=2)
        d.line(pts, fill=(240, 250, 255, 255), width=1)
    d.line([0, 21, 15, 21], fill=(160, 220, 255, 255))
    return im, 0, 21


def plates_off():
    im, d = _new(16, 4)
    d.rectangle([0, 0, 15, 3], fill=(44, 36, 64, 255))
    d.line([1, 1, 14, 1], fill=(100, 70, 140, 255))
    d.point((4, 2), fill=(255, 60, 90, 255))
    d.point((11, 2), fill=(255, 60, 90, 255))
    return im, 0, 3


def alien():
    f = {}
    walk = Image.open(os.path.join(SRC, 'sideview', 'alien-enemy-walk.png')).convert('RGBA')
    idle = Image.open(os.path.join(SRC, 'sideview', 'alien-enemy-idle.png')).convert('RGBA')
    ww = walk.width // 6
    iw = idle.width // 4
    # faces left as drawn: mirror (enemy frames face right); feet on the
    # last row, standing at pos.y + 15
    for i in range(6):
        im = walk.crop((i * ww, 0, i * ww + ww, walk.height)).transpose(Image.FLIP_LEFT_RIGHT)
        f['uzayli_yuru_%d' % i] = (im, ww // 2, walk.height - 1 - 15)
    for i in range(4):
        im = idle.crop((i * iw, 0, i * iw + iw, idle.height)).transpose(Image.FLIP_LEFT_RIGHT)
        f['uzayli_dur_%d' % i] = (im, iw // 2, idle.height - 1 - 15)
    im = walk.crop((2 * ww, 0, 3 * ww, walk.height)).transpose(Image.FLIP_LEFT_RIGHT).rotate(12, expand=True)
    f['uzayli_zipla'] = (im, im.width // 2, im.height - 1 - 15)
    return f


# ------------------------------------------------- v2.0 player weapons --

def missile(roket):
    """Classic-mode bullets: a homing missile (G) and a rocket (R), pointing
    right; origin in the middle."""
    w, h = (14, 7) if roket else (11, 5)
    im, d = _new(w, h)
    body = (230, 236, 244, 255) if not roket else (120, 128, 140, 255)
    tip = (90, 230, 160, 255) if not roket else (230, 60, 40, 255)
    d.rectangle([3, 1, w - 3, h - 2], fill=body, outline=K)
    d.polygon([(w - 3, 1), (w - 1, h // 2), (w - 3, h - 2)], fill=tip, outline=K)
    d.polygon([(3, 0), (6, 1), (3, 2)], fill=tip)
    d.polygon([(3, h - 1), (6, h - 2), (3, h - 3)], fill=tip)
    d.line([0, h // 2, 2, h // 2], fill=(255, 200, 80, 255))
    return im, w // 2, h // 2


def helper(f):
    """The helper drone (D): a small round robot with rotors and a red eye."""
    im, d = _new(16, 12)
    d.ellipse([3, 3, 12, 11], fill=(150, 160, 180, 255), outline=K)
    d.ellipse([5, 4, 9, 7], fill=(220, 230, 240, 255))
    d.ellipse([9, 6, 12, 9], fill=(255, 70, 60, 255), outline=K)
    span = 7 if f == 0 else 4
    d.line([7 - span, 1, 7 + span, 1], fill=(200, 210, 230, 255))
    d.line([7, 1, 7, 3], fill=K)
    return im, 8, 7


def items():
    import dusmanlar
    dusmanlar.LETTERS.update({
        'G': [".XXX.", "X....", "X.XXX", "X...X", ".XXX."],
        'R': ["XXXX.", "X...X", "XXXX.", "X..X.", "X...X"],
        'D': ["XXXX.", "X...X", "X...X", "X...X", "XXXX."],
    })
    f = {}
    for letter in 'GRD':
        for st in range(4):
            cv = dusmanlar.item(letter, st)
            f['silah_%s_%d' % (letter, st)] = (cv.im, cv.ox, cv.oy)
    return f


def glows(out_dir):
    """Glowing pictures for the AYARLAR "PARLAK" bullets (assets/mermi)."""
    import math as m
    os.makedirs(out_dir, exist_ok=True)

    def glow(w, h, core, edge, roket):
        im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        px = im.load()
        for y in range(h):
            for x in range(w):
                nx = (x - w * 0.62) / (w * 0.42)
                ny = (y - h / 2 + 0.5) / (h * 0.5)
                dd = m.sqrt(nx * nx * (0.6 if x < w * 0.62 else 1.6) + ny * ny)
                if dd >= 1:
                    continue
                k = (1 - dd) ** 1.6
                c = tuple(int(edge[i] + (core[i] - edge[i]) * k) for i in range(3))
                px[x, y] = c + (int(255 * min(1, k * 1.8)),)
        return im
    glow(20, 10, (230, 255, 240), (40, 220, 140), False).save(os.path.join(out_dir, 'oyuncu_gudumlu.png'))
    glow(24, 12, (255, 250, 220), (255, 110, 30), True).save(os.path.join(out_dir, 'oyuncu_roket.png'))
    puff = Image.new('RGBA', (10, 10), (0, 0, 0, 0))
    pp = puff.load()
    for y in range(10):
        for x in range(10):
            dd = m.hypot(x - 4.5, y - 4.5) / 5
            if dd < 1:
                pp[x, y] = (200, 196, 190, int(160 * (1 - dd)))
    puff.save(os.path.join(out_dir, 'duman_iz.png'))


def frames():
    f = {'saplit': icicle(), 'dusen_1': plate(), 'dusen_2': drop(), 'jet_agiz': vent(),
         'elektrik_kapali': plates_off()}
    for i, s in enumerate(shards()):
        f['saplit_parca_%d' % i] = s
    for i in range(4):
        f['jet_alev_%d' % i] = flame(i)
        f['elektrik_%d' % i] = arc(i)
    for i in range(2):
        f['baca_%d' % i] = gas_vent(i)
        f['kiris_%d' % i] = gantry(i)
    f.update(alien())
    f['mermi_g'] = missile(False)
    f['mermi_r'] = missile(True)
    for i in range(2):
        f['yardimci_%d' % i] = helper(i)
    f.update(items())
    glows(os.path.join(HERE, '..', '..', 'assets', 'mermi'))
    return f


if __name__ == '__main__':
    fr = frames()
    keys = sorted(fr)
    cols = 12
    out = Image.new('RGBA', (cols * 70, ((len(keys) + cols - 1) // cols) * 90), (52, 60, 84, 255))
    for i, k in enumerate(keys):
        im, ox, oy = fr[k]
        cx, cy = (i % cols) * 70 + 35, (i // cols) * 90 + 70
        out.alpha_composite(im, (max(0, cx - ox), max(0, cy - oy)))
    out.resize((out.width * 2, out.height * 2), Image.NEAREST).save(
        os.path.join(os.environ.get('TMPDIR', '/tmp'), 'mermiler_v2.png'))
    print(len(fr), 'frames')
