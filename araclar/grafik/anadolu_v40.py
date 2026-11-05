"""v4.0, 2. aşama "Uyanış": the hive's spores wake the creatures of the old
Anatolian tales sleeping under the land. Their art, made here:

  strips (assets/v40/patron/<name>/Idle, Walk, Attack, Death; faces right):
    tepegoz       L17 boss: the one-eyed giant of the Dede Korkut tales
                  (the golem - Redshrike, William.Thompsonj, CC-BY - in
                  hide and bronze, one great eye)
    karakoncolos  L12 / L15 mid-boss: the shaggy winter night-walker (golem,
                  black fur, ember eyes)
    arcura        L16 boss: Arçura, the master of the forest (Andromalius -
                  Balmer, CC-BY - in bark and moss)
    albasti       L13 mid-boss: Albastı, the hag of the marshes (the swamp
                  creature, ansimuz CC0, pale and drowned)
    su_anasi      L14 boss: Su Anası, the water mother (the drawn kraken,
                  pale water-blue, long flowing hair)
    kaf_kapisi    L18 boss: the gate of Mount Kaf on the sky elevator,
                  guarded by the Zümrüdüanka (the drawn gate, emerald and
                  gold, wings)
  sprites (in the atlas, via hepsi.py):
    sahmeran_bas_0..2, sahmeran_bas_x, sahmeran_govde_0..1, sahmeran_kuyruk
                  L13 boss: Şahmeran, the snake queen under the city (the
                  sand worm's body as her serpent coils, a crowned head)
    nazar_uc_0..7, nazar_pike_0..7
                  the 2nd stage's drones: a blue evil-eye bead with bat
                  wings (replace the eye-wasps)

    python3 anadolu_v40.py          (strips; the sprites come with hepsi.py)
"""
import math
import os
import random

from PIL import Image, ImageDraw

import patronlar_v2 as P

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, '..', '..', 'assets')
Y = os.path.join(HERE, 'kaynak', 'v35', 'yaratik')
OUT = os.path.join(ASSETS, 'v40', 'patron')
ANIMS = ('Idle', 'Walk', 'Attack', 'Death')
K = (24, 14, 18, 255)


def _c(t, a=255):
    return tuple(t[:3]) + (a,)


def strip_oku(yol):
    im = Image.open(yol).convert('RGBA')
    k = im.height
    return [im.crop((i * k, 0, i * k + k, k)) for i in range(im.width // k)]


def strip_yaz(ad, anim, kareler):
    d = os.path.join(OUT, ad)
    os.makedirs(d, exist_ok=True)
    k = kareler[0].width
    s = Image.new('RGBA', (k * len(kareler), kareler[0].height), (0, 0, 0, 0))
    for i, f in enumerate(kareler):
        s.alpha_composite(f, (i * k, 0))
    s.save(os.path.join(d, anim + '.png'))


def donustur(kaynak, ad, fn, ekle=None):
    """Every frame of a boss's 4 strips through `fn` (hsv) and `ekle`
    (drawing on top: ekle(frame, anim, i))."""
    for anim in ANIMS:
        kareler = strip_oku(os.path.join(ASSETS, kaynak, anim + '.png'))
        out = []
        for i, f in enumerate(kareler):
            g = P.hsv_map(f, fn) if fn else f.copy()
            if ekle:
                ekle(g, anim, i)
            out.append(g)
        strip_yaz(ad, anim, out)


def bas_noktasi(f, satir=10):
    """The middle of the top `satir` rows of the figure and its top row."""
    b = f.getbbox()
    if not b:
        return None
    px = f.load()
    xs = [x for y in range(b[1], min(f.height, b[1] + satir)) for x in range(b[0], b[2]) if px[x, y][3] > 0]
    if not xs:
        return None
    return (sum(xs) / len(xs), b[1])


# ---------------------------------------------------------------- giants --

def _post(h, s, v):
    """Hide and bronze: the skin warm brown, the armour bronze."""
    if v > 0.75 and s > 0.3:
        return 25, 0.5, 0.9
    return 22 + (h % 30) * 0.3, min(1, s * 0.5 + 0.3), min(1, v * 0.95)


def tepegoz():
    def goz(f, anim, i):
        nb = bas_noktasi(f, 12)
        if not nb:
            return
        cx, y0 = nb
        cy = y0 + 7
        d = ImageDraw.Draw(f)
        if anim == 'Death' and i >= 3:
            d.line([cx - 4, cy, cx + 4, cy], fill=K, width=2)     # the eye shut
            return
        d.ellipse([cx - 5, cy - 4, cx + 5, cy + 4], fill=K)
        d.ellipse([cx - 4, cy - 3, cx + 4, cy + 3], fill=(250, 244, 226, 255))
        iris = (230, 60, 30, 255) if anim == 'Attack' else (200, 130, 30, 255)
        d.ellipse([cx - 1, cy - 2, cx + 3, cy + 2], fill=iris)
        d.point((cx + 1, cy), fill=K)
        d.point((cx - 2, cy - 2), fill=(255, 255, 255, 255))
        # a heavy brow
        d.line([cx - 6, cy - 5, cx + 6, cy - 5], fill=(70, 40, 24, 255), width=2)
    donustur('v35/patron/kadim_bekci', 'tepegoz', None, goz)
    # recolour after the eye so the eye keeps its colours: do it on the source
    for anim in ANIMS:
        yol = os.path.join(OUT, 'tepegoz', anim + '.png')
        kareler = strip_oku(yol)
        src = strip_oku(os.path.join(ASSETS, 'v35/patron/kadim_bekci', anim + '.png'))
        out = []
        for g, s in zip(kareler, src):
            r = P.hsv_map(s, _post)
            # keep the drawn eye: wherever the frame differs from its source
            pg, ps, pr = g.load(), s.load(), r.load()
            for y in range(g.height):
                for x in range(g.width):
                    if pg[x, y] != ps[x, y]:
                        pr[x, y] = pg[x, y]
            out.append(r)
        strip_yaz('tepegoz', anim, out)


def _kurk(h, s, v):
    """Black shaggy fur; the light parts ember-lit."""
    if v > 0.8:
        return 20, 0.85, 1.0
    return 250 + (h % 20), 0.18, v * 0.42


def karakoncolos():
    rnd = random.Random(12)

    def tuy(f, anim, i):
        # shaggy fur: dark strands hanging off the outline, two ember eyes
        px = f.load()
        w, h = f.size
        for x in range(w):
            for y in range(h):
                if px[x, y][3] and (y + 1 >= h or not px[x, y + 1][3]) and rnd.random() < 0.5:
                    for k in range(1, rnd.randint(2, 4)):
                        if y + k < h:
                            px[x, y + k] = (26, 22, 34, 255)
        nb = bas_noktasi(f, 10)
        if nb:
            cx, y0 = nb
            d = ImageDraw.Draw(f)
            for dx in (-3, 2):
                d.rectangle([cx + dx, y0 + 5, cx + dx + 1, y0 + 6], fill=(255, 150, 40, 255))
            # horns
            d.line([cx - 5, y0 + 2, cx - 8, y0 - 4], fill=(200, 190, 170, 255), width=2)
            d.line([cx + 5, y0 + 2, cx + 8, y0 - 4], fill=(200, 190, 170, 255), width=2)
    donustur('v35/patron/kristal_dev', 'karakoncolos', _kurk, tuy)


def _agac(h, s, v):
    """Andromalius in bark and moss, amber eyes."""
    if v > 0.85 and s > 0.4:
        return 38, 0.9, 1.0                       # glowing amber
    if 250 <= h or h < 20:                         # the violet body: bark
        return 24 + (h % 20) * 0.3, min(1, s * 0.6 + 0.25), v * 0.75
    return 95 + (h % 30) * 0.4, min(1, s * 0.9 + 0.1), v * 0.85


def arcura():
    def yaprak(f, anim, i):
        # leaves and moss tufts along the top of the figure
        rnd = random.Random(i * 7 + len(anim))
        px = f.load()
        w, h = f.size
        for x in range(w):
            for y in range(h):
                if px[x, y][3] and (y == 0 or not px[x, y - 1][3]) and rnd.random() < 0.25:
                    px[x, y] = (110, 180, 60, 255)
                    if y > 0:
                        px[x, y - 1] = (70, 140, 40, 255)
    donustur('v35/patron/orman_ruhu', 'arcura', _agac, yaprak)


def _bogulmus(h, s, v):
    """The marsh hag: pale drowned skin, weed-green hair, dark eyes."""
    if v > 0.85 and s > 0.4:
        return 170, 0.6, 1.0                       # cold glowing eyes
    if 60 <= h < 170:                              # green body -> pale grey-blue skin
        return 200 + (h % 20) * 0.5, s * 0.25, min(1, v * 1.15)
    return 140 + (h % 30), min(1, s * 0.7), v * 0.6


def albasti():
    def sac(f, anim, i):
        # long wet hair hanging from the top
        nb = bas_noktasi(f, 8)
        if not nb:
            return
        cx, y0 = nb
        d = ImageDraw.Draw(f)
        rnd = random.Random(i + 3)
        for k in range(7):
            x = cx - 8 + k * 2.5
            n = rnd.randint(10, 18)
            d.line([x, y0 + 1, x - 3 + rnd.randint(-1, 1), y0 + n], fill=(30, 60, 40, 255), width=1)
    donustur('v2/patron/bataklik_yaratigi', 'albasti', _bogulmus, sac)


# --------------------------------------------------------- drawn bosses --

def _su(h, s, v):
    """Su Anası: pale water-blue skin, the violet glow turned sea-green."""
    if v > 0.85:
        return 175, min(1, s * 0.8), 1.0
    return 195 + (h % 40) * 0.25, min(1, s * 0.55 + 0.15), min(1, v * 1.1)


def su_anasi():
    def sac(f, anim, i):
        # long flowing hair from the crown of the head, swaying
        b = f.getbbox()
        if not b:
            return
        d = ImageDraw.Draw(f)
        cx = (b[0] + b[2]) / 2
        top = b[1]
        for k in range(-9, 10):
            x0 = cx + k * 3
            dalga = math.sin(i * 0.7 + k * 0.6) * 4
            pts = []
            for j in range(10):
                yy = top + 4 + j * 9
                xx = x0 + (k * j * 0.7) + math.sin(j * 0.8 + i * 0.6 + k) * 3 + dalga * j / 10
                pts.append((xx, yy))
            c = (210, 240, 250, 255) if k % 3 else (140, 200, 230, 255)
            d.line(pts, fill=c, width=2)
        # a circlet of pearls
        for k in range(-4, 5):
            d.ellipse([cx + k * 5 - 1, top + 2, cx + k * 5 + 2, top + 5], fill=(250, 250, 240, 255))
    donustur('v35/patron/derin_kraken', 'su_anasi', _su, sac)


def _zumrut(h, s, v):
    """The gate in emerald and gold."""
    if 270 <= h < 340 and s > 0.3:                # the violet growth: emerald
        return 150 + (h % 30) * 0.3, min(1, s * 1.1), v
    if s < 0.3:
        return 42, 0.45, min(1, v * 1.05)          # grey metal: gold
    return h, s, v


def kaf_kapisi():
    def kanat(f, anim, i):
        # the Zümrüdüanka spread over the gate: a fan of long feathers above
        # the iris and its crested head in the middle
        b = f.getbbox()
        if not b:
            return
        d = ImageDraw.Draw(f)
        cx = (b[0] + b[2]) / 2
        oy = b[1] + 64
        cirp = math.sin(i * 0.8) * 0.06
        renkler = [(40, 170, 110), (60, 210, 140), (240, 200, 70), (40, 170, 110), (60, 210, 140),
                   (240, 200, 70), (60, 210, 140), (40, 170, 110), (240, 200, 70)]
        for k in range(9):
            a = math.radians(-160 + k * 17.5) + cirp * (1 if k > 4 else -1)
            uz = 54 - abs(k - 4) * 3
            ux, uy = cx + math.cos(a) * uz, oy + math.sin(a) * uz
            nx, ny = -math.sin(a) * 7, math.cos(a) * 7
            d.polygon([(cx + nx * 0.4, oy + ny * 0.4), (ux + nx, uy + ny), (ux + math.cos(a) * 6, uy + math.sin(a) * 6),
                       (ux - nx, uy - ny), (cx - nx * 0.4, oy - ny * 0.4)], fill=_c(renkler[k]), outline=K)
            d.ellipse([ux - 2, uy - 2, ux + 2, uy + 2], fill=(30, 60, 160, 255))     # the eye of the feather
        # crested head
        hy = oy - 26
        d.polygon([(cx - 6, hy + 10), (cx + 6, hy + 10), (cx + 9, hy), (cx, hy - 8), (cx - 5, hy - 2)],
                  fill=_c((60, 210, 140)), outline=K)
        d.polygon([(cx + 7, hy), (cx + 14, hy + 2), (cx + 8, hy + 4)], fill=_c((250, 200, 60)), outline=K)
        d.point((cx + 3, hy - 1), fill=(255, 60, 40, 255))
        for k in range(3):
            d.line([cx - 2 - k * 3, hy - 6 + k, cx - 6 - k * 4, hy - 14 + k * 2], fill=(250, 200, 60, 255), width=2)
    donustur('v35/patron/asansor_kapisi', 'kaf_kapisi', _zumrut, kanat)


# --------------------------------------------------------- Şahmeran --

ZUMRUT = [(140, 230, 160), (60, 180, 110), (30, 120, 80), (14, 64, 44)]
ALTIN = [(255, 236, 140), (230, 186, 60), (160, 110, 30)]
TEN = [(246, 218, 186), (222, 186, 150), (170, 128, 100)]


def sahmeran_govde(golge):
    """A coil of the serpent body, 40x40: emerald scales, a gold band."""
    im = Image.new('RGBA', (40, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    pal = ZUMRUT if golge == 0 else [ZUMRUT[1], ZUMRUT[2], ZUMRUT[3], ZUMRUT[3]]
    d.ellipse([1, 1, 38, 38], fill=_c(pal[2]), outline=K)
    d.ellipse([4, 3, 35, 33], fill=_c(pal[1]))
    d.ellipse([9, 5, 26, 17], fill=_c(pal[0]))
    # scales: little arcs in rows
    for y in range(8, 34, 5):
        for x in range(6 + (y // 5 % 2) * 3, 34, 6):
            if (x - 20) ** 2 + (y - 20) ** 2 < 300:
                d.arc([x - 3, y - 2, x + 3, y + 3], 200, 340, fill=_c(pal[3]))
    d.arc([1, 1, 38, 38], 60, 120, fill=_c(ALTIN[1]), width=3)
    d.arc([1, 1, 38, 38], 240, 300, fill=_c(ALTIN[2]), width=2)
    return im


def sahmeran_kuyruk():
    im = Image.new('RGBA', (30, 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(28, 15), (6, 5), (1, 15), (6, 25)], fill=_c(ZUMRUT[2]), outline=K)
    d.polygon([(26, 15), (8, 9), (5, 15)], fill=_c(ZUMRUT[1]))
    d.polygon([(2, 15), (-2, 12), (-2, 18)], fill=_c(ALTIN[1]))
    return im


def sahmeran_bas(agiz, tac=True):
    """Head 64x52 facing right, origin at the neck (4, 26): a woman's face
    in profile, long black hair flowing back, a gold crown; the mouth opens
    on a serpent's fangs. Without the crown (shot off): sparks in the hair."""
    im = Image.new('RGBA', (64, 52), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    acik = [0, 4, 8][agiz]
    # serpent neck
    d.rectangle([0, 14, 14, 38], fill=_c(ZUMRUT[2]), outline=K)
    d.line([3, 16, 3, 36], fill=_c(ZUMRUT[0]))
    # hair mass behind the face
    d.polygon([(10, 6), (34, 2), (44, 8), (40, 30), (26, 44), (8, 46), (2, 32)], fill=_c((26, 22, 36)), outline=K)
    for k in range(5):
        d.line([30 - k * 5, 6 + k, 8 - k * 2, 30 + k * 4], fill=(60, 50, 80, 255))
    # face in profile
    d.polygon([(30, 10), (44, 8), (52, 14), (54, 20), (58, 24), (54, 26), (56, 30 + acik // 2),
               (52, 33 + acik), (46, 38 + acik), (34, 38 + acik), (28, 28)], fill=_c(TEN[1]), outline=K)
    d.polygon([(34, 12), (44, 10), (50, 16), (46, 22), (36, 22)], fill=_c(TEN[0]))
    d.line([30, 30, 44, 37 + acik], fill=_c(TEN[2]))
    # eye: green, a serpent's slit
    d.polygon([(44, 17), (51, 16), (49, 20), (45, 20)], fill=(250, 250, 236, 255), outline=K)
    d.rectangle([47, 17, 48, 19], fill=(40, 200, 90, 255))
    d.point((47, 18), fill=K)
    d.line([43, 14, 51, 13], fill=(30, 20, 30, 255))
    # mouth and fangs
    if acik:
        d.polygon([(48, 30), (55, 29), (54, 31 + acik), (48, 32 + acik)], fill=(120, 20, 40, 255), outline=K)
        d.polygon([(50, 30), (51, 30), (50, 33 + acik // 2)], fill=(250, 250, 240, 255))
        d.polygon([(53, 30), (54, 30), (53, 33 + acik // 2)], fill=(250, 250, 240, 255))
    else:
        d.line([49, 31, 55, 30], fill=(140, 40, 60, 255))
    # earring: a small gold drop
    d.ellipse([36, 26, 39, 30], fill=_c(ALTIN[1]), outline=K)
    if tac:
        # the crown
        d.polygon([(30, 9), (34, 0), (38, 6), (42, -1), (46, 6), (50, 1), (50, 10)], fill=_c(ALTIN[1]), outline=K)
        d.line([31, 8, 49, 8], fill=_c(ALTIN[0]))
        d.ellipse([39, 3, 42, 6], fill=(220, 40, 60, 255))
    else:
        for k in range(4):
            d.point((34 + k * 4, 6 - (k % 2) * 2), fill=(255, 220, 90, 255))
        d.line([32, 9, 48, 9], fill=_c(ALTIN[2]))
    return im


# ------------------------------------------------------------- nazar --

def nazar(kare, pike=False):
    """The evil-eye bead with bat wings, 54x36, origin at the middle."""
    im = Image.new('RGBA', (54, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = 27, 18
    kanat = [-8, -4, 0, 4, 8, 4, 0, -4][kare]
    for yon in (-1, 1):
        uc = (cx + yon * 25, cy - 6 + kanat)
        dip = (cx + yon * 20, cy + 6 + kanat // 2)
        d.polygon([(cx + yon * 8, cy - 3), uc, (cx + yon * 21, cy + 1 + kanat // 2), dip, (cx + yon * 8, cy + 4)],
                  fill=(70, 30, 90, 255), outline=K)
        d.line([cx + yon * 9, cy, uc[0], uc[1]], fill=(130, 70, 150, 255))
        d.line([cx + yon * 9, cy + 1, dip[0], dip[1]], fill=(110, 50, 130, 255))
    # the bead: dark blue, white, light blue, the dark pupil
    for r, c in ((11, (20, 40, 120)), (10, (30, 70, 180)), (7, (245, 248, 255)), (5, (90, 170, 240)), (2, (14, 20, 40))):
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=c + (255,))
    d.ellipse([cx - 11, cy - 11, cx + 11, cy + 11], outline=K)
    d.point((cx - 4, cy - 5), fill=(255, 255, 255, 255))
    d.point((cx - 3, cy - 5), fill=(255, 255, 255, 255))
    # the hive's veins over the glass
    d.line([cx + 3, cy + 6, cx + 8, cy + 3], fill=(200, 60, 160, 255))
    d.line([cx - 7, cy + 4, cx - 3, cy + 8], fill=(200, 60, 160, 255))
    if pike:
        im = im.rotate(-24, resample=Image.NEAREST, expand=False)
    return im


def frames():
    """Sprites for the atlas (hepsi.py)."""
    f = {}
    for m in range(3):
        f['sahmeran_bas_%d' % m] = (sahmeran_bas(m), 4, 26)
    f['sahmeran_bas_x'] = (sahmeran_bas(1, tac=False), 4, 26)
    for s in range(2):
        f['sahmeran_govde_%d' % s] = (sahmeran_govde(s), 20, 20)
    f['sahmeran_kuyruk'] = (sahmeran_kuyruk(), 15, 15)
    for i in range(8):
        f['nazar_uc_%d' % i] = (nazar(i), 27, 18)
        f['nazar_pike_%d' % i] = (nazar(i, True), 27, 18)
    return f


def build():
    tepegoz()
    karakoncolos()
    arcura()
    albasti()
    su_anasi()
    kaf_kapisi()
    print('anadolu_v40: tamam')


if __name__ == '__main__':
    build()
    out_dir = os.environ.get('TMPDIR', '/tmp')
    adlar = ['tepegoz', 'karakoncolos', 'arcura', 'albasti', 'su_anasi', 'kaf_kapisi']
    sat = []
    for ad in adlar:
        k = strip_oku(os.path.join(OUT, ad, 'Walk.png'))[0]
        sat.append(k)
    fr = frames()
    ek = [fr['sahmeran_bas_1'][0], fr['sahmeran_bas_x'][0], fr['sahmeran_govde_0'][0], fr['nazar_uc_0'][0],
          fr['nazar_uc_3'][0]]
    w = sum(max(64, s.width) for s in sat + ek) + 10 * len(sat + ek)
    h = max(s.height for s in sat + ek)
    o = Image.new('RGBA', (w, h), (60, 70, 96, 255))
    x = 0
    for s in sat + ek:
        o.alpha_composite(s, (x, h - s.height))
        x += max(64, s.width) + 10
    o.resize((o.width * 2, o.height * 2), Image.NEAREST).save(os.path.join(out_dir, 'anadolu_v40.png'))
