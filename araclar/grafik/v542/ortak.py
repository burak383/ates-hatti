"""v5.42: ara patron (Kaya, Tirpan) ve efekt sayfalari icin ortak dilimleme / kucultme yardimcilari.

Kaynak: kaynak/*.png (saf siyah zemin, yazisiz). Yontem v5.41 orumcek.py ile ayni:
  * on plan maskesi: maks kanal > ESIK (zemin golgesi ve parlama halesi atilir), kucuk lekeler elenir;
  * satirlar bosluklardan bulunur; birbirine degen kareler (saldiri izleri, enkaz) satirdaki bilinen
    kare sayisina gore esit bolunur, kesim sutun profilinin en az dolu yerine oturtulur;
  * kucultme: alan ortalamasi, YALNIZ on plan renkleriyle (siyah zeminle karisan kenar koyulasmaz);
    alfa = kapsama >= 0.5 (yari saydam kenar yok); sonra ortak palete (medyan kesme) oturtulur.
"""
import numpy as np
from scipy import ndimage
from PIL import Image

ESIK = 24


def maske_yap(rgb, esik=ESIK, min_alan=30):
    m = rgb.max(2) > esik
    m = ndimage.binary_opening(m, structure=np.ones((2, 2)))
    m = ndimage.binary_closing(m, structure=np.ones((5, 5)), iterations=1)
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


def dilimle(m, gruplar, bosluk_s=12, bosluk_c=10, pencere=40):
    """m: on plan maskesi. gruplar: satir basina, bosluklarla ayrilan her grubun kare sayisi listesi.
    Doner: [(y0, y1, [(x0, x1), ...]), ...] (kapsayici, x1 dahil)."""
    out = []
    satirlar = araliklar(m.sum(1), bosluk_s)
    assert len(satirlar) == len(gruplar), (len(satirlar), len(gruplar))
    for (a, b), g in zip(satirlar, gruplar):
        cols = araliklar(m[a:b + 1].sum(0), bosluk_c)
        assert len(cols) == len(g), (a, len(cols), len(g), cols)
        prof = m[a:b + 1].sum(0)
        hucre = []
        for (c0, c1), n in zip(cols, g):
            if isinstance(n, tuple):    # (kare sayisi, [elle kesim sutunlari]) - izler kareye degince
                n, el = n
                kes = [c0 - 1] + list(el) + [c1]
                for i in range(n):
                    hucre.append((kes[i] + 1, kes[i + 1]))
                continue
            if n == 1:
                hucre.append((c0, c1))
                continue
            kes = [c0 - 1]
            for k in range(1, n):
                tah = c0 + (c1 - c0 + 1) * k / n
                lo, hi = int(tah - pencere), int(tah + pencere)
                kes.append(lo + int(np.argmin(prof[lo:hi])))
            kes.append(c1)
            for i in range(n):
                hucre.append((kes[i] + 1, kes[i + 1]))
        out.append((a, b, hucre))
    return out


def agirlik(n_cik, n_gir, kayma, adim):
    w = np.zeros((n_cik, n_gir))
    for i in range(n_cik):
        a, b = kayma + i * adim, kayma + (i + 1) * adim
        for k in range(max(0, int(np.floor(a))), min(n_gir, int(np.ceil(b)))):
            w[i, k] = max(0.0, min(b, k + 1) - max(a, k))
    return w / adim


def kucult(rgb, m, capa, olcek, esik_alfa=0.5):
    """rgb (h,w,3) float, m (h,w) bool, capa (x,y) kaynak px. -> (kare RGBA, (capa_x, capa_y) yeni px)."""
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


def keskinlik(a):
    op = a[:, :, 3] > 0
    g = a[:, :, :3].astype(float).sum(2)
    dx = np.abs(np.diff(g, axis=1)) * (op[:, 1:] & op[:, :-1])
    dy = np.abs(np.diff(g, axis=0)) * (op[1:] & op[:-1])
    return float((dx ** 2).sum() + (dy ** 2).sum())


def palet_yap(kareler, n):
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
