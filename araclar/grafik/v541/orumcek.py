"""v5.41: kullanicinin ORUMCEK ROBOT tasarim + animasyon sayfasini (kaynak/orumcek_B.png, 1536x1024,
saf siyah zemin; A = alternatif cekim, kaynak/orumcek_A.png) oyuna kazir. Eski mor-beyaz orumcek_0..4
kareleri SILINMEZ (oyun/dusman/orumcek.gd'deki ESKI_ORUMCEK sabitiyle geri acilir).

  Satir 1: YURUME 8 kare   -> orumcek_yuru_0..7
  Satir 2: SALDIRI 6 kare  -> orumcek_saldiri_0..5  (bacaklar kalkar, yesil goz parlar, kiskacla yay)
  Satir 3: OLUM 8 kare     -> orumcek_olum_0..7 (+ orumcek_olum_N_s: isik hassasiyeti icin kisik surum)

Yontem (sayfada blok izgarasi YOK: yapay zeka cizimi, 6x blok yok -> alan ortalamasi + palet)
  * Dilimleme: siyah zemine gore esik (maks kanal) -> kucuk lekeler elenir, delikler dolar; satir /
    sutun sinirlari bosluklardan otomatik bulunur.
  * Saydamlik: kenar esikle kesilir (yari saydam kenar yok): alfa = kapsama >= 0.5.
  * Kucultme: alan ortalamasi (kutu suzgeci), YALNIZ on plan renkleriyle (siyah zeminle karisan kenar
    koyulasmaz); sonra TUM karelerin ortak paletine (medyan kesme) oturtulur.
  * Capa: yesil goz (parlak yesil cekirdek) merkezi + sabit ofset; goz yayla karisan karelerde sablon
    eslestirme. Ofset: yurume karelerinin kutusunun merkezi orijine gelir (eski orumcek_0 capasi
    (22,21) = kare merkezi). Saga bakar; oyunda ayna alinir.
  * Saldiri yayi (kare 3-4) sprite'ta kalir (ayna capa etrafinda; sola bakinca yay da doner).

    python3 orumcek.py                  # PNG'leri + capalar.json'u yazar
    python3 orumcek.py --kontak DIZIN   # kaynak <-> oyun karesi kontak sayfalari
"""
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage

KOK = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
KAY = os.path.join(os.path.dirname(os.path.abspath(__file__)), "kaynak")
UST_DIR = os.path.join(KOK, "assets/v57/sprite")

OLCEK = 0.26          # yurume karesi ~172 px -> ~45 px (eski orumcek 44 px)
ESIK = 6              # siyah zemin: maks kanal bu degerin ustuyse on plan
PALET_N = 40

B = np.array(Image.open(os.path.join(KAY, "orumcek_B.png")).convert("RGB")).astype(np.int32)
BGR = B[:, :, ::-1].astype(np.uint8)


def maske_yap(rgb, esik=ESIK, min_alan=20):
    m = rgb.max(2) > esik
    m = ndimage.binary_opening(m, structure=np.ones((2, 2)))
    m = ndimage.binary_closing(m, structure=np.ones((5, 5)), iterations=2)   # kara cerceve / karin cizgileri kapanir
    lab, n = ndimage.label(m, structure=np.ones((3, 3)))
    if n:
        alan = ndimage.sum(m, lab, range(1, n + 1))
        for i, a in enumerate(alan, 1):
            if a < min_alan:
                m[lab == i] = False
    return ndimage.binary_fill_holes(m)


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


def dilimle(rgb):
    """[(satir0, satir1, [(sutun0, sutun1), ...]), ...], on plan maskesi"""
    m = maske_yap(rgb)
    out = []
    for (a, b) in araliklar(m.sum(1), 12):
        out.append((a, b, araliklar(m[a:b + 1].sum(0), 10)))
    return out, m


SAT, MASKE = dilimle(B)
assert [len(s[2]) for s in SAT] == [8, 6, 8], [len(s[2]) for s in SAT]


# --------------------------------------------------------------- goz bulma ---------
def goz(hucre):
    """Parlak yesil cekirdegin merkezi (alan, x, y) hucre (a, b, c0, c1) icinde; yoksa None."""
    a, b, c0, c1 = hucre
    sub = B[a:b + 1, c0:c1 + 1]
    g = (sub[:, :, 1] > 190) & (sub[:, :, 0] < 170) & (sub[:, :, 2] < 150) & (sub[:, :, 1] > sub[:, :, 0] + 50)
    lab, n = ndimage.label(g)
    en = None
    for i in range(1, n + 1):
        ys, xs = np.nonzero(lab == i)
        if len(ys) < 25:
            continue
        if en is None or len(ys) > en[0]:
            en = (len(ys), xs.mean() + c0, ys.mean() + a)
    return en


def sablon(ex, ey, hucre):
    """(ex, ey) cevresindeki goz yamasini hucrede eslestirir; (x, y, guven)."""
    R = 34
    t = BGR[ey - R:ey + R, ex - R:ex + R]
    a, b, c0, c1 = hucre
    x0, y0 = max(0, c0 - 10), max(0, a - 10)
    reg = BGR[y0:b + 11, x0:c1 + 11]
    r = cv2.matchTemplate(reg, t, cv2.TM_CCOEFF_NORMED)
    _, mx, _, loc = cv2.minMaxLoc(r)
    return loc[0] + x0 + R, loc[1] + y0 + R, mx


# --------------------------------------------------------------- kucultme ---------
def agirlik(n_cik, n_gir, kayma, adim):
    w = np.zeros((n_cik, n_gir))
    for i in range(n_cik):
        a, b = kayma + i * adim, kayma + (i + 1) * adim
        for k in range(max(0, int(np.floor(a))), min(n_gir, int(np.ceil(b)))):
            w[i, k] = max(0.0, min(b, k + 1) - max(a, k))
    return w / adim


def kucult(rgb, m, capa, olcek, esik_alfa=0.5):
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


def palete_oturt(a, pal):
    p = np.array(pal, np.float64)
    op = a[:, :, 3] > 0
    px = a[op][:, :3].astype(np.float64)
    wgt = np.array([2.0, 4.0, 3.0])
    d = (((px[:, None, :] - p[None, :, :]) ** 2) * wgt).sum(2)
    a[op, :3] = p[d.argmin(1)].astype(np.uint8)
    return a


# ----------------------------------------------------------------- kareler ---------
SABLON_KAYNAK = (1453, 504)     # saldiri 5. karenin gozu (yaysiz, net)
GOZ_Y_OLUM = 793.0             # olum satirinda govde cokerken goz yuksekligi sabit tutulur (zemin cizgisi)


def hucre_bul(satir, i):
    a, b, sut = SAT[satir]
    c0, c1 = sut[i]
    return (a, b, c0, c1)


def yurume_ref():
    """Yurume karelerinin kutu merkezi - goz ofseti (ortalama): goz -> orijin."""
    dx, dy = [], []
    for i in range(8):
        h = hucre_bul(0, i)
        a, b, c0, c1 = h
        gz = goz(h)
        mm = MASKE[a:b + 1, c0:c1 + 1]
        ys, xs = np.nonzero(mm)
        dx.append((xs.min() + xs.max()) / 2.0 + c0 - gz[1])
        dy.append((ys.min() + ys.max()) / 2.0 + a - gz[2])
    return float(np.mean(dx)), float(np.mean(dy))


def goz_yeri(satir, i):
    """Kare icin (gx, gy, yontem): kaynak px'te referans noktasi."""
    h = hucre_bul(satir, i)
    a, b, c0, c1 = h
    gz = goz(h)
    if satir == 0:
        return gz[1], gz[2], "goz"
    if satir == 1:
        if i in (3, 4):
            sx, sy, g = sablon(SABLON_KAYNAK[0], SABLON_KAYNAK[1], h)
            return sx, sy, "sablon %.2f" % g
        return gz[1], gz[2], "goz"
    # olum satiri
    if i == 3:
        # goz yok (catlamis): kutu merkezi + komsu kareler (2, 4) ortalama goz-kutu ofseti (~34 px)
        return (c0 + c1) / 2.0 + 34.5, GOZ_Y_OLUM, "kutu+ofset"
    if i == 7:
        return (c0 + c1) / 2.0 - DX_KUTU_OLUM, GOZ_Y_OLUM, "kutu"
    if i in (5, 6):
        return (gz[1] if gz else (c0 + c1) / 2.0), GOZ_Y_OLUM, "cekirdek"
    return gz[1], GOZ_Y_OLUM, "goz+zemin"


DX_KUTU_OLUM = 0.0   # kare 7'de goz yok: kutu merkezi (yatay) goz sayilir, ofset 0


def tum_kareler():
    ref = yurume_ref()
    ham = {"yuru": [], "saldiri": [], "olum": []}
    for ad, satir in (("yuru", 0), ("saldiri", 1), ("olum", 2)):
        for i in range(len(SAT[satir][2])):
            a, b, c0, c1 = hucre_bul(satir, i)
            y0, y1 = a - 6, b + 7
            x0, x1 = max(0, c0 - 6), c1 + 7
            rgb = B[y0:y1, x0:x1].astype(np.float64)
            m = MASKE[y0:y1, x0:x1].copy()
            m[:, :c0 - x0] = False
            m[:, c1 - x0 + 1:] = False
            gx, gy, yontem = goz_yeri(satir, i)
            capa = (gx + ref[0] - x0, gy + ref[1] - y0)
            en, enskor = None, -1
            for dx in np.linspace(-0.5 / OLCEK, 0.5 / OLCEK, 5):
                for dy in np.linspace(-0.5 / OLCEK, 0.5 / OLCEK, 5):
                    k, cp = kucult(rgb, m, (capa[0] + dx, capa[1] + dy), OLCEK)
                    skor = keskinlik(k)
                    if skor > enskor:
                        en, enskor = (k, cp), skor
            ham[ad].append(en)
            print(ad, i, yontem, "ref", round(gx, 1), round(gy, 1), "boyut", en[0].shape[1], "x", en[0].shape[0], "capa", en[1])
    px = np.concatenate([k[k[:, :, 3] > 0][:, :3] for ad in ham for k, _ in ham[ad]], 0)
    n = int(np.ceil(np.sqrt(len(px))))
    tuval = np.zeros((n * n, 3), np.uint8)
    tuval[:len(px)] = px
    q = Image.fromarray(tuval.reshape(n, n, 3)).quantize(colors=PALET_N, method=Image.MEDIANCUT, dither=Image.NONE)
    pp = np.array(q.getpalette()[:PALET_N * 3]).reshape(-1, 3)
    pal = [tuple(int(v) for v in c) for c in pp]
    cikti = {}
    for ad in ham:
        cikti[ad] = []
        for k, cp in ham[ad]:
            cikti[ad].append(kirp(palete_oturt(k, pal), cp))
    return cikti, pal


def yumusat(k, pal):
    """Isik hassasiyeti: parlak yesil / beyaz pikselleri ~%55 parlakliga ceker (patlama kareleri)."""
    a = k.copy()
    p = np.array(pal, np.int32)
    op = a[:, :, 3] > 0
    px = a[op][:, :3].astype(np.int32)
    yeni = px.copy()
    for c in p:
        if c.sum() > 520 or (c[1] > 200 and c[0] < 200):
            hedef = (c * 0.55).astype(np.int32)
            j = int(np.argmin((((p - hedef) ** 2) * np.array([2, 4, 3])).sum(1)))
            yeni[(px == c).all(1)] = p[j]
    a[op, :3] = yeni.astype(np.uint8)
    return a


def yaz_png(anahtar, a, capa, capalar):
    Image.fromarray(a).save(os.path.join(UST_DIR, anahtar + ".png"))
    capalar[anahtar] = [int(capa[0]), int(capa[1])]


def yaz():
    cikti, pal = tum_kareler()
    capalar = json.load(open(os.path.join(UST_DIR, "capalar.json")))
    for ad, anah in (("yuru", "orumcek_yuru_%d"), ("saldiri", "orumcek_saldiri_%d"), ("olum", "orumcek_olum_%d")):
        for i, (k, cp) in enumerate(cikti[ad]):
            yaz_png(anah % i, k, cp, capalar)
            if ad == "olum":
                yaz_png("orumcek_olum_%d_s" % i, yumusat(k, pal), cp, capalar)
    json.dump(capalar, open(os.path.join(UST_DIR, "capalar.json"), "w"), indent=1, sort_keys=True)
    print("yazildi: yuru %d saldiri %d olum %d, palet %d renk" % (len(cikti["yuru"]), len(cikti["saldiri"]), len(cikti["olum"]), len(pal)))
    return cikti, pal


def kontak(dizin):
    """Her grup: ust satir kaynak kare (OLCEK*Z, LANCZOS), alt satir oyun karesi Z kat (NEAREST) + capa arti."""
    os.makedirs(dizin, exist_ok=True)
    cikti, pal = tum_kareler()
    Z = 6
    bg = (58, 58, 64, 255)
    for ad, satir in (("yuru", 0), ("saldiri", 1), ("olum", 2)):
        kareler = cikti[ad]
        n = len(kareler)
        hw = max(k.shape[1] for k, _ in kareler)
        hh = max(k.shape[0] for k, _ in kareler)
        cw, ch = (hw + 6) * Z, (hh + 6) * Z
        n_sut = 4
        n_sat = (n + n_sut - 1) // n_sut
        sh = Image.new("RGBA", (cw * n_sut, ch * 2 * n_sat), bg)
        for i, (k, cp) in enumerate(kareler):
            r, c = divmod(i, n_sut)
            a, b, c0, c1 = hucre_bul(satir, i)
            src = Image.fromarray(B[a - 6:b + 7, c0 - 6:c1 + 7].astype(np.uint8))
            sres = src.resize((max(1, int(src.width * OLCEK * Z)), max(1, int(src.height * OLCEK * Z))), Image.LANCZOS).convert("RGBA")
            sh.alpha_composite(sres, (c * cw + 2, r * ch * 2 + 2))
            g = Image.fromarray(k).resize((k.shape[1] * Z, k.shape[0] * Z), Image.NEAREST)
            ox, oy = c * cw + 2, r * ch * 2 + ch + 2
            sh.alpha_composite(g, (ox, oy))
            px, py = ox + cp[0] * Z, oy + cp[1] * Z
            for d in range(-6, 7):
                for t in (0, 1):
                    for (xx, yy) in ((px + d, py + t), (px + t, py + d)):
                        if 0 <= xx < sh.width and 0 <= yy < sh.height:
                            sh.putpixel((xx, yy), (255, 0, 80, 255))
        sh.save(os.path.join(dizin, "kontak_orumcek_%s.png" % ad))
    print("kontak yazildi:", dizin)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        kontak(sys.argv[2])
    else:
        yaz()
