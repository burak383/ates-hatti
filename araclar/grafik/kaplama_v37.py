"""v3.7: every theme's own "metal" floor ("%" in the level files).

Until v3.6 all the themes' metal tiles were the factory's hazard-striped
plate recoloured, so the train roof, the sewers, the sunken base, the
space elevator and the mothership all stood on the same grey grid. Here
each theme gets its own floor, painted from scratch (16x16, seamless left
to right; the block also stacks top to bottom):

  tren      rusty roof plates of the armoured train, rivet rows
  uzay      light hull panels with seams and a blue light strip
  cekirdek  black machine plates, glowing red circuit traces
  karantina concrete slabs, yellow-black quarantine paint, cracks
  kanal     wet stone bricks, slime and moss on top
  batik     corroded teal plates, barnacles and coral on top
  asansor   brushed steel with a lit groove
  anagemi   purple alien chitin plates with glowing veins
  kalp      red flesh membrane, pulsing veins
  magara    violet rock with crystal shards
  dusus     scorched wreck plates, embers
  kalinti   sandstone blocks with carved marks
  yaban     dark root-wood with moss

Writes over metal_ust, metal_ust_sol, metal_ust_sag and metal_blok in
assets/<tema>/tiles.png (the rest of the sheet stays). Also repaints the
liquids (lav_ust / lav: lava, acid, slime) of every v2 / stage-2 theme:
rolling blobs and bubbles instead of diagonal stripes.

    python3 kaplama_v37.py [tema ...]      (after karolar_v2 / asama2_temalar)
"""
import json
import os
import random
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, '..', '..', 'assets')
T = 16


def hx(s):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def mul(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def mix(a, b, k):
    return tuple(int(a[i] + (b[i] - a[i]) * k) for i in range(3))


class Tuval:
    """A 16x16 tile being painted (wraps left-right so the floor is seamless)."""

    def __init__(self, renk):
        self.im = Image.new('RGBA', (T, T), renk + (255,))
        self.px = self.im.load()

    def nokta(self, x, y, c, a=255):
        if 0 <= y < T:
            self.px[x % T, y] = c + (a,)

    def al(self, x, y):
        return self.px[x % T, y][:3]

    def golge(self, x, y, k):
        if 0 <= y < T:
            self.nokta(x, y, mul(self.al(x, y), k))

    def yatay(self, y, c, x0=0, x1=T):
        for x in range(x0, x1):
            self.nokta(x, y, c)

    def dikey(self, x, c, y0=0, y1=T):
        for y in range(y0, y1):
            self.nokta(x, y, c)

    def doku(self, rnd, oran, k_lo, k_hi, y0=0, y1=T):
        """Grain: a share of the pixels a little darker or lighter."""
        for y in range(y0, y1):
            for x in range(T):
                if rnd.random() < oran:
                    self.golge(x, y, rnd.uniform(k_lo, k_hi))


# ---------------------------------------------------------------- styles --
# Each painter makes the BLOCK (stacks) and the TOP (block + the walking
# surface on rows 0-3). p: the theme's palette.

def levha(p, rnd, ust):
    """Plates with seams and rivets (tren, uzay, asansor, dusus, batik)."""
    t = Tuval(p['govde'])
    t.doku(rnd, 0.22, 0.88, 1.1)
    # plate seams: one vertical, one horizontal
    sx = p.get('dikis_x', 10)
    t.dikey(sx, p['koyu'])
    t.dikey(sx + 1, p['acik'])
    t.yatay(15, p['koyu'])
    t.yatay(0, mul(p['govde'], 1.12))
    for x, y in ((2, 3), (7, 3), (13, 3), (2, 12), (7, 12), (13, 12)):
        if abs(x - sx) > 1:
            t.nokta(x, y, p['acik'])
            t.nokta(x, y + 1, p['koyu'])
    if p.get('serit'):                       # a light strip along the plate
        for x in range(T):
            t.nokta(x, 8, p['serit'] if x % 4 else mul(p['serit'], 0.7))
            t.nokta(x, 9, mul(p['serit'], 0.55))
    if p.get('pas'):                         # rust streaks
        for _ in range(3):
            x, y = rnd.randint(0, 15), rnd.randint(4, 12)
            for k in range(rnd.randint(2, 4)):
                t.nokta(x, y + k, mix(t.al(x, y + k), p['pas'], 0.6))
    if ust:
        _ust_kenar(t, p, rnd)
    return t.im


def tugla(p, rnd, ust):
    """Bricks / blocks in courses (kanal, kalinti)."""
    t = Tuval(p['govde'])
    t.doku(rnd, 0.3, 0.85, 1.12)
    for y in (7, 15):
        t.yatay(y, p['koyu'])
    for y in (0, 8):
        t.yatay(y, mul(p['govde'], 1.15))
    for x, (y0, y1) in ((4, (0, 7)), (12, (8, 15))):
        t.dikey(x, p['koyu'], y0, y1)
        t.dikey(x + 1, mul(p['govde'], 1.12), y0, y1)
    if p.get('oyma'):                        # carved marks on the blocks
        for x, y in ((8, 3), (1, 11)):
            t.nokta(x, y, p['koyu']); t.nokta(x + 1, y, p['koyu']); t.nokta(x + 1, y + 1, p['koyu'])
            t.nokta(x + 2, y + 1, p['koyu']); t.nokta(x, y + 2, p['koyu'])
    if p.get('yosun'):                       # damp: dark streaks under the joints
        for x in (2, 9, 14):
            for k in range(rnd.randint(1, 3)):
                t.nokta(x, 8 + k, mix(t.al(x, 8 + k), p['yosun'], 0.5))
    if ust:
        _ust_kenar(t, p, rnd)
    return t.im


def beton(p, rnd, ust):
    """Concrete slab with cracks (karantina)."""
    t = Tuval(p['govde'])
    t.doku(rnd, 0.45, 0.9, 1.08)
    t.dikey(11, p['koyu'])
    t.yatay(15, p['koyu'])
    # a crack
    x, y = 3, 5
    for _ in range(7):
        t.nokta(x, y, p['koyu'])
        x += rnd.choice((0, 1)); y += 1
    if ust:
        _ust_kenar(t, p, rnd)
    return t.im


def devre(p, rnd, ust):
    """Black machine plates with glowing traces (cekirdek)."""
    t = Tuval(p['govde'])
    t.doku(rnd, 0.15, 0.85, 1.15)
    t.dikey(0, p['koyu'])
    t.yatay(15, p['koyu'])
    isik = p['isik']
    # traces: a line that turns, with pads
    for (x0, y0, x1, y1) in ((2, 6, 9, 6), (9, 6, 9, 11), (9, 11, 15, 11), (0, 11, 3, 11), (12, 3, 12, 6)):
        for x in range(min(x0, x1), max(x0, x1) + 1):
            for y in range(min(y0, y1), max(y0, y1) + 1):
                t.nokta(x, y, mul(isik, 0.75))
    for x, y in ((2, 6), (12, 3), (3, 11)):
        t.nokta(x, y, isik)
        t.nokta(x, y - 1, mix(isik, (255, 255, 255), 0.4))
    if ust:
        _ust_kenar(t, p, rnd)
    return t.im


def organik(p, rnd, ust):
    """Chitin plates or flesh with veins (anagemi, kalp)."""
    t = Tuval(p['govde'])
    # soft lumps: a darker rim around rounded plates
    for y in range(T):
        for x in range(T):
            dx = (x % 8) - 3.5
            dy = (y % 8) - 3.5
            d = (dx * dx + dy * dy) ** 0.5
            if d > 3.8:
                t.golge(x, y, 0.7)
            elif d < 1.6:
                t.golge(x, y, 1.15)
    t.doku(rnd, 0.2, 0.9, 1.1)
    # veins
    x = rnd.randint(0, 15)
    for y in range(4, T):
        t.nokta(x, y, p['damar'])
        x += rnd.choice((-1, 0, 1))
    if ust:
        _ust_kenar(t, p, rnd)
    return t.im


def kaya(p, rnd, ust):
    """Rock with crystals or roots (magara, yaban)."""
    t = Tuval(p['govde'])
    t.doku(rnd, 0.5, 0.8, 1.15)
    # cracks between stones
    for (x, y) in ((0, 6), (5, 12), (10, 4)):
        for k in range(5):
            t.nokta(x + k, y + (k % 2), p['koyu'])
    if p.get('kristal'):
        for x0, y0 in ((3, 9), (12, 12)):
            for k in range(3):
                t.nokta(x0, y0 - k, p['kristal'] if k else mul(p['kristal'], 0.7))
            t.nokta(x0 + 1, y0, mul(p['kristal'], 0.6))
            t.nokta(x0, y0 - 3, (255, 245, 255))
    if p.get('kok'):
        x = 2
        for y in range(3, T):
            t.nokta(x, y, p['kok'])
            t.nokta(x + 1, y, mul(p['kok'], 0.7))
            x = (x + rnd.choice((0, 0, 1))) % T
    if ust:
        _ust_kenar(t, p, rnd)
    return t.im


def _ust_kenar(t, p, rnd):
    """The walking surface: a lit lip on rows 0-3 in the theme's own way."""
    kenar = p['kenar']
    for x in range(T):
        t.nokta(x, 0, mix(kenar, (255, 255, 255), 0.35))
        t.nokta(x, 1, kenar)
        t.nokta(x, 2, mul(kenar, 0.8))
        t.nokta(x, 3, mul(p['koyu'], 0.9))
    tur = p.get('ust')
    if tur == 'serit':                    # quarantine paint: yellow / black
        for x in range(T):
            c = (235, 196, 40) if (x // 3) % 2 == 0 else (30, 26, 30)
            t.nokta(x, 1, c); t.nokta(x, 2, mul(c, 0.8))
    elif tur == 'sumuk':                  # slime dripping over the edge
        for x in range(T):
            if rnd.random() < 0.3:
                for y in range(3, 3 + rnd.randint(1, 4)):
                    t.nokta(x, y, mul(kenar, 0.85))
    elif tur == 'mercan':                 # barnacles and coral bits
        for x in range(T):
            r = rnd.random()
            if r < 0.15:
                t.nokta(x, 0, (255, 130, 120))
            elif r < 0.3:
                t.nokta(x, 0, (235, 230, 210))
    elif tur == 'kor':                    # embers in the burnt edge
        for x in range(T):
            if rnd.random() < 0.15:
                t.nokta(x, 1, (255, 150, 50))
            elif rnd.random() < 0.1:
                t.nokta(x, 0, (30, 20, 20))
    elif tur == 'isik':                   # a lit groove along the edge
        for x in range(T):
            t.nokta(x, 2, p['isik'] if x % 4 != 3 else mul(p['isik'], 0.6))
    elif tur == 'damar':                  # living edge: pulsing beads
        for x in range(T):
            if x % 5 == 2:
                t.nokta(x, 1, p['damar']); t.nokta(x, 0, mix(p['damar'], (255, 255, 255), 0.4))
    elif tur == 'yosun':
        for x in range(T):
            if rnd.random() < 0.45:
                t.nokta(x, 0, p['yosun'])
            if rnd.random() < 0.2:
                t.nokta(x, 3, p['yosun'])
    elif tur == 'kristal':
        for x in range(T):
            if rnd.random() < 0.18:
                t.nokta(x, 0, (240, 215, 255))


TEMALAR = {
    'tren': (levha, {'govde': hx('5a4038'), 'koyu': hx('2a1a18'), 'acik': hx('9a7060'),
                     'kenar': hx('8a6a58'), 'pas': hx('a0502a'), 'dikis_x': 7}),
    'uzay': (levha, {'govde': hx('8a94aa'), 'koyu': hx('3a4258'), 'acik': hx('d8e0f0'),
                     'kenar': hx('c8d2e6'), 'serit': hx('60c8ff'), 'ust': 'isik', 'isik': hx('70d8ff')}),
    'asansor': (levha, {'govde': hx('5c6478'), 'koyu': hx('22283a'), 'acik': hx('a8b2c8'),
                        'kenar': hx('9aa6c0'), 'ust': 'isik', 'isik': hx('ffb060'), 'dikis_x': 5}),
    'dusus': (levha, {'govde': hx('3a3034'), 'koyu': hx('161012'), 'acik': hx('6a5a5a'),
                      'kenar': hx('4a3a38'), 'pas': hx('5a2a18'), 'ust': 'kor'}),
    'batik': (levha, {'govde': hx('2e5a5c'), 'koyu': hx('0e2428'), 'acik': hx('5a9a96'),
                      'kenar': hx('4a807a'), 'pas': hx('7a6a40'), 'ust': 'mercan', 'dikis_x': 12}),
    'cekirdek': (devre, {'govde': hx('1e1a22'), 'koyu': hx('08060a'), 'kenar': hx('4a3a44'),
                         'isik': hx('ff3a40'), 'ust': 'isik'}),
    'karantina': (beton, {'govde': hx('6a6a70'), 'koyu': hx('2e2e36'), 'kenar': hx('8a8a90'),
                          'ust': 'serit'}),
    'kanal': (tugla, {'govde': hx('4a5444'), 'koyu': hx('1e2420'), 'kenar': hx('7aa040'),
                      'yosun': hx('4a7a2a'), 'ust': 'sumuk'}),
    'kalinti': (tugla, {'govde': hx('b08a5a'), 'koyu': hx('5a4028'), 'kenar': hx('d8b480'),
                        'oyma': True}),
    'anagemi': (organik, {'govde': hx('4a2a5a'), 'koyu': hx('1e0e26'), 'kenar': hx('7a4a8a'),
                          'damar': hx('d060ff'), 'ust': 'damar'}),
    'kalp': (organik, {'govde': hx('7a2030'), 'koyu': hx('2e0810'), 'kenar': hx('b04050'),
                       'damar': hx('ff7080'), 'ust': 'damar'}),
    'magara': (kaya, {'govde': hx('4a3a5e'), 'koyu': hx('1e1428'), 'kenar': hx('7a5a9a'),
                      'kristal': hx('c08aff'), 'ust': 'kristal'}),
    'yaban': (kaya, {'govde': hx('3a2a26'), 'koyu': hx('160e0c'), 'kenar': hx('4a7a30'),
                     'kok': hx('5a3a2a'), 'yosun': hx('6aa83a'), 'ust': 'yosun'}),
}


# ------------------------------------------------------------- liquids --
def sivi(pal, frame, top):
    """v3.7: lava / acid / slime: slow rolling blobs and rising bubbles
    (the v2 painter drew diagonal stripes that looked like a placeholder).
    Seamless in x and y; 4 frames."""
    import math
    pal = [hx(c) for c in pal]
    im = Image.new('RGBA', (T, T), (0, 0, 0, 0))
    px = im.load()
    f = frame * math.pi / 2
    tau = 2 * math.pi
    for y in range(T):
        for x in range(T):
            surf = 5 + 0.9 * math.sin(tau * x / 16 + f) + 0.5 * math.sin(tau * 2 * x / 16 - f) if top else -1
            if y < surf:
                continue
            d = y - surf
            heat = 0.55 + 0.26 * math.sin(tau * x / 16 + f) * math.cos(tau * y / 16 - f * 0.5) \
                + 0.16 * math.sin(tau * 2 * x / 16 - f + 1.3) * math.sin(tau * 2 * y / 16 + 0.7)
            if top and d < 1.0:
                c = pal[0]
            elif top and d < 2.2:
                c = pal[1]
            else:
                c = pal[min(5, 2 + int((1 - max(0.0, min(1.0, heat))) * 3.99))]
            px[x, y] = c + (255,)
    # bubbles rising in the top tile (a ring, then it pops on the surface)
    if top:
        for bx, faz in ((4, 0), (11, 2)):
            k = (frame + faz) % 4
            by = 13 - k * 3
            if k < 3:
                for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
                    if 0 <= by + dy < T and px[(bx + dx) % T, by + dy][3]:
                        px[(bx + dx) % T, by + dy] = pal[1] + (255,)
            else:
                for dx in (-1, 1):
                    yy = int(5 + 0.9 * math.sin(tau * (bx + dx) / 16 + f)) - 1
                    if 0 <= yy < T:
                        px[(bx + dx) % T, yy] = pal[0] + (255,)
    return im


def sivilar(adlar=None):
    import asama2_temalar as A2
    import karolar_v2 as K
    paletler = {n: c['lav'] for n, c in K.THEMES.items() if 'lav' in c}
    paletler.update({n: c['lav'] for n, c in A2.TEMALAR.items() if 'lav' in c})
    for ad in adlar or paletler:
        if ad not in paletler:
            continue
        yol = os.path.join(ASSETS, ad, 'tiles.png')
        sheet = Image.open(yol).convert('RGBA')
        index = json.load(open(os.path.join(ASSETS, ad, 'tiles.json')))
        for nm, top in (('lav_ust', True), ('lav', False)):
            t = index[nm]
            for fr in range(t['frames']):
                sheet.paste(Image.new('RGBA', (T, T), (0, 0, 0, 0)), ((t['x'] + fr) * T, t['y'] * T))
                sheet.paste(sivi(paletler[ad], fr, top), ((t['x'] + fr) * T, t['y'] * T))
        sheet.save(yol)
    print('kaplama_v37 sıvılar:', ', '.join(a for a in (adlar or paletler) if a in paletler))


def ucla(im, taraf):
    """The left / right end of a run: a dark side and a rounded corner."""
    im = im.copy()
    px = im.load()
    xs = (0, 1) if taraf == 'sol' else (15, 14)
    for y in range(T):
        c = px[xs[0], y]
        px[xs[0], y] = mul(c[:3], 0.55) + (255,)
        c = px[xs[1], y]
        px[xs[1], y] = mul(c[:3], 0.8) + (255,)
    px[xs[0], 0] = (0, 0, 0, 0)
    return im


def build(adlar=None):
    for ad in adlar or TEMALAR:
        boya, p = TEMALAR[ad]
        yol = os.path.join(ASSETS, ad, 'tiles.png')
        sheet = Image.open(yol).convert('RGBA')
        index = json.load(open(os.path.join(ASSETS, ad, 'tiles.json')))
        rnd = random.Random(sum(map(ord, ad)) * 31)

        def koy(nm, im):
            t = index[nm]
            sheet.paste(im, (t['x'] * T, t['y'] * T))

        ust = boya(p, rnd, True)
        koy('metal_ust', ust)
        koy('metal_ust_sol', ucla(ust, 'sol'))
        koy('metal_ust_sag', ucla(ust, 'sag'))
        koy('metal_blok', boya(p, random.Random(sum(map(ord, ad)) * 31), False))
        sheet.save(yol)
    print('kaplama_v37:', ', '.join(adlar or TEMALAR))


def onizle(adlar, yol):
    """Each theme's floor, 6 tiles wide and 3 high, side by side."""
    adlar = adlar or list(TEMALAR)
    out = Image.new('RGBA', (len(adlar) * 7 * T, 4 * T), (40, 40, 52, 255))
    for i, ad in enumerate(adlar):
        sheet = Image.open(os.path.join(ASSETS, ad, 'tiles.png')).convert('RGBA')
        index = json.load(open(os.path.join(ASSETS, ad, 'tiles.json')))

        def al(nm):
            t = index[nm]
            return sheet.crop((t['x'] * T, t['y'] * T, t['x'] * T + T, t['y'] * T + T))
        for x in range(6):
            nm = 'metal_ust_sol' if x == 0 else ('metal_ust_sag' if x == 5 else 'metal_ust')
            out.alpha_composite(al(nm), (i * 7 * T + x * T, T))
            for y in (2, 3):
                out.alpha_composite(al('metal_blok'), (i * 7 * T + x * T, y * T))
    out.resize((out.width * 2, out.height * 2), Image.NEAREST).save(yol)


if __name__ == '__main__':
    adlar = [a for a in sys.argv[1:] if not a.startswith('-')]
    build([a for a in adlar if a in TEMALAR] if adlar else None)
    sivilar(adlar or None)
    if '--onizle' in sys.argv:
        onizle(adlar, os.path.join(os.environ.get('TMPDIR', '/tmp'), 'kaplama_v37.png'))
