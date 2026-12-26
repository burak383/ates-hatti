"""12.59: son piksel parçalar. Tuş ve kol simgeleri (assets/hd/tus.webp, v556 atlasının 10 katı, aynı yerleşim),
Giga Drake piston kolu ve tren tekeri (assets/hd/oto, 16 piksel/birim).

   python3 araclar/grafik/hd_oto/parca59.py"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')
S = 4                          # büyük çizilip küçülür
KOYU = (13, 8, 24, 255)


class Tuval:
    def __init__(s, w, h, k):
        s.k = k * S
        s.im = Image.new('RGBA', (round(w * s.k), round(h * s.k)))
        s.boy = (round(w * k), round(h * k))

    def _maske(s, tur, *a, **v):
        m = Image.new('L', s.im.size)
        getattr(ImageDraw.Draw(m), tur)(*a, **v)
        return m

    def _dol(s, m, ust, alt):
        y0, y1 = m.getbbox()[1::2]
        t = np.clip((np.arange(m.size[1]) - y0) / max(1, y1 - y0), 0, 1)[:, None, None]
        c = np.float32(ust)[None, None] * (1 - t) + np.float32(alt)[None, None] * t
        g = Image.fromarray(np.broadcast_to(c, (m.size[1], m.size[0], len(ust))).astype(np.uint8), 'RGB').convert('RGBA')
        g.putalpha(m)
        s.im.alpha_composite(g)

    def kutu(s, x, y, w, h, r, ust, alt=None):
        k = s.k
        s._dol(s._maske('rounded_rectangle', [x * k, y * k, (x + w) * k - 1, (y + h) * k - 1], radius=r * k, fill=255), ust[:3], (alt or ust)[:3])

    def disk(s, x, y, r, ust, alt=None):
        k = s.k
        s._dol(s._maske('ellipse', [(x - r) * k, (y - r) * k, (x + r) * k - 1, (y + r) * k - 1], fill=255), ust[:3], (alt or ust)[:3])

    def cokgen(s, p, ust, alt=None):
        s._dol(s._maske('polygon', [(x * s.k, y * s.k) for x, y in p], fill=255), ust[:3], (alt or ust)[:3])

    def cizgi(s, p, kal, c):
        k = s.k
        for a, b in zip(p, p[1:]):
            s._dol(s._maske('line', [a[0] * k, a[1] * k, b[0] * k, b[1] * k], width=round(kal * k), fill=255), c[:3], c[:3])
        for x, y in p:
            s.disk(x, y, kal / 2, c)

    def yazi(s, m, x, y, boy, c, en=None):
        f = ImageFont.truetype(YAZI, 400)
        b = f.getbbox(m)
        im = Image.new('L', (b[2] - b[0], b[3] - b[1]))
        ImageDraw.Draw(im).text((-b[0], -b[1]), m, font=f, fill=255)
        w = im.size[0] * boy / im.size[1]
        w = min(w, en) if en else w
        im = im.resize((max(1, round(w * s.k)), round(boy * s.k)), Image.LANCZOS)
        tam = Image.new('L', s.im.size)
        tam.paste(im, (round((x - w / 2) * s.k), round((y - boy / 2) * s.k)))
        s._dol(tam, c, c)

    def ver(s):
        a = np.array(s.im).astype(np.float32)
        a[..., :3] *= a[..., 3:] / 255
        kat = a.reshape(s.boy[1], S, s.boy[0], S, 4).mean((1, 3))
        kat[..., :3] *= 255 / np.maximum(kat[..., 3:], 1)
        return Image.fromarray(np.clip(kat, 0, 255).astype(np.uint8), 'RGBA')


YAZI = os.path.join(KOK, 'assets', 'yazi', 'SairaCondensed-Bold.ttf')
KARA, AK, GRI = (18, 15, 26), (246, 246, 252), (206, 206, 222)
KOL = (72, 71, 88), (38, 36, 48)


def acik(c, k):
    return tuple(round(v + (255 - v) * k) for v in c)


def koyu(c, k):
    return tuple(round(v * (1 - k)) for v in c)


def simge(ad, w):
    t = Tuval(w, 10, 10)
    m = w / 2

    def dugme(c, r=4.95):
        t.disk(m, 5, r, KOYU)
        t.disk(m, 5, r - .55, acik(c, .28), koyu(c, .22))

    def omuz(c):
        t.kutu(0, .5, w, 9, 2.4, KOYU)
        t.kutu(.6, 1.1, w - 1.2, 7.8, 1.9, acik(c, .25), koyu(c, .15))

    ucgen = {'yukari': [(0, -1), (1, .75), (-1, .75)], 'asagi': [(0, 1), (1, -.75), (-1, -.75)], 'sol': [(-1, 0), (.75, -1), (.75, 1)], 'sag': [(1, 0), (-.75, -1), (-.75, 1)]}
    tur, x = ad.split('_', 1) if '_' in ad else ('', ad)
    if tur == 'k':                                           # klavye: v556 kapağıyla aynı biçim
        t.kutu(0, 0, w, 10, 1.6, KOYU)
        t.kutu(.6, .6, w - 1.2, 8.8, 1.2, (150, 146, 184))
        t.kutu(.6, .6, w - 1.2, 7.4, 1.2, (252, 252, 255), (222, 220, 236))
        t.cokgen([(m + a * 2.1, 4.3 + b * 2.1) for a, b in ucgen[x]], KARA)
    elif tur == 'dpad':
        for d, c in ((0, KOYU), (.6, None)):
            for a, b in ((3.2, 0), (0, 3.2)):
                t.kutu(a + d, b + d, 10 - 2 * a - 2 * d, 10 - 2 * b - 2 * d, .8, c or acik(KOL[0], .3), c or acik(KOL[1], .25))
        a, b = {'yukari': (5, 2.1), 'asagi': (5, 7.9), 'sol': (2.1, 5), 'sag': (7.9, 5)}[x]
        t.cokgen([(a + p * 1.35, b + q * 1.35) for p, q in ucgen[x]], (255, 226, 120))
    elif ad == 'ls':
        dugme(KOL[1])
        t.disk(m, 5, 3.4, acik(KOL[0], .35), KOL[0])
        t.yazi('L', m, 5, 3.6, AK)
    elif x in ('lb', 'rb', 'l1', 'r1', 'l', 'r') and tur != 'x' or x in ('lb', 'rb'):
        omuz(KOL[0] if tur == 'p' else GRI)
        t.yazi(x.upper(), m, 5, 4.6, AK if tur == 'p' else KARA)
    elif x in ('options', 'share'):
        omuz(KOL[0])
        if x == 'options':
            for y in (3.1, 5, 6.9):
                t.cizgi([(m - 2.4, y), (m + 2.4, y)], .75, AK)
        else:
            t.kutu(m - 2.7, 3, 5.4, 4, 1, AK)
            t.kutu(m - 1.9, 3.8, 3.8, 2.4, .5, KOL[1])
    elif x in ('menu', 'view', 'plus', 'minus'):
        dugme(KOL[0])
        if x == 'menu':
            for y in (3.2, 5, 6.8):
                t.cizgi([(m - 1.9, y), (m + 1.9, y)], .7, AK)
        elif x == 'view':
            t.kutu(2.5, 2.9, 3.4, 2.8, .4, AK)
            t.kutu(3.8, 4.2, 3.9, 3.3, .5, KOL[1])
            t.kutu(4.2, 4.6, 3.1, 2.5, .4, AK)
        else:
            t.cizgi([(m - 2, 5), (m + 2, 5)], .95, AK)
            if x == 'plus':
                t.cizgi([(m, 3), (m, 7)], .95, AK)
    elif tur == 'p':
        dugme(KOL[1])
        if x == 'cross':
            t.cizgi([(3, 3), (7, 7)], .95, (124, 172, 255))
            t.cizgi([(7, 3), (3, 7)], .95, (124, 172, 255))
        elif x == 'circle':
            t.disk(m, 5, 2.7, (255, 108, 104))
            t.disk(m, 5, 1.8, KOL[1])
        elif x == 'square':
            t.kutu(2.75, 2.75, 4.5, 4.5, .5, (244, 146, 218))
            t.kutu(3.6, 3.6, 2.8, 2.8, .2, KOL[1])
        else:
            p = [(5, 2.3), (7.6, 6.7), (2.4, 6.7)]
            t.cizgi(p + p[:1], .9, (92, 226, 164))
    else:
        renk = {'x_a': (88, 192, 84), 'x_b': (222, 66, 66), 'x_x': (62, 124, 228), 'x_y': (240, 190, 40)}.get(ad, (232, 232, 242))
        dugme(renk)
        t.yazi(x.upper(), m, 5, 5.2, KARA if tur == 's' or x in 'ay' else AK)
    return t.ver()


def tus():
    d = json.load(open(os.path.join(KOK, 'assets/v556/tus/atlas.json')))['alan']
    en = max(r[0] + r[2] for r in d.values())
    o = Image.new('RGBA', (en * 10 + 10, 100))
    for ad, (x, y, w, h) in d.items():
        o.paste(simge(ad, w), (x * 10, 0))
    yol = os.path.join(KOK, 'assets/hd/tus.webp')
    o.save(yol, lossless=True, exact=True)
    from kahraman_atlas import HD, ice_aktar
    ice_aktar(yol, HD + 'menu/asker.webp.import')


def kol():
    t = Tuval(16, 8, 16)
    t.kutu(-2, 0, 20, 8, 0, KOYU)
    t.kutu(-2, .6, 20, 3.4, 0, (120, 106, 126), (216, 204, 222))
    t.kutu(-2, 4, 20, 3.4, 0, (170, 154, 178), (58, 48, 62))
    for x in (0, 8):
        t.kutu(x, .6, .5, 6.8, 0, (74, 62, 80))
    return t.ver()


def teker():
    t = Tuval(16, 16, 16)
    t.disk(8, 8, 7.9, KOYU)
    t.disk(8, 8, 7.2, (168, 168, 190), (70, 68, 88))
    t.disk(8, 8, 5.7, (34, 30, 46))
    for i in range(5):
        a = i * 2 * np.pi / 5
        t.cizgi([(8, 8), (8 + 5.6 * np.cos(a), 8 + 5.6 * np.sin(a))], 1.7, (124, 122, 146))
    t.disk(8, 8, 2.6, KOYU)
    t.disk(8, 8, 2.1, (206, 206, 224), (104, 102, 124))
    t.disk(8, 8, .8, (52, 48, 66))
    return t.ver()


def parcalar():
    yol = os.path.join(KOK, 'assets/hd/oto/')
    tablo = json.load(open(yol + 'oto.json'))
    ornek = open(yol + 'ahtapot_bekle_0.png.import').read()
    for ad, im, capa in (('drake_piston_kol', kol(), [0, 4, 16, 8]), ('mek_teker', teker(), [8, 8, 16, 16])):
        im.save(yol + ad + '.png')
        tablo[ad] = capa
        if not os.path.exists(yol + ad + '.png.import'):
            open(yol + ad + '.png.import', 'w').write('[remap]\n\nimporter="image"\ntype="Image"\n\n' + ornek[ornek.index('[params]'):])
    json.dump(dict(sorted(tablo.items())), open(yol + 'oto.json', 'w'), separators=(',', ':'))


if __name__ == '__main__':
    tus()
    parcalar()
