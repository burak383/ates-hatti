"""v2.0 backgrounds of levels 5-10, one set of layers per part of a level
(the game fades between them as the camera moves on, see game/arka_plan.gd
and the theme table in addons/bolum_araci/bolum_yapici.gd).

Pack layers used (all CC0, sources in kaynak/v2/arka/, credits in
KAYNAKLAR.txt): "Rocky Pass", "Tall Forest", "Scifi Lab", "Junk
Wastelands", "Mega Bot Areas", "Space Shooter", "Sideview Sci-Fi" (another
world, bulkhead walls, cyberpunk corridor, alien environment, sci-fi
environment, interior platform) by ansimuz, and the dark winter paintings
(kis_ay, kis_agac). Skies, auroras, refinery towers, telegraph poles, the
machine core... are drawn here.

  buzul     kar (night, aurora, frozen peaks, frosted trees), us (inside the
            ice base), pist (the runway under the aurora, hangars)
  col       col (purple desert), rafineri (sunset, refinery towers and
            flares), depo (pipes deep in the tank farm)
  orman     orman (tall forest), bataklik (teal swamp ruins), lab (cloning
            tubes of the lab)
  tren      tren (sunset coast rushing past: sea, hills, poles)
  uzay      ic (bulkhead corridors), dis (space, the planet below), cekirdek
            (the station's core corridor)
  cekirdek  inis (red sky over the fortress), koridor (the machine's
            ribcage), cekirdek (the pulsing core itself)

Writes ../../assets/<theme>/bg/*.png

    python3 arkaplan_v2.py [theme ...]
"""
import colorsys
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'kaynak', 'v2', 'arka')
ASSETS = os.path.join(HERE, '..', '..', 'assets')
W, H = 426, 240


def src(name):
    return Image.open(os.path.join(SRC, name + '.png')).convert('RGBA')


def hexc(s):
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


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


def tint(im, dark, light, k=1.0):
    """Maps brightness onto a two-colour ramp (keeps alpha)."""
    im = im.copy()
    px = im.load()
    d, l = hexc(dark), hexc(light)
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            r, g, b, a = px[x, y]
            if not a:
                continue
            v = min(1.0, ((r * 0.3 + g * 0.59 + b * 0.11) / 255) * k)
            px[x, y] = tuple(round(d[i] + (l[i] - d[i]) * v) for i in range(3)) + (a,)
    return im


def grad(w, h, stops, dither=True):
    """Vertical gradient through [(y fraction, 'rrggbb')...], banded and
    dithered like the other skies of the game."""
    im = Image.new('RGBA', (w, h))
    px = im.load()
    stops = [(f, hexc(c)) for f, c in stops]
    for y in range(h):
        u = y / max(1, h - 1)
        for x in range(w):
            uu = u + ((0.012 if (x + y) % 2 else -0.012) if dither else 0)
            uu = max(0.0, min(1.0, uu))
            for i in range(len(stops) - 1):
                if stops[i][0] <= uu <= stops[i + 1][0]:
                    a, b = stops[i], stops[i + 1]
                    k = (uu - a[0]) / max(1e-6, b[0] - a[0])
                    k = round(k * 5) / 5
                    px[x, y] = tuple(round(a[1][j] + (b[1][j] - a[1][j]) * k) for j in range(3)) + (255,)
                    break
    return im


def stars(im, n, seed, y1=None, cols=('ffffff', 'c8d8ff', 'fff0c0')):
    rnd = random.Random(seed)
    d = ImageDraw.Draw(im)
    y1 = y1 or im.height
    for _ in range(n):
        x, y = rnd.randrange(im.width), rnd.randrange(y1)
        c = hexc(rnd.choice(cols))
        d.point((x, y), fill=c + (255,))
        if rnd.random() < 0.08:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                d.point((x + dx, y + dy), fill=c + (120,))
    return im


def pad_top(im, h, color=None):
    """Extends a layer upward to height h: with a colour, or 'auto' (a
    gradient darkening up from the layer's top row), or transparent."""
    if im.height >= h:
        return im.crop((0, im.height - h, im.width, im.height))
    out = Image.new('RGBA', (im.width, h), (0, 0, 0, 0))
    extra = h - im.height
    if color == 'auto':
        top = im.getpixel((0, 0))[:3]
        dark = '%02x%02x%02x' % tuple(int(c * 0.4) for c in top)
        out.alpha_composite(grad(im.width, extra, [(0, dark), (1, '%02x%02x%02x' % top)]), (0, 0))
    elif color is not None:
        ImageDraw.Draw(out).rectangle([0, 0, im.width, h], fill=hexc(color) + (255,))
    out.alpha_composite(im, (0, extra))
    return out


def lum_alpha(im, lo, hi, color, steps=5):
    """Bright parts of a painting -> an alpha mask in one colour."""
    g = im.convert('L')
    out = Image.new('RGBA', im.size, hexc(color) + (0,))
    px = out.load()
    gp = g.load()
    for y in range(im.height):
        for x in range(im.width):
            a = (gp[x, y] / 255 - lo) / (hi - lo)
            a = max(0.0, min(1.0, a))
            a = round(a * steps) / steps
            px[x, y] = hexc(color) + (int(a * 255),)
    return out


def tile_w(im, w):
    out = Image.new('RGBA', (w, im.height), (0, 0, 0, 0))
    x = 0
    while x < w:
        out.alpha_composite(im, (x, 0))
        x += im.width
    return out


# ------------------------------------------------------------------ buzul --

def aurora(w=426, h=240, seed=5, cols=('5affc8', '40c8ff', 'b070ff')):
    im = grad(w, h, [(0, '050818'), (0.45, '0a1838'), (0.8, '163060'), (1, '24487a')])
    stars(im, 140, seed, int(h * 0.8))
    over = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    px = over.load()
    rnd = random.Random(seed)
    for band in range(3):
        c = hexc(cols[band])
        base = 50 + band * 22
        ph = rnd.random() * 6
        for x in range(w):
            yc = base + 18 * math.sin(x * 0.018 + ph) + 8 * math.sin(x * 0.051 + ph * 2)
            streak = 0.55 + 0.45 * math.sin(x * 0.7 + ph) * math.sin(x * 0.13)
            length = 40 + 30 * (0.5 + 0.5 * math.sin(x * 0.03 + band))
            for y in range(int(yc), min(h, int(yc + length))):
                k = 1 - (y - yc) / length
                a = (k ** 1.6) * streak * (0.55 if band else 0.75)
                a = round(a * 6) / 6
                if a <= 0:
                    continue
                r, g, b, aa = px[x, y]
                na = min(255, aa + int(a * 150))
                px[x, y] = c + (na,)
    im.alpha_composite(over)
    return im


def moon(im, cx, cy, r, col='f4f8ff', shade='b8c8e0'):
    halo = Image.new('RGBA', im.size, (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo)
    for k in range(4, 0, -1):
        hd.ellipse([cx - r - k * 3, cy - r - k * 3, cx + r + k * 3, cy + r + k * 3],
                   fill=hexc(col) + (22,))
    im.alpha_composite(halo)
    d = ImageDraw.Draw(im)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=hexc(col) + (255,))
    rnd = random.Random(3)
    for _ in range(5):
        a = rnd.random() * math.tau
        rr = rnd.random() * r * 0.6
        s = rnd.randint(2, 4)
        x, y = cx + math.cos(a) * rr, cy + math.sin(a) * rr
        d.ellipse([x - s, y - s, x + s, y + s], fill=hexc(shade) + (255,))
    return im


def icy_rock(h, s, v):
    # Rocky Pass reds and purples -> snowy slate; lit faces turn to snow
    if v > 0.62 and 0 <= h < 60:
        return 205, 0.08, min(1, v * 1.15)
    return 218 + (h % 30) * 0.3, 0.22 + s * 0.2, v * 0.7


def buzul(out):
    sky = aurora()
    moon(sky, 330, 46, 14)
    sky.save(os.path.join(out, 'kar_gok.png'))
    peaks = hsv_map(src('rocky_middle'), icy_rock)
    peaks = peaks.crop((0, 70, peaks.width, 240))
    peaks.save(os.path.join(out, 'kar_dag.png'))
    near = hsv_map(src('rocky_near'), lambda h, s, v: (215, 0.28 + s * 0.15, v * 0.55))
    near = near.crop((0, 100, near.width, 240))
    near.save(os.path.join(out, 'kar_kaya.png'))
    trees = src('kis_agac').resize((426, 243), Image.LANCZOS).crop((0, 90, 426, 243))
    trees = lum_alpha(trees, 0.36, 0.85, 'e8f4ff')
    trees.save(os.path.join(out, 'kar_agac.png'))
    # inside the base: the interior wall in cold light, repeated up and down
    wall = hsv_map(src('ic_platform'), lambda h, s, v: (205 + (h - 210) * 0.2, s * 0.8, v * 0.9))
    col = Image.new('RGBA', (wall.width, 224), hexc('0e1626') + (255,))
    col.alpha_composite(wall, (0, 0))
    col.alpha_composite(wall.transpose(Image.FLIP_TOP_BOTTOM), (0, 112))
    col.save(os.path.join(out, 'us_duvar.png'))
    # the runway: aurora, hangars and radar masts far off
    sky2 = aurora(seed=9, cols=('70ffb0', '60e0ff', 'ff80d0'))
    sky2.save(os.path.join(out, 'pist_gok.png'))
    sil = Image.new('RGBA', (426, 90), (0, 0, 0, 0))
    d = ImageDraw.Draw(sil)
    dark = hexc('0c1a30') + (255,)
    lite = hexc('ffd27a') + (255,)
    rnd = random.Random(12)
    x = 0
    while x < 426:
        kind = rnd.random()
        if kind < 0.45:          # hangar
            w = rnd.randint(50, 80)
            d.rectangle([x, 60, x + w, 90], fill=dark)
            d.pieslice([x, 40, x + w, 80], 180, 360, fill=dark)
            for k in range(x + 6, x + w - 4, 9):
                d.point((k, 72), fill=lite)
            x += w + rnd.randint(10, 30)
        elif kind < 0.7:         # radar mast
            d.line([x + 6, 30, x + 6, 90], fill=dark, width=3)
            d.polygon([(x - 4, 30), (x + 16, 26), (x + 14, 34), (x - 2, 36)], fill=dark)
            d.point((x + 6, 24), fill=(255, 60, 60, 255))
            x += 30 + rnd.randint(10, 30)
        else:                    # snow-covered dunes
            w = rnd.randint(40, 70)
            d.pieslice([x, 70, x + w, 110], 180, 360, fill=hexc('1a3050') + (255,))
            x += w
    d.rectangle([0, 86, 426, 90], fill=dark)
    sil.save(os.path.join(out, 'pist_hangar.png'))


# -------------------------------------------------------------------- col --

def col(out):
    sky = src('col_sky')
    pad_top(sky, 240, 'auto').save(os.path.join(out, 'col_gok.png'))
    back = src('col_back')
    back.save(os.path.join(out, 'col_kaya.png'))
    # the worm's sand yard at the end: the open desert again
    pad_top(sky, 240, 'auto').save(os.path.join(out, 'avlu_gok.png'))
    back.save(os.path.join(out, 'avlu_kaya.png'))
    # refinery at sunset: the bay sky, towers and flare stacks in silhouette
    koy = src('koy')
    koy.crop((0, 0, koy.width, 200)).save(os.path.join(out, 'rafineri_gok.png'))
    sil = Image.new('RGBA', (360, 150), (0, 0, 0, 0))
    d = ImageDraw.Draw(sil)
    c1 = hexc('3a1430') + (255,)
    c2 = hexc('5a2040') + (255,)
    win = hexc('ffb050') + (255,)
    rnd = random.Random(21)
    for x, w, h, kind in ((10, 30, 90, 'tank'), (50, 10, 130, 'baca'), (70, 46, 60, 'tank'),
                          (130, 14, 110, 'kule'), (160, 60, 70, 'tank'), (232, 10, 140, 'baca'),
                          (250, 40, 80, 'kule'), (300, 50, 54, 'tank')):
        y0 = 150 - h
        if kind == 'tank':
            d.rectangle([x, y0 + 8, x + w, 150], fill=c2)
            d.ellipse([x, y0, x + w, y0 + 16], fill=c2)
            for k in range(y0 + 16, 150, 10):
                d.line([x, k, x + w, k], fill=c1)
        elif kind == 'baca':
            d.rectangle([x, y0, x + w, 150], fill=c1)
            for k in range(y0 + 10, 150, 18):
                d.point((x + w // 2, k), fill=(255, 70, 50, 255))
        else:
            d.rectangle([x + w // 2 - 3, y0, x + w // 2 + 3, 150], fill=c1)
            for k in range(y0 + 6, 150, 12):
                d.line([x, k, x + w, k], fill=c1)
                d.line([x, k, x + w // 2, k + 12], fill=c1)
                d.line([x + w, k, x + w // 2, k + 12], fill=c1)
            for k in range(y0 + 10, 150, 24):
                d.point((x + 3 + rnd.randint(0, w - 6), k), fill=win)
    # flares on the stacks
    for x in (55, 237):
        for k, c in enumerate(('ffe080', 'ff9a30', 'e04a20')):
            r = 7 - k * 2
            y = 150 - (130 if x == 55 else 140) - 6
            d.ellipse([x - r, y - r - 3, x + r, y + r], fill=hexc(c) + (255,))
    sil.save(os.path.join(out, 'rafineri_kule.png'))
    # deep in the tank farm: the pipe wall, repeated up and down
    pipes = src('boru_alt')
    wall = Image.new('RGBA', (pipes.width, 256), (0, 0, 0, 255))
    for y in range(0, 256, pipes.height):
        wall.alpha_composite(pipes, (0, y))
    wall = hsv_map(wall, lambda h, s, v: (h, s * 0.85, v * 0.62))
    wall.save(os.path.join(out, 'depo_boru.png'))


# ------------------------------------------------------------------ orman --

def orman(out):
    pad_top(src('orman_back'), 240).save(os.path.join(out, 'orman_gok.png'))
    src('orman_far').save(os.path.join(out, 'orman_uzak.png'))
    src('orman_middle').save(os.path.join(out, 'orman_orta.png'))
    sky = src('baska_sky')
    sky = hsv_map(sky, lambda h, s, v: (h + 8, s * 0.9, v * 0.78))
    pad_top(sky, 240, 'auto').save(os.path.join(out, 'bataklik_gok.png'))
    tw = hsv_map(src('baska_towers'), lambda h, s, v: (h + 8, s * 0.9, v * 0.7))
    tw.save(os.path.join(out, 'bataklik_harabe.png'))
    dim = lambda h, s, v: (h, s * 0.9, v * 0.62)
    pad_top(hsv_map(src('lab_back'), dim), 240).save(os.path.join(out, 'lab_duvar.png'))
    hsv_map(src('lab_middle'), dim).save(os.path.join(out, 'lab_tup.png'))


# ------------------------------------------------------------------- tren --

def tren(out):
    koy = src('koy')
    sky = pad_top(koy.crop((0, 0, koy.width, 170)), 170)
    sky.save(os.path.join(out, 'tren_gok.png'))
    hills = hsv_map(src('rocky_middle'), lambda h, s, v: (300 + (h % 40) * 0.4, 0.35 + s * 0.2, v * 0.55))
    hills.crop((0, 110, hills.width, 240)).save(os.path.join(out, 'tren_tepe.png'))
    # telegraph poles and bushes rushing past
    poles = Image.new('RGBA', (300, 120), (0, 0, 0, 0))
    d = ImageDraw.Draw(poles)
    c = hexc('2a1426') + (255,)
    d.line([0, 30, 300, 36], fill=hexc('3a2036') + (255,))
    d.line([0, 36, 300, 42], fill=hexc('3a2036') + (255,))
    for x in (40,):
        d.rectangle([x, 20, x + 4, 120], fill=c)
        d.rectangle([x - 10, 26, x + 14, 29], fill=c)
        d.rectangle([x - 7, 34, x + 11, 36], fill=c)
    for x in range(0, 300, 23):
        r = 10 + (x * 7) % 9
        d.ellipse([x, 112 - r, x + r * 2, 112 + r], fill=hexc('341a30') + (255,))
    d.rectangle([0, 112, 300, 120], fill=hexc('341a30') + (255,))
    poles.save(os.path.join(out, 'tren_direk.png'))
    # the track rushing past under the cars: gravel bed, sleepers, rail
    ray = Image.new('RGBA', (96, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(ray)
    rnd = random.Random(8)
    d.rectangle([0, 8, 95, 23], fill=hexc('3a3036') + (255,))
    for _ in range(160):
        x, y = rnd.randrange(96), rnd.randrange(9, 24)
        d.point((x, y), fill=hexc(rnd.choice(['5a4e52', '2a2228', '6e6266'])) + (255,))
    for x in range(0, 96, 16):
        d.rectangle([x + 2, 7, x + 11, 11], fill=hexc('4a3426') + (255,), outline=hexc('241812') + (255,))
    d.rectangle([0, 3, 95, 6], fill=hexc('7a7c8a') + (255,))
    d.line([0, 3, 95, 3], fill=hexc('c8ccd8') + (255,))
    d.line([0, 6, 95, 6], fill=hexc('3a3c48') + (255,))
    ray.save(os.path.join(out, 'tren_ray.png'))


# ------------------------------------------------------------------- uzay --

def uzay(out):
    wall = src('bolme_duvar')
    wall = hsv_map(wall, lambda h, s, v: (215 + (h % 40) * 0.3, s * 0.45, v * 0.9))
    pad_top(wall, 240, '0b0d14').save(os.path.join(out, 'ic_duvar.png'))
    back = src('uzay_back').resize((544, 320), Image.NEAREST)
    back.crop((0, 40, 544, 280)).save(os.path.join(out, 'dis_gok.png'))
    st = src('uzay_stars').resize((544, 320), Image.NEAREST)
    st.crop((0, 40, 544, 280)).save(os.path.join(out, 'dis_yildiz.png'))
    pl = src('uzay_planet').resize((544, 320), Image.NEAREST)
    pl.crop((0, 40, 544, 320)).save(os.path.join(out, 'dis_gezegen.png'))
    pad_top(src('koridor_back'), 240, '04080a').save(os.path.join(out, 'cekirdek_duvar.png'))
    src('koridor_on').save(os.path.join(out, 'cekirdek_on.png'))


# --------------------------------------------------------------- cekirdek --

def cekirdek(out):
    back = src('hurda_back')
    back = hsv_map(back, lambda h, s, v: (350 + (h % 30) * 0.3, min(1, s * 1.1), v * 0.7))
    back.save(os.path.join(out, 'inis_gok.png'))
    mid = hsv_map(src('hurda_middle'), lambda h, s, v: (350 + (h % 30) * 0.2, s * 0.8, v * 0.42))
    mid.save(os.path.join(out, 'inis_kale.png'))
    near = hsv_map(src('hurda_near'), lambda h, s, v: (345, s * 0.6, v * 0.3))
    near.save(os.path.join(out, 'inis_on.png'))
    bg = hsv_map(src('yabanci_bg'), lambda h, s, v: (355 + (h % 30) * 0.2, min(1, s * 1.2), v * 0.85))
    pad_top(bg, 240, '0a0204').save(os.path.join(out, 'koridor_duvar.png'))
    st = hsv_map(src('yabanci_yapi'), lambda h, s, v: (350, min(1, s * 1.1), v * 0.75))
    st.save(os.path.join(out, 'koridor_yapi.png'))
    # the core: rings of red light around a white-hot heart, repeating
    core = Image.new('RGBA', (432, 288), hexc('0a0206') + (255,))
    d = ImageDraw.Draw(core)
    for i in range(18, 0, -1):
        r = i * 13
        c = (min(255, 40 + i * 9), 8 + i, 20 + i * 2)
        d.ellipse([216 - r, 144 - r, 216 + r, 144 + r], outline=c + (255,), width=2)
    for k in range(24):
        a = k / 24 * math.tau
        d.line([216 + math.cos(a) * 40, 144 + math.sin(a) * 40, 216 + math.cos(a) * 230,
                144 + math.sin(a) * 230], fill=(90, 10, 30, 255), width=1)
    for r, c in ((30, 'ff2040'), (20, 'ff8090'), (10, 'ffffff')):
        d.ellipse([216 - r, 144 - r, 216 + r, 144 + r], fill=hexc(c) + (255,))
    core.save(os.path.join(out, 'cekirdek_isik.png'))


THEMES = {'buzul': buzul, 'col': col, 'orman': orman, 'tren': tren, 'uzay': uzay, 'cekirdek': cekirdek}


def build(names=None):
    for n in names or THEMES:
        out = os.path.join(ASSETS, n, 'bg')
        os.makedirs(out, exist_ok=True)
        THEMES[n](out)
    print('arkaplan_v2:', ', '.join(names or THEMES))


if __name__ == '__main__':
    build(sys.argv[1:] or None)
