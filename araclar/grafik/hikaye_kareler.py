"""Comic panels for the story screens (v2.0), composed from the game's own
art (level backgrounds, sprites, the portraits of hikaye_portre.py) plus a
few CC0 pieces kept in kaynak/hikaye (Sideview Sci-Fi explosion, by Luis
Zuno / ansimuz).

A panel is at least 406x144 (what the screen shows); a wider or taller one
is panned slowly (Hikaye.SAHNE "kaydir").

Writes ../../assets/hikaye/k_<name>.png. Run after the levels' art
(hepsi.py) - it reads assets/.
"""
import json
import math
import os
import random

from PIL import Image, ImageDraw, ImageFont, ImageFilter

from piksel import hexc

HERE = os.path.dirname(os.path.abspath(__file__))
A = os.path.join(HERE, '..', '..', 'assets')
OUT = os.path.join(A, 'hikaye')
KAYNAK = os.path.join(HERE, 'kaynak', 'hikaye')
FONT = os.path.join(A, 'yazi', 'Jersey15-Regular.ttf')
W, H = 406, 144

_atlas = None
_index = None


def atlas():
    global _atlas, _index
    if _atlas is None:
        _atlas = Image.open(os.path.join(A, 'sprites.png')).convert('RGBA')
        _index = json.load(open(os.path.join(A, 'sprites.json')))
    return _atlas, _index


def sprite(key):
    sh, idx = atlas()
    x, y, w, h, ox, oy = idx[key]
    return sh.crop((x, y, x + w, y + h)), (ox, oy)


def koy(im, key, x, y, olcek=1, ayna=False, renk=None, alfa=1.0):
    """Paste a sprite with its origin at (x, y)."""
    sp, (ox, oy) = sprite(key)
    if ayna:
        sp = sp.transpose(Image.FLIP_LEFT_RIGHT)
        ox = sp.width - ox
    if renk is not None:
        sp = siluet(sp, renk)
    if alfa < 1.0:
        sp = saydam(sp, alfa)
    if olcek != 1:
        sp = sp.resize((sp.width * olcek, sp.height * olcek), Image.NEAREST)
        ox, oy = ox * olcek, oy * olcek
    im.alpha_composite(sp, (int(x - ox), int(y - oy)))


def resim(path, olcek=1):
    im = Image.open(path).convert('RGBA')
    if olcek != 1:
        im = im.resize((int(im.width * olcek), int(im.height * olcek)), Image.NEAREST)
    return im


def yapistir(im, src, x, y):
    im.alpha_composite(src, (int(x), int(y)))


def katman(im, path, y=0, x=0, karart=0.0, renk=None):
    """A background layer, repeated across the panel."""
    k = resim(path)
    if karart:
        k = koyulas(k, karart)
    if renk:
        k = boya(k, renk)
    xx = -((-x) % k.width) if x else 0
    while xx < im.width:
        im.alpha_composite(k, (xx, y))
        xx += k.width


def siluet(src, renk):
    out = Image.new('RGBA', src.size, renk + (0,))
    p = out.load()
    q = src.load()
    for yy in range(src.height):
        for xx in range(src.width):
            if q[xx, yy][3] > 0:
                p[xx, yy] = renk + (q[xx, yy][3],)
    return out


def saydam(src, a):
    s = src.copy()
    al = s.getchannel('A').point(lambda v: int(v * a))
    s.putalpha(al)
    return s


def koyulas(src, k):
    s = src.copy()
    p = s.load()
    for yy in range(s.height):
        for xx in range(s.width):
            r, g, b, a = p[xx, yy]
            p[xx, yy] = (int(r * (1 - k)), int(g * (1 - k)), int(b * (1 - k)), a)
    return s


def boya(src, renk, kuvvet=0.6):
    """Tint towards a colour (keeps light and dark)."""
    s = src.copy()
    p = s.load()
    for yy in range(s.height):
        for xx in range(s.width):
            r, g, b, a = p[xx, yy]
            v = (r * 0.3 + g * 0.59 + b * 0.11) / 255
            t = tuple(int(c * v * 1.3) for c in renk)
            p[xx, yy] = tuple(int(o * (1 - kuvvet) + min(255, n) * kuvvet) for o, n in zip((r, g, b), t)) + (a,)
    return s


def gradyan(w, h, ust, alt, adim=6):
    im = Image.new('RGBA', (w, h))
    p = im.load()
    for yy in range(h):
        for xx in range(w):
            u = yy / max(1, h - 1) + (0.04 if (xx + yy) % 2 else -0.04)
            q = round(max(0, min(1, u)) * adim) / adim
            p[xx, yy] = tuple(int(a + (b - a) * q) for a, b in zip(ust, alt)) + (255,)
    return im


def yildiz(im, n, tohum=1, y1=None):
    rnd = random.Random(tohum)
    d = ImageDraw.Draw(im)
    for _ in range(n):
        x, y = rnd.randint(0, im.width - 1), rnd.randint(0, (y1 or im.height) - 1)
        d.point((x, y), fill=rnd.choice([(255, 255, 255), (200, 210, 255), (255, 220, 200)]))


def metin(im, s, x, y, boy=16, renk=(255, 255, 255), golge=(10, 6, 16), orta=False):
    f = ImageFont.truetype(FONT, boy)
    d = ImageDraw.Draw(im)
    if orta:
        w = d.textlength(s, font=f)
        x -= w / 2
    if golge:
        d.text((x + 1, y + 1), s, font=f, fill=golge)
    d.text((x, y), s, font=f, fill=renk)


def kivilcim(im, x, y, r, tohum=3, n=30, renk=((255, 230, 120), (255, 140, 40), (230, 60, 30))):
    rnd = random.Random(tohum)
    d = ImageDraw.Draw(im)
    for _ in range(n):
        a = rnd.uniform(0, math.tau)
        rr = rnd.uniform(0, r)
        d.point((x + math.cos(a) * rr, y - abs(math.sin(a)) * rr * 1.4), fill=rnd.choice(renk))


_patlama = None


def patlama(im, x, y, kare=3, olcek=1.0):
    """A frame of the Sideview Sci-Fi explosion (CC0, ansimuz), centred."""
    global _patlama
    if _patlama is None:
        _patlama = Image.open(os.path.join(KAYNAK, 'patlama.png')).convert('RGBA')
    fw = _patlama.width // 9
    f = _patlama.crop((kare * fw, 0, (kare + 1) * fw, _patlama.height))
    if olcek != 1.0:
        f = f.resize((int(f.width * olcek), int(f.height * olcek)), Image.NEAREST)
    im.alpha_composite(f, (int(x - f.width / 2), int(y - f.height * 0.6)))


def ates_isigi(im, x, y, r, renk=(255, 120, 40), guc=0.5):
    p = im.load()
    for yy in range(max(0, int(y - r)), min(im.height, int(y + r))):
        for xx in range(max(0, int(x - r)), min(im.width, int(x + r))):
            d = math.hypot(xx - x, (yy - y) * 1.3) / r
            if d < 1:
                k = (1 - d) ** 2 * guc
                if (xx + yy) % 2 == 0:
                    k *= 0.85
                c = p[xx, yy]
                p[xx, yy] = tuple(min(255, int(c[i] + renk[i] * k)) for i in range(3)) + (c[3],)


def portre(ad, olcek=2):
    return resim(os.path.join(OUT, 'portre_%s.png' % ad), olcek)


def nokta_deseni(im, renk, aralik=4, alfa=40):
    """Comic halftone over a panel."""
    with Ortu(im) as d:
        for yy in range(0, im.height, aralik):
            for xx in range((yy // aralik) % 2 * (aralik // 2), im.width, aralik):
                d.point((xx, yy), fill=renk + (alfa,))


def hiz_cizgileri(im, cx, cy, renk=(255, 255, 255), n=40, tohum=5, alfa=70):
    rnd = random.Random(tohum)
    with Ortu(im) as d:
        for _ in range(n):
            a = rnd.uniform(0, math.tau)
            r0 = rnd.uniform(60, 110)
            r1 = r0 + rnd.uniform(40, 140)
            d.line([(cx + math.cos(a) * r0, cy + math.sin(a) * r0 * 0.6),
                    (cx + math.cos(a) * r1, cy + math.sin(a) * r1 * 0.6)], fill=renk + (alfa,))


def ekran(im, x, y, w, h, renk=(60, 220, 120), cerceve=(40, 44, 56)):
    """A monitor: frame, dark glass, scanlines in its colour."""
    d = ImageDraw.Draw(im)
    d.rectangle([x - 3, y - 3, x + w + 2, y + h + 2], fill=cerceve + (255,))
    d.rectangle([x - 3, y - 3, x + w + 2, y + h + 2], outline=(14, 10, 22, 255))
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=tuple(c // 9 for c in renk) + (255,))
    with Ortu(im) as o:
        for yy in range(y, y + h, 2):
            o.line([x, yy, x + w - 1, yy], fill=renk + (18,))
    return d


class Ortu:
    """Translucent drawing: shapes go on an overlay that is blended onto
    the panel when the 'with' block ends (PIL does not blend on RGBA)."""
    def __init__(self, im):
        self.im = im
        self.o = Image.new('RGBA', im.size, (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.o)

    def __enter__(self):
        return self.d

    def __exit__(self, *a):
        self.im.alpha_composite(self.o)


def kaydet(im, ad):
    os.makedirs(OUT, exist_ok=True)
    im.save(os.path.join(OUT, 'k_%s.png' % ad))
    return ad


# ================================================================ panels ==

def giris_gece():
    w = 446
    im = gradyan(w, H, (6, 6, 24), (60, 18, 40))
    yildiz(im, 70, 2, 80)
    # the machine eye in the sky, faint
    goz = portre('zihin', 2)
    goz = saydam(goz, 0.55)
    yapistir(im, goz, 250, -14)
    katman(im, os.path.join(A, 'bg', 'daglar.png'), y=56, karart=0.25, renk=(120, 60, 110))
    katman(im, os.path.join(A, 'bg', 'tepeler.png'), y=88, karart=0.45, renk=(90, 30, 50))
    # the burning outpost
    ates_isigi(im, 120, 120, 90, guc=0.7)
    for i, (x, k) in enumerate(((96, 2), (130, 4), (160, 3))):
        patlama(im, x, 128, k, 0.55 + i * 0.1)
    kivilcim(im, 130, 110, 60, 4, 70)
    koy(im, 'bayrak_0', 128, 132, 2, renk=(20, 8, 16))
    for x in range(200, w, 30):
        koy(im, 'e_1c_0', x + (x * 7) % 11, 140, 2, renk=(14, 8, 18))
    nokta_deseni(im, (255, 120, 60), 4, 26)
    return kaydet(im, 'giris_gece')


def giris_ordu():
    w = 466
    im = gradyan(w, H, (70, 14, 20), (16, 6, 12))
    katman(im, os.path.join(A, 'fabrika', 'bg', 'daglar.png'), y=30, karart=0.35, renk=(255, 80, 50))
    # searchlights
    with Ortu(im) as d:
        for x0, x1 in ((80, 20), (300, 380), (420, 330)):
            d.polygon([(x0, 140), (x1 - 18, 0), (x1 + 18, 0)], fill=(255, 220, 180, 22))
    # rows of marching machines: the back row dark red, the front row black
    rnd = random.Random(8)
    for row, (yy, renk, ol, ara) in enumerate(((104, (70, 16, 22), 1, 18), (144, (10, 4, 8), 2, 34))):
        for x in range(-10, w, ara):
            k = rnd.choice(['e_1c_0', 'e_1d_0', 'f_1c_0', 'e_1c_1'])
            koy(im, k, x + rnd.randint(-3, 3), yy, ol, renk=renk)
    for x in (100, 340):
        koy(im, 'mech_x', x, 112, 1, renk=(40, 10, 14))
    nokta_deseni(im, (255, 60, 40), 4, 20)
    return kaydet(im, 'giris_ordu')


def karargah():
    h = 154
    im = gradyan(W, h, (18, 26, 22), (6, 10, 8))
    d = ImageDraw.Draw(im)
    # wall of screens
    ekran(im, 12, 14, 120, 66)
    harita = resim(os.path.join(OUT, 'harita.png')).resize((120, 66), Image.NEAREST)
    harita = boya(harita, (60, 255, 140), 0.75)
    yapistir(im, harita, 12, 14)
    ekran(im, 12, 90, 56, 44, (255, 80, 60))
    # radar
    d.ellipse([20, 96, 60, 130], outline=(255, 90, 70, 200))
    d.line([40, 113, 58, 104], fill=(255, 160, 140, 255))
    ekran(im, 76, 90, 56, 44)
    for i in range(6):
        d.rectangle([80 + i * 8, 126 - (i * 9) % 26 - 6, 85 + i * 8, 128], fill=(60, 200, 110))
        d.line([80 + i * 8, 126 - (i * 9) % 26 - 6, 85 + i * 8, 126 - (i * 9) % 26 - 6], fill=(170, 255, 190))
    ekran(im, 290, 20, 104, 60, (90, 160, 255))
    metin(im, 'DEMİR ZİHİN', 296, 22, 15, (120, 190, 255), None)
    metin(im, 'AĞ: %98', 296, 40, 15, (255, 110, 100), None)
    metin(im, 'ATEŞ HATTI: 2', 296, 58, 15, (120, 190, 255), None)
    # the colonel
    p = portre('aksoy', 2)
    yapistir(im, p, 140, h - p.height)
    # console in front
    d.rectangle([0, h - 14, W, h], fill=(26, 30, 34, 255))
    d.line([0, h - 14, W, h - 14], fill=(70, 80, 86, 255))
    for x in range(10, W, 14):
        d.rectangle([x, h - 10, x + 6, h - 7], fill=((80, 255, 140) if x % 3 else (255, 200, 80)) + (255,))
    return kaydet(im, 'karargah')


def ikili():
    w = 426
    im = Image.new('RGBA', (w, H))
    d = ImageDraw.Draw(im)
    # split: red half, blue half, a diagonal cut
    d.polygon([(0, 0), (w * 0.56, 0), (w * 0.44, H), (0, H)], fill=(110, 20, 24))
    d.polygon([(w * 0.56, 0), (w, 0), (w, H), (w * 0.44, H)], fill=(22, 30, 120))
    hiz_cizgileri(im, w / 2, H / 2, (255, 255, 255), 50, 9, 50)
    d.line([(w * 0.56, 0), (w * 0.44, H)], fill=(255, 240, 220), width=3)
    k = portre('kizil', 2)
    m = portre('mavi', 2).transpose(Image.FLIP_LEFT_RIGHT)
    yapistir(im, k, 40, 0)
    yapistir(im, m, w - 40 - m.width, 0)
    metin(im, 'KIZIL', 74, 4, 24, (255, 200, 190))
    metin(im, 'MAVİ', w - 112, 4, 24, (200, 210, 255))
    nokta_deseni(im, (255, 255, 255), 4, 18)
    return kaydet(im, 'ikili')


def karakol_safak():
    w = 436
    im = gradyan(w, H, (255, 170, 110), (255, 220, 170))
    katman(im, os.path.join(A, 'bg', 'gok.png'), y=-60)
    katman(im, os.path.join(A, 'bg', 'daglar.png'), y=40)
    katman(im, os.path.join(A, 'bg', 'tepeler.png'), y=72)
    # ground, the tank's wreck smoking, the soldier with the flag
    d = ImageDraw.Draw(im)
    d.rectangle([0, 128, w, H], fill=(90, 60, 40))
    d.line([0, 128, w, 128], fill=(120, 200, 80))
    koy(im, 'boss_hull_x', 320, 130)
    for i in range(5):
        koy(im, 'duman_%d' % (i % 4), 330 + i * 6, 96 - i * 12, 1 + i // 2, alfa=0.45)
    koy(im, 'bayrak_1', 150, 128, 2)
    koy(im, 'pk_02_0', 120, 128, 2)
    return kaydet(im, 'karakol_safak')


def cip():
    im = gradyan(W, H, (8, 12, 20), (4, 6, 10))
    d = ImageDraw.Draw(im)
    # a glove holding a chip
    d.rectangle([40, 70, 150, 140], fill=(232, 232, 238, 255))
    d.rectangle([40, 70, 150, 140], outline=(14, 10, 22, 255))
    d.rectangle([60, 56, 130, 96], fill=(30, 90, 50, 255), outline=(14, 10, 22, 255))
    for x in range(64, 128, 6):
        d.line([x, 50, x, 56], fill=(220, 180, 70, 255))
        d.line([x, 96, x, 102], fill=(220, 180, 70, 255))
    d.rectangle([80, 66, 110, 86], fill=(20, 20, 26, 255))
    for i in range(6):
        d.line([62, 60 + i * 6, 78, 60 + i * 6], fill=(120, 220, 140, 255))
    # hologram: the factory as a cyan wireframe
    with Ortu(im) as o:
        o.polygon([(95, 64), (180, 8), (180, 132)], fill=(80, 255, 255, 26))
        cy = (120, 255, 255, 200)
        o.rectangle([200, 70, 380, 110], outline=cy)
        for i, x in enumerate((210, 240, 270)):
            o.rectangle([x, 28 + i * 6, x + 12, 70], outline=cy)
            o.line([x + 6, 20 + i * 6, x + 6, 28 + i * 6], fill=(120, 255, 255, 90))
        o.polygon([(300, 70), (330, 46), (360, 70)], outline=cy)
        for x in range(206, 380, 14):
            o.rectangle([x, 84, x + 6, 92], outline=(120, 255, 255, 120))
        o.line([200, 110, 380, 110], fill=cy)
        for yy in range(8, 132, 3):
            o.line([180, yy, 400, yy], fill=(0, 30, 40, 50))
    metin(im, 'ÜRETİM EMRİ: DEMİR FABRİKA', 196, 116, 16, (140, 255, 255))
    return kaydet(im, 'cip')


def fabrika_enkaz():
    w = 436
    im = gradyan(w, H, (60, 30, 30), (20, 10, 10))
    katman(im, os.path.join(A, 'fabrika', 'bg', 'gok.png'), y=-40, karart=0.3)
    katman(im, os.path.join(A, 'fabrika', 'bg', 'daglar.png'), y=20, karart=0.4)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 126, w, H], fill=(46, 40, 48))
    ates_isigi(im, 250, 110, 120, guc=0.6)
    koy(im, 'mech_x', 250, 128, 1)
    patlama(im, 210, 120, 4, 0.8)
    patlama(im, 300, 110, 2, 0.6)
    kivilcim(im, 250, 100, 80, 7, 80)
    koy(im, 'pk_02_0', 70, 126, 2)
    return kaydet(im, 'fabrika_enkaz')


def terminal_magma():
    im = gradyan(W, H, (10, 14, 10), (4, 6, 4))
    d = ekran(im, 14, 12, 220, 120, (90, 255, 120))
    satir = ['> ENERJİ KAYNAĞI SORGULANIYOR...', '> KAYNAK: PROJE MAGMA', '> DURUM: AKTİF  [GİZLİ]',
             '> ÇIKIŞ: %340', '> YETKİ: GENERAL K. DEMİRT##']
    for i, s in enumerate(satir):
        metin(im, s, 20, 16 + i * 18, 16, (110, 255, 140) if i != 2 else (255, 120, 100), None)
    ekran(im, 252, 12, 140, 120, (255, 120, 60))
    lav = gradyan(140, 120, (40, 6, 4), (255, 120, 30), 8)
    ates_isigi(lav, 70, 120, 90, guc=0.8)
    ld = ImageDraw.Draw(lav)
    ld.rectangle([50, 20, 90, 120], outline=(30, 20, 20), width=3)
    ld.ellipse([56, 40, 84, 70], fill=(255, 230, 150), outline=(30, 20, 20), width=2)
    yapistir(im, lav, 252, 12)
    nokta_deseni(im, (0, 0, 0), 2, 40)
    return kaydet(im, 'terminal_magma')


def reaktor_sonu():
    w = 436
    im = gradyan(w, H, (50, 8, 6), (12, 2, 2))
    katman(im, os.path.join(A, 'magma', 'bg', 'reaktor_doku.png'), y=-20, karart=0.5)
    d = ImageDraw.Draw(im)
    for x in range(0, w):
        y = 124 + int(math.sin(x * 0.12) * 2)
        d.line([x, y, x, H], fill=(255, 110 + (x * 7) % 40, 30))
    ates_isigi(im, 220, 124, 140, guc=0.4)
    koy(im, 'drake_bas_0_0', 230, 132, 2)
    for i in range(4):
        koy(im, 'duman_%d' % i, 200 + i * 14, 70 - i * 8, 2, alfa=0.6)
    koy(im, 'pk_02_0', 60, 118, 2)
    return kaydet(im, 'reaktor_sonu')


def sehir_harita():
    h = 154
    im = gradyan(W, h, (18, 26, 22), (6, 10, 8))
    ekran(im, 150, 10, 244, 132, (255, 90, 190))
    sehir = resim(os.path.join(A, 'neon', 'bg', 'cati_orta.png'))
    sehir = sehir.resize((244, int(sehir.height * 244 / sehir.width)), Image.NEAREST)
    yapistir(im, sehir.crop((0, max(0, sehir.height - 132), 244, sehir.height)), 150, 10)
    d = ImageDraw.Draw(im)
    rnd = random.Random(4)
    for _ in range(14):
        x, y = rnd.randint(160, 384), rnd.randint(40, 130)
        d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(255, 40, 40, 255))
    d.line([260, 20, 260, 132], fill=(255, 200, 230))
    metin(im, 'SİNYAL KAYNAĞI: KULE', 160, 14, 16, (255, 220, 240))
    p = portre('aksoy', 2)
    yapistir(im, p, 2, h - p.height)
    return kaydet(im, 'sehir_harita')


def cati_enkaz():
    w = 436
    im = Image.new('RGBA', (w, H))
    katman(im, os.path.join(A, 'neon', 'bg', 'cati_gok.png'), y=-60)
    katman(im, os.path.join(A, 'neon', 'bg', 'cati_uzak.png'), y=-20)
    katman(im, os.path.join(A, 'neon', 'bg', 'cati_orta.png'), y=10)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 126, w, H], fill=(52, 30, 92))
    d.line([0, 126, w, 126], fill=(185, 120, 203))
    ates_isigi(im, 280, 116, 110, guc=0.6)
    koy(im, 'akbaba_govde_1', 290, 128, 1)
    patlama(im, 300, 116, 5, 0.7)
    kivilcim(im, 290, 110, 60, 11, 60)
    koy(im, 'pm_02_0', 80, 126, 2)
    return kaydet(im, 'cati_enkaz')


def parazit():
    im = Image.new('RGBA', (W, H))
    p = im.load()
    rnd = random.Random(13)
    for y in range(H):
        bant = rnd.random() < 0.08
        kay = rnd.randint(-6, 6) if rnd.random() < 0.1 else 0
        for x in range(W):
            v = rnd.randint(20, 200)
            if bant:
                v = min(255, v + 60)
            p[(x + kay) % W, y] = (v, v, int(v * 1.05) if v < 243 else v, 255)
    # a face in the noise (the machine, though nobody knows yet)
    yuz = portre('zihin', 2)
    yuz = siluet(yuz, (10, 10, 14))
    yuz = saydam(yuz, 0.45)
    yapistir(im, yuz, W // 2 - yuz.width // 2, H // 2 - yuz.height // 2)
    metin(im, '...SİNYAL ZAYIF...', W // 2, 6, 16, (255, 80, 80), orta=True)
    return kaydet(im, 'parazit')


# ------------------------------------------------- levels 6-10, the end --

def _bg(tema, ad):
    return os.path.join(A, tema, 'bg', ad + '.png')


def _patron(ad, anim='Idle', kare=0):
    s = resim(os.path.join(A, 'v2', 'patron', ad, anim + '.png'))
    k = s.height
    return s.crop((kare * k, 0, kare * k + k, k))


def _yer(im, y, renk, ust):
    d = ImageDraw.Draw(im)
    d.rectangle([0, y, im.width, im.height], fill=renk)
    d.line([0, y, im.width, y], fill=ust)


def buzul_verici():
    w = 436
    im = Image.new('RGBA', (w, H))
    katman(im, _bg('buzul', 'kar_gok'), y=-40)
    katman(im, _bg('buzul', 'kar_dag'), y=-10, karart=0.2)
    _yer(im, 122, (214, 226, 240), (250, 252, 255))
    d = ImageDraw.Draw(im)
    # the relay mast, broken in two and burning
    k = (30, 34, 50)
    d.line([300, 122, 300, 70], fill=k, width=5)
    d.line([300, 70, 352, 112], fill=k, width=5)
    for y in range(78, 122, 8):
        d.line([294, y, 306, y + 6], fill=(70, 80, 100), width=2)
    d.polygon([(340, 104), (366, 96), (362, 112)], fill=(60, 66, 86))
    ates_isigi(im, 330, 100, 100, guc=0.6)
    patlama(im, 334, 108, 2, 0.8)
    patlama(im, 300, 76, 1, 0.5)
    for i in range(4):
        koy(im, 'duman_%d' % i, 320 + i * 8, 64 - i * 10, 2, alfa=0.55)
    koy(im, 'pk_02_0', 90, 122, 2)
    koy(im, 'pm_02_0', 130, 122, 2, ayna=True)
    return kaydet(im, 'buzul_verici')


def gizli_dosya():
    im = gradyan(W, H, (12, 14, 22), (4, 4, 8))
    ekran(im, 12, 10, 382, 124, (120, 200, 255))
    g = portre('general', 1)
    yapistir(im, g, 24, 22)
    d = ImageDraw.Draw(im)
    d.rectangle([24, 22, 24 + g.width - 1, 22 + g.height - 1], outline=(120, 200, 255))
    satir = ['PROJE: DEMİR ZİHİN', 'SAVAŞ YAPAY ZEKÂSI - ORDU MALI', 'SORUMLU: GEN. K. DEMİRTAŞ',
             'DURUM: KONTROL DIŞI', 'İTİRAZ: ALB. AKSOY (SUSTURULDU)']
    for i, t in enumerate(satir):
        metin(im, t, 110, 20 + i * 18, 16, (150, 220, 255) if i != 3 else (255, 110, 100), None)
    with Ortu(im) as o:
        o.rectangle([300, 16, 384, 46], outline=(255, 40, 40, 220), width=3)
    metin(im, 'GİZLİ', 342, 18, 24, (255, 60, 60), None, orta=True)
    return kaydet(im, 'gizli_dosya')


def rafineri_yangin():
    w = 436
    im = Image.new('RGBA', (w, H))
    katman(im, _bg('col', 'rafineri_gok'), y=-50)
    katman(im, _bg('col', 'rafineri_kule'), y=-6, karart=0.3)
    _yer(im, 124, (120, 80, 50), (220, 170, 110))
    for x, s in ((220, 1.1), (300, 0.9), (370, 1.2)):
        ates_isigi(im, x, 110, 90, guc=0.5)
        patlama(im, x, 116, 2, s * 0.8)
    kivilcim(im, 300, 100, 110, 4, 120)
    for i in range(6):
        koy(im, 'duman_%d' % (i % 4), 220 + i * 26, 50 - (i % 3) * 8, 3, alfa=0.5)
    koy(im, 'pk_02_0', 70, 124, 2)
    return kaydet(im, 'rafineri_yangin')


def general_ekran():
    im = gradyan(W, H, (30, 6, 10), (8, 2, 4))
    ekran(im, 90, 6, 226, 132, (255, 90, 80))
    g = portre('general', 2)
    yapistir(im, g, 203 - g.width // 2, 138 - g.height)
    with Ortu(im) as o:
        for yy in range(6, 138, 2):
            o.line([90, yy, 315, yy], fill=(255, 40, 40, 30))
    goz = saydam(portre('zihin', 1), 0.35)
    yapistir(im, goz, 324, 70)
    yapistir(im, goz, 10, 70)
    metin(im, 'GENERAL K. DEMİRTAŞ', 203, 116, 16, (255, 220, 200), orta=True)
    return kaydet(im, 'general_ekran')


def lab_enkaz():
    w = 436
    im = Image.new('RGBA', (w, H))
    katman(im, _bg('orman', 'lab_duvar'), y=-60)
    katman(im, _bg('orman', 'lab_tup'), y=-60, karart=0.3)
    _yer(im, 126, (40, 50, 60), (90, 110, 130))
    vat = koyulas(_patron('biyo_cekirdek'), 0.35)
    yapistir(im, vat, 250, 126 - 176 + 4)
    with Ortu(im) as o:
        o.ellipse([210, 118, 420, 138], fill=(80, 220, 120, 140))
    patlama(im, 340, 70, 3, 0.7)
    for i in range(4):
        koy(im, 'duman_%d' % i, 320 + i * 10, 40 - i * 6, 2, alfa=0.5)
    koy(im, 'pm_02_0', 80, 126, 2)
    return kaydet(im, 'lab_enkaz')


def tren_kacis():
    w = 476
    im = Image.new('RGBA', (w, H))
    katman(im, _bg('tren', 'tren_gok'), y=-30)
    katman(im, _bg('tren', 'tren_tepe'), y=30)
    d = ImageDraw.Draw(im)
    # far off: the launch tower and the rocket
    d.rectangle([430, 40, 436, 120], fill=(40, 20, 40))
    for y in range(44, 120, 8):
        d.line([424, y, 442, y + 6], fill=(40, 20, 40))
    d.polygon([(448, 30), (454, 20), (460, 30), (460, 110), (448, 110)], fill=(220, 220, 230), outline=(30, 20, 30))
    # the train: cars and the engine, rushing right
    d.rectangle([0, 124, w, H], fill=(52, 40, 48))
    for x in range(-10, 250, 64):
        d.rectangle([x, 92, x + 58, 124], fill=(60, 66, 90), outline=(14, 12, 22))
        d.line([x + 2, 96, x + 56, 96], fill=(140, 150, 176))
        d.rectangle([x, 108, x + 58, 112], fill=(160, 30, 34))
    loco = _patron('lokomotif')
    yapistir(im, loco.resize((156, 156), Image.NEAREST), 250, 124 - 156 + 8)
    with Ortu(im) as o:
        rnd = random.Random(3)
        for _ in range(40):
            y = rnd.randint(70, 140)
            x = rnd.randint(0, w)
            o.line([x, y, x - rnd.randint(20, 60), y], fill=(255, 255, 255, 60))
    return kaydet(im, 'tren_kacis')


def roket():
    h = 174
    im = gradyan(W, h, (20, 30, 70), (240, 140, 90))
    d = ImageDraw.Draw(im)
    # launch tower
    d.rectangle([150, 40, 162, h], fill=(40, 30, 50))
    for y in range(44, h, 10):
        d.line([150, y, 162, y + 8], fill=(80, 60, 90))
    # the rocket going up, flame and smoke below
    rx = 204
    d.polygon([(rx, 6), (rx + 10, 22), (rx + 10, 96), (rx - 10, 96), (rx - 10, 22)], fill=(230, 230, 240), outline=(30, 24, 40))
    d.line([rx - 6, 30, rx - 6, 92], fill=(255, 255, 255))
    d.rectangle([rx - 10, 60, rx + 10, 66], fill=(180, 30, 40))
    d.polygon([(rx - 10, 84), (rx - 20, 100), (rx - 10, 96)], fill=(160, 30, 40))
    d.polygon([(rx + 10, 84), (rx + 20, 100), (rx + 10, 96)], fill=(160, 30, 40))
    ates_isigi(im, rx, 110, 70, (255, 200, 120), 0.9)
    for k, (c, r) in enumerate((((255, 250, 220), 6), ((255, 200, 90), 9), ((255, 120, 40), 12))):
        d.polygon([(rx - r, 96), (rx + r, 96), (rx, 96 + r * 4 - k * 4)], fill=c)
    for i in range(10):
        koy(im, 'duman_%d' % (i % 4), rx - 70 + i * 16, h - 6 - (i % 3) * 6, 3, alfa=0.7)
    return kaydet(im, 'roket')


def yorunge():
    w = 436
    im = Image.new('RGBA', (w, H))
    katman(im, _bg('uzay', 'dis_gok'), y=-40)
    katman(im, _bg('uzay', 'dis_yildiz'), y=-40)
    katman(im, _bg('uzay', 'dis_gezegen'), y=-120)
    d = ImageDraw.Draw(im)
    # the station: a ring, modules, solar panels and the big gun
    cx, cy = 300, 64
    d.ellipse([cx - 60, cy - 22, cx + 60, cy + 22], outline=(180, 190, 210), width=4)
    d.rectangle([cx - 14, cy - 30, cx + 14, cy + 30], fill=(150, 160, 186), outline=(20, 24, 40))
    for sx in (-100, 70):
        d.rectangle([cx + sx, cy - 8, cx + sx + 30, cy + 8], fill=(40, 70, 140), outline=(20, 24, 40))
        for x in range(cx + sx + 4, cx + sx + 30, 6):
            d.line([x, cy - 7, x, cy + 7], fill=(90, 140, 220))
    d.rectangle([cx - 4, cy + 30, cx + 4, cy + 64], fill=(120, 130, 156), outline=(20, 24, 40))
    ates_isigi(im, cx, cy + 66, 30, (120, 230, 255), 0.9)
    with Ortu(im) as o:
        o.line([cx, cy + 66, cx - 40, H], fill=(140, 240, 255, 160), width=3)
    return kaydet(im, 'yorunge')


def general_koltuk():
    h = 154
    im = gradyan(W, h, (10, 12, 18), (2, 2, 4))
    for x in (40, 290):
        ekran(im, x, 16, 76, 50, (90, 160, 255))
    ates_isigi(im, 203, 60, 160, (90, 140, 255), 0.25)
    d = ImageDraw.Draw(im)
    # the chair seen from behind, a still figure in a general's cap
    d.rectangle([160, 54, 246, 140], fill=(28, 24, 34), outline=(8, 6, 12))
    d.rectangle([176, 140, 230, 150], fill=(20, 18, 24))
    d.ellipse([186, 30, 220, 60], fill=(60, 54, 50))           # the head, dry and grey
    d.polygon([(180, 34), (226, 34), (232, 24), (174, 24)], fill=(52, 64, 44), outline=(8, 6, 12))
    d.rectangle([186, 22, 220, 26], fill=(220, 180, 70))
    d.line([150, 100, 168, 90], fill=(70, 64, 60), width=3)      # an arm hanging
    koy(im, 'pm_02_0', 70, 150, 2)
    return kaydet(im, 'general_koltuk')


def zihin_yuz():
    im = gradyan(W, H, (60, 6, 14), (10, 0, 4))
    yuz = _patron('demir_zihin', 'Attack')
    yapistir(im, yuz.crop((0, 10, 208, 154)), W // 2 - 104, 0)
    sib = portre('siborg', 2)
    yapistir(im, saydam(sib, 0.8), 6, H - sib.height)
    with Ortu(im) as o:
        rnd = random.Random(21)
        for _ in range(18):
            y = rnd.randint(0, H)
            o.rectangle([0, y, W, y + rnd.randint(1, 3)], fill=(255, 40, 60, rnd.randint(20, 60)))
    return kaydet(im, 'zihin_yuz')


def cekirdek_harita():
    h = 152
    im = gradyan(W, h, (12, 18, 14), (4, 6, 4))
    harita = resim(os.path.join(OUT, 'harita.png'))
    ekran(im, 150, 8, 244, 136, (255, 90, 90))
    parca = harita.crop((196 - 122, 96 - 68, 196 + 122, 96 + 68))
    yapistir(im, koyulas(parca, 0.3), 150, 8)
    d = ImageDraw.Draw(im)
    for r in (22, 14, 6):
        d.ellipse([272 - r, 76 - r, 272 + r, 76 + r], outline=(255, 60, 60))
    d.ellipse([268, 72, 276, 80], fill=(255, 220, 200))
    metin(im, 'ÇEKİRDEK: SINIR KARAKOLU ALTINDA', 272, 124, 16, (255, 200, 190), orta=True)
    p = portre('aksoy', 2)
    yapistir(im, p, 2, h - p.height)
    return kaydet(im, 'cekirdek_harita')


def cekirdek_patlama():
    im = gradyan(W, H, (255, 200, 160), (120, 20, 30))
    ates_isigi(im, W // 2, H // 2, 240, (255, 255, 230), 0.9)
    yuz = _patron('demir_zihin_hasar', 'Attack')
    yapistir(im, yuz.crop((0, 20, 208, 164)), W // 2 - 104, 0)
    for x, y, k, s in ((140, 70, 4, 1.2), (260, 50, 5, 1.0), (210, 110, 3, 1.4), (320, 100, 6, 0.9), (90, 120, 2, 0.8)):
        patlama(im, x, y, k, s)
    hiz_cizgileri(im, W // 2, H // 2, (255, 255, 255), 60, 3, 90)
    return kaydet(im, 'cekirdek_patlama')


def son_safak():
    w = 446
    im = gradyan(w, H, (255, 150, 110), (255, 230, 180))
    katman(im, os.path.join(A, 'bg', 'gok.png'), y=-60)
    katman(im, os.path.join(A, 'bg', 'daglar.png'), y=40)
    katman(im, os.path.join(A, 'bg', 'tepeler.png'), y=72)
    _yer(im, 128, (90, 60, 40), (120, 200, 80))
    ates_isigi(im, 340, 60, 160, (255, 230, 160), 0.35)
    koy(im, 'bayrak_1', 230, 128, 2)
    koy(im, 'pk_02_0', 200, 128, 2)
    koy(im, 'pm_02_0', 262, 128, 2, ayna=True)
    return kaydet(im, 'son_safak')


def yedek():
    im = Image.new('RGBA', (W, H), (4, 2, 6, 255))
    d = ImageDraw.Draw(im)
    # a forgotten server rack in the dark, one light still on
    d.rectangle([300, 20, 360, 140], fill=(16, 14, 20), outline=(30, 26, 36))
    for y in range(28, 136, 12):
        d.rectangle([306, y, 354, y + 8], fill=(22, 20, 28), outline=(36, 32, 44))
        d.point((310, y + 4), fill=(40, 120, 60))
    ates_isigi(im, 340, 64, 40, (255, 40, 40), 0.9)
    d.ellipse([336, 60, 344, 68], fill=(255, 60, 60))
    metin(im, 'YEDEK ÇEKİRDEK: %1 ... YÜKLENİYOR', 30, 112, 16, (255, 70, 70), None)
    return kaydet(im, 'yedek')


KARELER = [giris_gece, giris_ordu, karargah, ikili, karakol_safak, cip, fabrika_enkaz, terminal_magma,
           reaktor_sonu, sehir_harita, cati_enkaz, parazit,
           buzul_verici, gizli_dosya, rafineri_yangin, general_ekran, lab_enkaz, tren_kacis, roket, yorunge,
           general_koltuk, zihin_yuz, cekirdek_harita, cekirdek_patlama, son_safak, yedek]


def build(sadece=None):
    os.makedirs(OUT, exist_ok=True)
    yapilan = []
    for f in KARELER:
        if sadece and f.__name__ not in sadece:
            continue
        yapilan.append(f())
    print('hikaye_kareler: %d kare' % len(yapilan))
    return yapilan


if __name__ == '__main__':
    import sys
    build(sys.argv[1:] or None)
