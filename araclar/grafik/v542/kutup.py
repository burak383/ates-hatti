"""v5.42: nesneler.py'nin ortak kutuphanesi (dilimleme, kucultme, palet, kontak sayfasi).
Yontem v5.41 orumcek.py ile ayni: siyah zemine gore on plan maskesi, kenar esikle kesilir (yari saydam
kenar yok); alan ortalamasi (kutu suzgeci), YALNIZ on plan renkleriyle; ortak palete (medyan kesme)
oturtma; capa kaynak pikselinde verilir, kucult() capayi cikis izgarasinin tam piksel koşesine oturtur
(hareketli kareler titremez)."""
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage

KOK = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
KAY = os.path.join(os.path.dirname(os.path.abspath(__file__)), "kaynak")
UST_DIR = os.path.join(KOK, "assets/v57/sprite")
GECIS_DIR = os.path.join(KOK, "assets/gecis")
ESIK = 6


def yukle(ad):
    return np.array(Image.open(os.path.join(KAY, ad)).convert("RGB")).astype(np.int32)


def maske_yap(rgb, esik=ESIK, min_alan=20, kapat=2):
    m = rgb.max(2) > esik
    m = ndimage.binary_opening(m, structure=np.ones((2, 2)))
    if kapat:
        m = ndimage.binary_closing(m, structure=np.ones((3, 3)), iterations=kapat)
    lab, n = ndimage.label(m, structure=np.ones((3, 3)))
    if n:
        alan = ndimage.sum(m, lab, range(1, n + 1))
        for i, a in enumerate(alan, 1):
            if a < min_alan:
                m[lab == i] = False
    return m


def araliklar(v, bosluk):
    r, s, son = [], None, None
    for i, x in enumerate(v):
        if x > 0:
            if s is None:
                s = i
            elif i - son > bosluk:
                r.append((s, son))
                s = i
            son = i
    if s is not None:
        r.append((s, son))
    return r


def esit_sutunlar(m, y0, y1, n, pay=0.3):
    """[y0, y1] satir bandini n kareye boler: nominal sinirlar +-pay*genislik icinde sutun doluluğu en az
    olan yerden kesilir. [(c0, c1)] (kapsayici)."""
    dol = ndimage.uniform_filter1d(m[y0:y1 + 1].sum(0).astype(float), 5)
    xs = np.nonzero(dol > 0)[0]
    a, b = int(xs[0]), int(xs[-1]) + 1
    adim = (b - a) / n
    kes = [a]
    for i in range(1, n):
        c = a + i * adim
        lo, hi = int(c - adim * pay), int(c + adim * pay)
        kes.append(lo + int(np.argmin(dol[lo:hi])))
    kes.append(b)
    return [(kes[i], kes[i + 1] - 1) for i in range(n)]


# --------------------------------------------------------------- kucultme ---------
def agirlik(n_cik, n_gir, kayma, adim):
    w = np.zeros((n_cik, n_gir))
    for i in range(n_cik):
        a, b = kayma + i * adim, kayma + (i + 1) * adim
        for k in range(max(0, int(np.floor(a))), min(n_gir, int(np.ceil(b)))):
            w[i, k] = max(0.0, min(b, k + 1) - max(a, k))
    return w / adim


def kucult(rgb, m, capa, olcek, esik_alfa=0.5):
    """Alan ortalamasi; capa (kaynak px) cikista tam piksel koşesine oturur. (RGBA, (capa_x, capa_y))."""
    h, w = m.shape
    adim = 1.0 / olcek
    ax, ay = capa
    i0 = int(np.floor(-ax / adim))
    i1 = int(np.ceil((w - ax) / adim))
    j0 = int(np.floor(-ay / adim))
    j1 = int(np.ceil((h - ay) / adim))
    nx, ny = i1 - i0, j1 - j0
    wx = agirlik(nx, w, ax + i0 * adim, adim)
    wy = agirlik(ny, h, ay + j0 * adim, adim)
    mf = m.astype(float)
    kap = wy @ mf @ wx.T
    me = ndimage.binary_erosion(m, iterations=2).astype(float)
    ws = wy @ me @ wx.T
    out = np.zeros((ny, nx, 4), np.uint8)
    for c in range(3):
        a1 = wy @ (rgb[:, :, c] * me) @ wx.T
        a2 = wy @ (rgb[:, :, c] * mf) @ wx.T
        a = np.where(ws > 0.06, a1 / np.maximum(ws, 1e-6), a2 / np.maximum(kap, 1e-6))
        out[:, :, c] = np.clip(a, 0, 255)
    out[:, :, 3] = np.where(kap >= esik_alfa, 255, 0)
    return out, (-i0, -j0)


def kirp(a, capa):
    op = a[:, :, 3] > 0
    if not op.any():
        return a, capa
    ys = np.where(op.any(1))[0]
    xs = np.where(op.any(0))[0]
    return a[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1].copy(), (capa[0] - xs[0], capa[1] - ys[0])


def keskinlik(a):
    op = a[:, :, 3] > 0
    g = a[:, :, :3].astype(float).sum(2)
    dx = np.abs(np.diff(g, axis=1)) * (op[:, 1:] & op[:, :-1])
    dy = np.abs(np.diff(g, axis=0)) * (op[1:] & op[:-1])
    return float((dx ** 2).sum() + (dy ** 2).sum())


def palet_cikar(kareler, n):
    px = np.concatenate([k[k[:, :, 3] > 0][:, :3] for k in kareler], 0)
    s = int(np.ceil(np.sqrt(len(px))))
    tuval = np.zeros((s * s, 3), np.uint8)
    tuval[:len(px)] = px
    q = Image.fromarray(tuval.reshape(s, s, 3)).quantize(colors=n, method=Image.MEDIANCUT, dither=Image.NONE)
    pp = np.array(q.getpalette()[:n * 3]).reshape(-1, 3)
    return [tuple(int(v) for v in c) for c in pp]


def palete_oturt(a, pal):
    p = np.array(pal, np.float64)
    op = a[:, :, 3] > 0
    px = a[op][:, :3].astype(np.float64)
    wgt = np.array([2.0, 4.0, 3.0])
    d = (((px[:, None, :] - p[None, :, :]) ** 2) * wgt).sum(2)
    a[op, :3] = p[d.argmin(1)].astype(np.uint8)
    return a


def yama(B, M, c0, c1, r0, r1, pay=6):
    """[r0..r1] x [c0..c1] hucresi + kenar payi; hucre disindaki maske sifirlanir. (rgb, m, x0, y0)"""
    y0, y1 = max(0, r0 - pay), min(B.shape[0], r1 + pay + 1)
    x0, x1 = max(0, c0 - pay), min(B.shape[1], c1 + pay + 1)
    rgb = B[y0:y1, x0:x1].astype(np.float64)
    m = M[y0:y1, x0:x1].copy()
    m[:, :c0 - x0] = False
    m[:, c1 - x0 + 1:] = False
    m[:r0 - y0, :] = False
    m[r1 - y0 + 1:, :] = False
    return rgb, m, x0, y0


def kucult_en_keskin(rgb, m, capa, olcek, ara=3):
    """Capayi +-0.5 cikis pikseli tarayip en keskin kucultmeyi secer."""
    en, enskor = None, -1
    # ara == 1: kaydirma yok (katmanli nesnelerde tum katmanlar ayni izgaraya oturmali)
    ofs = [0.0] if ara == 1 else list(np.linspace(-0.5 / olcek, 0.5 / olcek, ara))
    for dx in ofs:
        for dy in ofs:
            k, cp = kucult(rgb, m, (capa[0] + dx, capa[1] + dy), olcek)
            s = keskinlik(k)
            if s > enskor:
                en, enskor = (k, cp), s
    return en


def toplu(kareler, olcekler, pal_n, ara=3):
    """kareler: [(rgb, m, (cx, cy))], olcekler: kare basina olcek -> ortak paletli [(RGBA, capa)], palet."""
    ham = [kucult_en_keskin(r, m, c, o, ara) for (r, m, c), o in zip(kareler, olcekler)]
    pal = palet_cikar([k for k, _ in ham], pal_n)
    return [kirp(palete_oturt(k, pal), cp) for k, cp in ham], pal


def yaz_png(yol, a):
    Image.fromarray(a).save(yol, optimize=True)


def capa_yaz(capalar, anahtar, a, capa):
    yaz_png(os.path.join(UST_DIR, anahtar + ".png"), a)
    capalar[anahtar] = [int(capa[0]), int(capa[1])]


def capalar_oku():
    return json.load(open(os.path.join(UST_DIR, "capalar.json")))


def capalar_kaydet(c):
    json.dump(c, open(os.path.join(UST_DIR, "capalar.json"), "w"), indent=1, sort_keys=True)


def kontak_sayfa(dizin, ad, ogeler, Z=4, sut=6, olcek=1.0):
    """ogeler: [(kaynak PIL RGB (olcek*Z ile kucultulur), oyun RGBA ndarray, capa)].
    Ust: kaynak, alt: oyun karesi Z kat (NEAREST) + kirmizi capa arti."""
    os.makedirs(dizin, exist_ok=True)
    bg = (58, 58, 64, 255)
    kaynaklar = []
    for s, g, cp in ogeler:
        r = s.resize((max(1, int(s.width * olcek * Z)), max(1, int(s.height * olcek * Z))), Image.LANCZOS)
        kaynaklar.append(r)
    hw = max(max(r.width, g.shape[1] * Z) for r, (s, g, c) in zip(kaynaklar, ogeler)) + 8
    hh = max(max(r.height, g.shape[0] * Z) for r, (s, g, c) in zip(kaynaklar, ogeler)) + 8
    n = len(ogeler)
    nr = (n + sut - 1) // sut
    sh = Image.new("RGBA", (hw * min(n, sut), hh * 2 * nr), bg)
    for i, ((src, g, cp), r) in enumerate(zip(ogeler, kaynaklar)):
        rr, c = divmod(i, sut)
        sh.alpha_composite(r.convert("RGBA"), (c * hw + 2, rr * hh * 2 + 2))
        gi = Image.fromarray(g).resize((g.shape[1] * Z, g.shape[0] * Z), Image.NEAREST)
        ox, oy = c * hw + 2, rr * hh * 2 + hh + 2
        sh.alpha_composite(gi, (ox, oy))
        px, py = ox + cp[0] * Z, oy + cp[1] * Z
        for d in range(-5, 6):
            for t in (0, 1):
                for (xx, yy) in ((px + d, py + t), (px + t, py + d)):
                    if 0 <= xx < sh.width and 0 <= yy < sh.height:
                        sh.putpixel((xx, yy), (255, 0, 80, 255))
    sh.convert("RGB").save(os.path.join(dizin, ad + ".png"), optimize=True)
