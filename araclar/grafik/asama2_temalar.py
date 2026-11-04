"""v3.5, 2. aşama "İstila" (levels 11-20): tiles and backgrounds of the ten
new themes. Tiles: the same machinery as karolar_v2.py (the game's own tiles
recoloured, a new ground top painted over them; new top patterns here:
"kovan" - alien growth with glowing pustules, "yanik" - burnt grass with
embers, "islak" - wet asphalt, "mercan" - coral and algae, "kristal").
Backgrounds: layers from the packs in kaynak/v35/arka (credits in
KAYNAKLAR.txt) and painted skies.

  dusus      11 night, a burning forest, meteors falling
  karantina  12 the evacuated city in the rain
  kanal      13 the sewers
  batik      14 the flooded sea base
  magara     15 the hive caves
  yaban      16 the giant alien jungle
  kalinti    17 the ancient ruins in the desert
  asansor    18 the space elevator
  anagemi    19 inside the mothership
  kalp       20 the hive's red heart

    python3 asama2_temalar.py [tema ...]
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw

import arkaplan_v2 as A
import karolar_v2 as K

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'kaynak', 'v35', 'arka')
ASSETS = os.path.join(HERE, '..', '..', 'assets')
T = 16


def src(name):
    return Image.open(os.path.join(SRC, name + '.png')).convert('RGBA')


# ------------------------------------------------------------------ tiles --

def zemin(soil, plant, other=None):
    """Recolour of the outdoor set: soil -> (h, s, v-scale), grass and
    leaves -> (h, s-scale, v-scale)."""
    def f(h, s, v):
        if 60 <= h < 170 and s > 0.2:
            return plant[0] + (h - 110) * 0.15, s * plant[1], v * plant[2]
        if 10 <= h < 60:
            return soil[0] + (h - 30) * 0.2, soil[1], v * soil[2]
        return other(h, s, v) if other else None
    return f


def metal(hue, sat, val, accent):
    def f(h, s, v):
        if 40 <= h < 70 and s > 0.5:              # hazard yellow
            return accent, s, v
        if 80 <= h < 170:                          # toxic green
            return accent + 20, s, v
        return hue + (h % 30) * 0.2, max(s, 0.1) * sat, min(1, v * val)
    return f


TEMALAR = {
    'dusus': {
        'zemin': zemin((18, 0.45, 0.6), (28, 0.5, 0.55)), 'metal': metal(220, 0.5, 0.85, 18),
        'kapak': (['7a6448', '54402e', '2e2016', '160c06'], 4, 'yanik'),
        'su': lambda h, s, v: (220, s * 0.6, v * 0.45),
        'lav': ['ffffd0', 'ffd060', 'ff8020', 'd03810', '801808', '300804'],
        'titrek': (255, 150, 60), 'buz': ['f0f6ff', 'c0d4ec', '8098c0', '303c58']},
    'karantina': {
        'zemin': zemin((250, 0.12, 0.45), (280, 0.4, 0.5)), 'metal': metal(235, 0.45, 0.85, 40),
        'kapak': (['6a6e80', '44485a', '2a2c38', '14141c'], 3, 'islak'),
        'su': lambda h, s, v: (230, s * 0.4, v * 0.5),
        'lav': ['f0ffe0', 'd0ff70', '90e020', '50a010', '206008', '0a3004'],
        'titrek': (190, 255, 120), 'buz': ['f0f6ff', 'c0d4ec', '8098c0', '303c58']},
    'kanal': {
        'zemin': zemin((70, 0.3, 0.38), (95, 0.6, 0.5)), 'metal': metal(150, 0.35, 0.72, 50),
        'kapak': (['7a8a5a', '56663c', '384426', '1c2412'], 3, 'yosun'),
        'su': lambda h, s, v: (95, s * 0.8, v * 0.55),
        'lav': ['ffe0ff', 'f090ff', 'c040e0', '8020a0', '401060', '200830'],
        'titrek': (220, 140, 255), 'buz': ['f0f6ff', 'c0d4ec', '8098c0', '303c58']},
    'batik': {
        'zemin': zemin((195, 0.35, 0.5), (165, 0.7, 0.7)), 'metal': metal(185, 0.5, 0.8, 30),
        'kapak': (['ff9a8a', 'd0605a', '3a8a7a', '1a3a44'], 4, 'mercan'),
        'su': lambda h, s, v: (200, s, v * 0.85),
        'lav': ['e0ffff', '90f0ff', '40c8f0', '1880c0', '0a4080', '041838'],
        'titrek': (120, 240, 255), 'buz': ['e0fffa', 'a0e8e0', '60b0b8', '204858']},
    'magara': {
        'zemin': zemin((270, 0.4, 0.45), (300, 0.6, 0.7)), 'metal': metal(265, 0.4, 0.8, 320),
        'kapak': (['e0b0ff', 'a070e0', '6040a0', '2a1850'], 4, 'kristal'),
        'su': lambda h, s, v: (275, s * 0.8, v * 0.5),
        'lav': ['ffe8ff', 'ffa0f0', 'ff50c0', 'c01890', '600848', '300424'],
        'titrek': (255, 120, 230), 'buz': ['f8f0ff', 'd8c0f8', 'a080d8', '402860']},
    'yaban': {
        'zemin': zemin((300, 0.35, 0.4), (120, 1.1, 0.85)), 'metal': metal(140, 0.4, 0.75, 300),
        'kapak': (['c0ff60', '70d030', '308a28', '0e3a1a'], 5, 'kovan'),
        'su': lambda h, s, v: (170, s * 0.9, v * 0.6),
        'lav': ['ffffe0', 'f0ff80', 'b0f030', '60b010', '206008', '0a2804'],
        'titrek': (200, 255, 90), 'buz': ['e8fff0', 'b0f0c8', '60b080', '205030']},
    'kalinti': {
        'zemin': zemin((24, 0.5, 0.95), (40, 0.4, 0.9)), 'metal': metal(190, 0.35, 0.9, 175),
        'kapak': (['ffe0b0', 'e8b878', 'b8804a', '6a4020'], 5, 'kum'),
        'su': lambda h, s, v: (190, s * 0.8, v * 0.8),
        'lav': ['ffffff', 'c0ffff', '60e8ff', '20a0e0', '1060a0', '082850'],
        'titrek': (100, 230, 255), 'buz': ['f0faff', 'c0e4f8', '80b0d8', '304868']},
    'asansor': {
        'zemin': zemin((220, 0.15, 0.6), (200, 0.3, 0.8)), 'metal': metal(25, 0.25, 1.0, 18),
        'kapak': (['ffffff', 'e0e4ea', 'b0b8c4', '5a6070'], 3, 'panel'),
        'su': lambda h, s, v: (190, s, v),
        'lav': ['ffffff', 'ffe0c0', 'ffa060', 'e05020', '902008', '400a04'],
        'titrek': (255, 180, 100), 'buz': ['f0faff', 'c0e4f8', '80b0d8', '304868']},
    'anagemi': {
        'zemin': zemin((300, 0.35, 0.35), (320, 0.7, 0.7)), 'metal': metal(228, 0.6, 0.75, 25),
        'kapak': (['ff9ad8', 'c050a0', '6a2068', '2a0a30'], 4, 'kovan'),
        'su': lambda h, s, v: (290, s * 0.8, v * 0.5),
        'lav': ['ffffff', 'ffd0f0', 'ff70c8', 'd02090', '700850', '300420'],
        'titrek': (255, 110, 200), 'buz': ['ffe8f8', 'f0b0e0', 'c060a8', '501040']},
    'kalp': {
        'zemin': zemin((350, 0.55, 0.38), (355, 0.8, 0.6)), 'metal': metal(345, 0.5, 0.6, 15),
        'kapak': (['ff8a8a', 'd03a4a', '701428', '2a0610'], 5, 'kovan'),
        'su': lambda h, s, v: (355, s * 0.9, v * 0.5),
        'lav': ['ffffff', 'ffd0c0', 'ff7050', 'e02020', '900810', '400408'],
        'titrek': (255, 90, 90), 'buz': ['ffe8e8', 'f0b0b0', 'c06060', '501010']},
}

_eski_cap = K.cap


def cap(soil, pal, thick, desen, rnd, edge=None):
    """The v2 painter, plus the new top patterns."""
    yeni = desen in ('kovan', 'yanik', 'islak', 'mercan', 'kristal')
    im = _eski_cap(soil, pal, thick, 'yosun' if desen in ('kovan', 'mercan') else
                   ('kum' if desen == 'yanik' else ('panel' if desen == 'islak' else desen if not yeni else 'kar')),
                   rnd, edge)
    if not yeni:
        return im
    px = im.load()
    light, mid, dark, line = [K.hexc(c) for c in pal]
    for x in range(T):
        if edge == 'sol' and x < 1 or edge == 'sag' and x > 14:
            continue
        r = rnd.random()
        if desen == 'kovan':
            # tendrils hanging down and glowing pustules
            if r < 0.22:
                for y in range(thick, min(T, thick + rnd.randint(2, 6))):
                    px[x, y] = dark + (255,)
            if r > 0.86 and x < T - 1:
                px[x, 1] = (255, 250, 210, 255)
                px[x, 2] = light + (255,)
        elif desen == 'yanik':
            if r < 0.12:
                px[x, 0] = (255, 150, 50, 255)        # an ember
            elif r < 0.25:
                px[x, 0] = (0, 0, 0, 0)               # burnt away
        elif desen == 'islak':
            if 0.3 < r < 0.42:
                px[x, 1] = (150, 170, 210, 255)       # a puddle's shine
        elif desen == 'mercan':
            if r < 0.18:
                px[x, 0] = (255, 120, 110, 255)
                if x > 0:
                    px[x - 1, 1] = (255, 160, 140, 255)
        elif desen == 'kristal':
            if r < 0.14:
                h = rnd.randint(2, 4)
                for y in range(max(0, 0), h):
                    px[x, y] = (240, 210, 255, 255) if y == 0 else light + (255,)
    return im


def karolar(adlar):
    K.cap = cap
    for n in adlar:
        K.THEMES[n] = TEMALAR[n]
        K.build_theme(n)
    K.cap = _eski_cap


# ------------------------------------------------------------ backgrounds --

def kaydet(out, ad, im):
    im.save(os.path.join(out, ad + '.png'))


def meteorlar(w, h, n, seed):
    """Falling meteors: bright heads with long glowing tails (one layer)."""
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    rnd = random.Random(seed)
    for _ in range(n):
        x, y = rnd.randrange(w), rnd.randrange(h // 2)
        L = rnd.randint(18, 40)
        for i in range(L):
            a = int(200 * (1 - i / L))
            c = (255, 200 - i * 3, 120 - i * 2, a)
            d.point((x - i, y - i // 2), fill=c)
            if i < L // 3:
                d.point((x - i, y - i // 2 + 1), fill=(255, 140, 60, a // 2))
        d.point((x, y), fill=(255, 255, 230, 255))
        d.point((x + 1, y), fill=(255, 240, 200, 200))
    return im


def pencereler(im, seed, renk='ffd890', yogun=0.06):
    """Lit windows on dark building silhouettes."""
    im = im.copy()
    px = im.load()
    rnd = random.Random(seed)
    c = K.hexc(renk)
    for y in range(2, im.height - 2, 4):
        for x in range(1, im.width - 2, 3):
            if px[x, y][3] > 200 and px[x, y - 3][3] > 200 and rnd.random() < yogun:
                px[x, y] = c + (255,)
                px[x + 1, y] = c + (255,)
    return im


def dusus(out):
    gok = A.grad(426, 240, [(0, '06060f'), (0.45, '141028'), (0.8, '3a1420'), (1, '6a2018')])
    A.stars(gok, 120, 11, 130)
    kaydet(out, 'dusus_gok', gok)
    kaydet(out, 'dusus_meteor', meteorlar(426, 140, 5, 4))
    tepe = A.hsv_map(Image.open(os.path.join(ASSETS, 'bg', 'daglar.png')).convert('RGBA'),
                     lambda h, s, v: (250, s * 0.4, v * 0.32))
    kaydet(out, 'dusus_dag', tepe)
    orman = A.hsv_map(Image.open(os.path.join(ASSETS, 'bg', 'tepeler.png')).convert('RGBA'),
                      lambda h, s, v: (8 + (h % 20) * 0.5, min(1, s * 0.8 + 0.2), v * 0.4))
    # fires glow along the far tree line
    d = ImageDraw.Draw(orman)
    rnd = random.Random(8)
    for _ in range(9):
        x = rnd.randrange(orman.width)
        for r, a in ((9, 60), (6, 110), (3, 200)):
            d.ellipse([x - r, 20 - r // 2, x + r, 20 + r // 2], fill=(255, 120, 40, a))
    kaydet(out, 'dusus_orman', orman)


def karantina(out):
    gok = A.hsv_map(src('sanayi_bg'), lambda h, s, v: (250, s * 0.4, v * 0.42))
    kaydet(out, 'karantina_gok', A.pad_top(gok.resize((426, 240)), 240))
    uzak = A.tint(src('sanayi_uzak'), '1a1a2c', '2c2c46')
    kaydet(out, 'karantina_uzak', pencereler(A.tile_w(uzak, 426), 3, 'c8a0ff', 0.04))
    bina = A.tint(src('sanayi_bina'), '10101a', '22223a')
    kaydet(out, 'karantina_bina', pencereler(A.tile_w(bina, 544), 5, 'ffd890', 0.05))
    # violet hive growth creeping over the rooftops
    yesil = Image.new('RGBA', (544, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(yesil)
    rnd = random.Random(2)
    for _ in range(40):
        x, y, r = rnd.randrange(544), rnd.randrange(10, 40), rnd.randint(3, 9)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(90, 30, 110, 220))
        if rnd.random() < 0.3:
            d.point((x, y - r + 2), fill=(240, 160, 255, 255))
    kaydet(out, 'karantina_kovan', yesil)


def kanal(out):
    duvar = A.hsv_map(src('kanal_duvar'), lambda h, s, v: (95 + (h % 30) * 0.3, min(1, s * 0.9 + 0.15), min(1, v * 1.15 + 0.04)))
    kaydet(out, 'kanal_duvar', A.pad_top(duvar, 240, '060a04'))
    boru = A.hsv_map(src('kanal_boru'), lambda h, s, v: (40, 0.4, v * 0.6 + 0.08))
    kaydet(out, 'kanal_boru', boru)


def batik(out):
    # pixel art stays at 1x (same pixel size as the game); layers repeat
    kaydet(out, 'batik_su', src('deniz_bg').crop((0, 8, 288, 248)))
    orta = src('deniz_orta').crop((0, 128, 960, 384))
    kaydet(out, 'batik_kaya', A.hsv_map(orta, lambda h, s, v: (h, s, v * 0.75)))


def magara(out):
    kaydet(out, 'magara_bg', A.pad_top(src('magara_bg'), 240, 'auto'))
    kaydet(out, 'magara_orta', A.hsv_map(src('magara_orta'), lambda h, s, v: (h, s, v * 0.8)))


def siyah_saydam(im, esik=24):
    """The jungle layers are drawn on black: black -> transparent."""
    im = im.copy()
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a and r < esik and g < esik and b < esik:
                px[x, y] = (0, 0, 0, 0)
    return im


def yaban(out):
    k4 = src('orman_k4')
    kaydet(out, 'yaban_gok', k4.crop((0, 24, 288, 264)))
    kaydet(out, 'yaban_uzak', siyah_saydam(src('orman_k3').crop((0, 160, 576, 400))))
    kaydet(out, 'yaban_orta', siyah_saydam(A.hsv_map(src('orman_k2').crop((0, 300, 1152, 540)),
                                                     lambda h, s, v: (h, s, v * 0.85))))


def duzle(im, renkler, kenar):
    """v3.7: a dithered silhouette -> flat bands of `renkler` (light to dark,
    by the smoothed brightness and the depth under the top edge), a lit rim
    along the top. Keeps the shape (alpha)."""
    im = im.convert('RGBA')
    w, h = im.size
    px = im.load()
    lum = [[0.0] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            lum[y][x] = (r * 0.3 + g * 0.59 + b * 0.11) if a else -1
    pal = [K.hexc(c) for c in renkler]
    rim = K.hexc(kenar)
    out = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    po = out.load()
    for x in range(w):
        ust = None
        for y in range(h):
            if px[x, y][3] < 128:
                ust = None
                continue
            if ust is None:
                ust = y
            # 5x5 average of the brightness (ignores the dither)
            t = n = 0
            for yy in range(max(0, y - 2), min(h, y + 3)):
                for xx in range(max(0, x - 2), min(w, x + 3)):
                    if lum[yy][xx] >= 0:
                        t += lum[yy][xx]
                        n += 1
            l = t / max(1, n) / 255.0
            derin = min(1.0, (y - ust) / 60.0)
            k = (1.0 - l) * 0.6 + derin * 0.6
            i = max(0, min(len(pal) - 1, int(k * len(pal))))
            c = rim if y - ust < 1 else pal[i]
            po[x, y] = c + (255,)
    return out


def kalinti(out):
    kaydet(out, 'kalinti_gok', src('col2_gok').crop((0, 50, 448, 290)))
    # v3.7: the canyon art is dithered in two far-apart colours; recoloured
    # that showed as pink-green grain - smooth it into flat sandstone bands
    kaydet(out, 'kalinti_uzak', duzle(src('kanyon_uzak'), ['b8a0a8', 'a08890', '86707c', '6c5a68'], 'e0ccc8'))
    kaydet(out, 'kalinti_orta', duzle(src('kanyon_orta'), ['a0684a', '86543c', '6c4230', '503024'], 'c89060'))
    # the ancient towers of the first visitors: dark monoliths with glyphs
    kule = Image.new('RGBA', (426, 160), (0, 0, 0, 0))
    d = ImageDraw.Draw(kule)
    rnd = random.Random(17)
    for x in range(20, 426, 70):
        w, h = rnd.randint(14, 24), rnd.randint(70, 140)
        d.polygon([(x, 160), (x + 3, 160 - h), (x + w - 3, 160 - h), (x + w, 160)], fill=(60, 40, 70, 255))
        for gy in range(160 - h + 10, 150, 12):
            if rnd.random() < 0.6:
                d.rectangle([x + w // 2 - 1, gy, x + w // 2 + 1, gy + 4], fill=(110, 230, 255, 255))
    kaydet(out, 'kalinti_kule', kule)


def asansor(out):
    # v3.7: the sky was nearly black - lift it and add a soft nebula
    gok = A.hsv_map(A.pad_top(src('uzay3_bg'), 240, 'auto'), lambda h, s, v: (h, s, min(1.0, v * 1.4 + 0.05)))
    neb = Image.new('RGBA', gok.size, (0, 0, 0, 0))
    pn = neb.load()
    rnd = random.Random(18)
    bulutlar = [(rnd.uniform(0, gok.width), rnd.uniform(20, 200), rnd.uniform(40, 90),
                 rnd.choice([(90, 60, 170), (50, 90, 170), (140, 60, 140)])) for _ in range(6)]
    for y in range(gok.height):
        for x in range(gok.width):
            a = 0.0
            col = (0, 0, 0)
            for bx, by, r, c in bulutlar:
                for ox in (-gok.width, 0, gok.width):          # wraps left-right
                    d = ((x - bx - ox) ** 2 + ((y - by) * 1.6) ** 2) ** 0.5 / r
                    if d < 1:
                        k = (1 - d) ** 2 * 0.45
                        if k > a:
                            a, col = k, c
            if a > 0.02:
                # stepped, so it stays pixel art
                pn[x, y] = col + (int(round(a * 4) / 4 * 255 * 0.6),)
    gok.alpha_composite(neb)
    kaydet(out, 'asansor_gok', gok)
    st = src('uzay3_yildiz')
    yildiz = Image.new('RGBA', (272, 240), (0, 0, 0, 0))
    yildiz.alpha_composite(st, (0, 0))
    yildiz.alpha_composite(st.crop((0, 0, 272, 80)), (0, 160))
    kaydet(out, 'asansor_yildiz', yildiz)
    kaydet(out, 'asansor_gezegen', A.pad_top(src('uzay3_gezegen'), 240))
    # the elevator's cable, lit every few metres, running up and down
    kablo = Image.new('RGBA', (426, 240), (0, 0, 0, 0))
    d = ImageDraw.Draw(kablo)
    for x in (300, 312):
        d.rectangle([x, 0, x + 3, 240], fill=(40, 46, 60, 255))
        d.line([x + 1, 0, x + 1, 240], fill=(90, 100, 120, 255))
    for y in range(6, 240, 30):
        d.rectangle([298, y, 317, y + 2], fill=(60, 66, 80, 255))
        d.point((307, y + 1), fill=(255, 180, 90, 255))
    # v3.7: the elevator's trusses either side (it looked empty): two lattice
    # towers with lit windows; they repeat up and down with the cable
    for x0, w, koyu, isik in ((268, 16, (48, 54, 72), (120, 200, 255)), (330, 16, (48, 54, 72), (120, 200, 255)),
                              (70, 10, (34, 38, 54), (90, 150, 200)), (150, 8, (30, 34, 48), (255, 170, 90))):
        d.rectangle([x0, 0, x0 + 1, 240], fill=koyu)
        d.rectangle([x0 + w - 2, 0, x0 + w - 1, 240], fill=koyu)
        for y in range(0, 240, w):
            d.line([x0, y, x0 + w - 1, y + w], fill=koyu)
            d.line([x0 + w - 1, y, x0, y + w], fill=koyu)
            d.line([x0, y, x0 + w - 1, y], fill=koyu)
        for y in range(w // 2, 240, w * 3):
            d.rectangle([x0 + w // 2 - 1, y, x0 + w // 2, y + 1], fill=isik)
    kaydet(out, 'asansor_kablo', kablo)


def anagemi(out):
    p = A.tile_w(src('zone_arka2'), 432)
    p = Image.new('RGBA', (432, 112), (0, 0, 0, 0)).copy() if p is None else p
    duvar = Image.new('RGBA', (432, 240), (6, 6, 20, 255))
    for y in range(0, 240, 112):
        duvar.alpha_composite(p, (0, y))
    duvar = A.hsv_map(duvar, lambda h, s, v: (h + 40 if 180 < h < 260 else h, s, v * 0.55))
    kaydet(out, 'anagemi_duvar', duvar)
    yapi = A.hsv_map(src('yabanci_yapi'), lambda h, s, v: (300, min(1, s + 0.3), v * 0.9 + 0.05))
    kaydet(out, 'anagemi_yapi', yapi)


def kalp(out):
    bg = A.hsv_map(src('yabanci_bg'), lambda h, s, v: (350 + (h % 20) * 0.2, min(1, s * 1.3 + 0.2), v * 0.95))
    kaydet(out, 'kalp_duvar', A.pad_top(bg, 240, '0c0204'))
    yapi = A.hsv_map(src('yabanci_yapi'), lambda h, s, v: (355, min(1, s + 0.4), v * 0.75 + 0.04))
    kaydet(out, 'kalp_yapi', yapi)
    # veins pulsing in the dark
    dam = Image.new('RGBA', (426, 240), (0, 0, 0, 0))
    d = ImageDraw.Draw(dam)
    rnd = random.Random(20)
    for _ in range(14):
        x, y = rnd.randrange(426), rnd.randrange(240)
        for i in range(30):
            nx, ny = x + rnd.randint(-6, 6), y + rnd.randint(2, 8)
            d.line([x, y, nx, ny], fill=(160, 20, 40, 160), width=2)
            x, y = nx, ny
    kaydet(out, 'kalp_damar', dam)


ARKA = {'dusus': dusus, 'karantina': karantina, 'kanal': kanal, 'batik': batik, 'magara': magara,
        'yaban': yaban, 'kalinti': kalinti, 'asansor': asansor, 'anagemi': anagemi, 'kalp': kalp}


def build(adlar=None):
    adlar = adlar or list(TEMALAR)
    karolar(adlar)
    for n in adlar:
        out = os.path.join(ASSETS, n, 'bg')
        os.makedirs(out, exist_ok=True)
        ARKA[n](out)
    print('asama2_temalar:', ', '.join(adlar))


if __name__ == '__main__':
    build(sys.argv[1:] or None)
