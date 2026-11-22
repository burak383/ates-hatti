"""v5.41: Ones-07 ("o7") ve Kizil Muhafiz ("km") karakterlerinin oyun karelerini uretir.

Kaynak: araclar/grafik/v540/kaynak/alternatif/{oncu07,kizil_muhafiz}_sayfa_v2.png (1448x1086, siyah zemin,
4x4 izgara). Satir 1: durus, kosu 1-3; satir 2: kosu 4-6, durus gecisi; satir 3: ates (namlu alevli), capraz
yukari, dik yukari, capraz asagi; satir 4: yatarak nisan, ziplama 1-2, inis/comelme.

Yontem
  * Dilimleme: siyah zemin (maks kanal <= 10) -> on plan maskesi, delikler dolar; hucreye en buyuk bilesen +
    yakin, toz rengi olmayan parcalar (pelerin sarkintilari) girer; ates karesinde namlu alevi silinir.
  * Kucultme: tek olcek (OLCEK), alan ortalamasi, alfa = kapsama >= 0.5; 5x5 faz aramasiyla en keskin izgara.
    (Sayfalarda tutarli piksel blok periyodu YOK: blok_olc.py; olcek hedef boydan: duruş ~46 px.)
  * Palet: bir karakterin butun kareleri ortak 32 renge oturtulur (medyan kesme).
  * Cizim capasi: oyuncunun karelerindeki gibi: ayak cizgisi = karenin alt kenari = capa y + 18; x = govde ortasi.
  * Kosarken capraz nisan / havada nisan: ayakta nisan pozunun UST govdesi (bel cizgisinden), kosu / ziplama
    karesinin BACAKLARIYLA birlestirilir.
  * Cikti: assets/v57/sprite/<on>_*.png + capalar.json + namlu tablosu (karakter_namlu_<on>.json).

    python3 karakter_uret.py            # PNG'leri yazar
    python3 karakter_uret.py --kontak DIZIN
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

KOK = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
KAYNAK = os.path.join(KOK, "araclar/grafik/v540/kaynak/alternatif")
UST_DIR = os.path.join(KOK, "assets/v57/sprite")

# karakter: dosya, kare ayri olcek, bel orani (govdenin ust kenarindan), anten payi (yuksekligi saymaz)
KARAKTERLER = {
    "o7": dict(dosya="oncu07_sayfa_v2.png", olcek=0.185, bel=0.50, anten=0),
    "km": dict(dosya="kizil_muhafiz_sayfa_v2.png", olcek=0.200, bel=0.50, anten=0),
}
ESIK = 10
CW, CH = 100, 80             # kanvas
AX, FEET = 50, 66            # kanvasta govde x'i ve ayak cizgisi (alt kenar)
YUKSEKLIK = 46               # mavi komandonun boyu (ziplamada ortalama icin)
RENK_SAYISI = 32

# hucre (satir, sutun) -> ad
HUCRE = {"dur": (0, 0), "gecis": (1, 3), "ates": (2, 0), "cu": (2, 1), "yu": (2, 2), "cd": (2, 3), "yat": (3, 0),
         "z1": (3, 1), "z2": (3, 2), "inis": (3, 3)}


# ------------------------------------------------------------- dilimleme --------
def sayfa_oku(dosya):
    a = np.array(Image.open(os.path.join(KAYNAK, dosya)).convert("RGB")).astype(np.int32)
    return a


def hucreler(a):
    """{ad: (rgb, maske)}: her hucrenin kirpilmis resmi ve on plan maskesi."""
    m = a.max(2) > ESIK
    lab, n = ndimage.label(ndimage.binary_dilation(m, iterations=6), structure=np.ones((3, 3)))
    atama = {}
    for i, sl in enumerate(ndimage.find_objects(lab), 1):
        h = sl[0].stop - sl[0].start
        w = sl[1].stop - sl[1].start
        if h * w < 1500:
            continue
        cy = (sl[0].start + sl[0].stop) / 2
        cx = (sl[1].start + sl[1].stop) / 2
        r = int(np.searchsorted([260, 520, 790], cy))
        c = min(3, int(cx // 362))
        atama.setdefault((r, c), []).append(i)
    cikti = {}
    for ad, rc in HUCRE.items():
        labs = atama[rc]
        bolge = np.isin(lab, labs)
        mm = m & bolge
        mm = ndimage.binary_fill_holes(mm)
        ys, xs = np.where(mm)
        y0, y1, x0, x1 = ys.min() - 3, ys.max() + 4, xs.min() - 3, xs.max() + 4
        cikti[ad] = (a[y0:y1, x0:x1].astype(np.float64), mm[y0:y1, x0:x1].copy())
    return cikti


def parca_temizle(rgb, m, ad):
    """Toz / moloz lekeleri ve ayagin altindaki kopuk parcalar silinir (pelerin sarkintilari kalir).
    Parcalar 5 px sisirilmis maskeyle bilesenlere ayrilir (koyu zirh yuzunden kopuk gorunenler birlesir)."""
    kalin = ndimage.binary_dilation(m, iterations=5)
    lab, n = ndimage.label(kalin, structure=np.ones((3, 3)))
    if n <= 1:
        return m
    alan = ndimage.sum(m, lab, range(1, n + 1))
    ana = int(np.argmax(alan)) + 1
    ys = np.where((lab == ana) & m)[0]
    alt_ana = ys.max()
    mx = rgb.max(2)
    mn = rgb.min(2)
    sat = (mx - mn) / np.maximum(mx, 1)
    cik = m & (lab == ana)
    for i in range(1, n + 1):
        if i == ana:
            continue
        p = m & (lab == i)
        if p.sum() < 25:
            continue
        py = np.where(p)[0]
        if py.min() > alt_ana - 4:
            continue                       # ayak cizgisinin altinda (moloz)
        r = rgb[:, :, 0][p].mean()
        b = rgb[:, :, 2][p].mean()
        if sat[p].mean() < 0.4 and r - b > 14 and mx[p].mean() > 60:
            continue                       # toz
        cik |= p
    return cik


def alev_sil(rgb, m):
    """Ates karesi: namlu alevini sil. Dondurur (maske, (uc_x, uc_y)) kaynak px."""
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    cekirdek = m & (r > 235) & (g > 190) & (b > 110)
    ys, xs = np.where(cekirdek)
    yc = int(np.median(ys))
    xc = int(xs.max())
    mx = rgb.max(2)
    mn = rgb.min(2)
    sat = (mx - mn) / np.maximum(mx, 1)
    # alevin cekirdeginden sola namlu ucuna: ilk gri (dusuk doygunluk) piksel
    xcut = xc
    for x in range(xc, 0, -1):
        col = slice(yc - 6, yc + 7)
        gri = m[col, x] & (sat[col, x] < 0.22) & (mx[col, x] > 45) & (mx[col, x] < 215)
        if gri.any():
            xcut = x + 1
            break
    m2 = m.copy()
    m2[max(0, yc - 60):yc + 60, xcut:] = False
    return m2, (xcut, yc)


# ------------------------------------------------------------- kucultme --------
def agirlik(n_cik, n_gir, kayma, adim):
    w = np.zeros((n_cik, n_gir))
    for i in range(n_cik):
        a, b = kayma + i * adim, kayma + (i + 1) * adim
        for k in range(max(0, int(np.floor(a))), min(n_gir, int(np.ceil(b)))):
            w[i, k] = max(0.0, min(b, k + 1) - max(a, k))
    return w / adim


def kucult(rgb, m, ax, ay, olcek):
    """Kaynakta (ax, ay) noktasi cikista bir izgara kosesi (ax: x cizgisi, ay: y cizgisi = ayak) olur.
    Donus: rgba (H,W,4), (i0, j0): cikis izgarasinin kaynak ucundan kayma (piksel); (ox_kose, oy_kose)."""
    h, w = m.shape
    adim = 1.0 / olcek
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
        v = np.where(ws > 0.06, a1 / np.maximum(ws, 1e-6), a2 / np.maximum(kap, 1e-6))
        out[:, :, c] = np.clip(v, 0, 255)
    out[:, :, 3] = np.where(kap >= 0.5, 255, 0)
    return out, (-i0, -j0)


def keskinlik(a):
    op = a[:, :, 3] > 0
    g = a[:, :, :3].astype(float).sum(2)
    dx = np.abs(np.diff(g, axis=1)) * (op[:, 1:] & op[:, :-1])
    dy = np.abs(np.diff(g, axis=0)) * (op[1:] & op[:-1])
    return float((dx ** 2).sum() + (dy ** 2).sum())


def kanvasa(a, ox_kose, oy_kose, ax_c, ay_c):
    """Kucuk resmi kanvasa koyar: resmin (ox_kose, oy_kose) izgara kosesi kanvasta (ax_c, ay_c)'e gelir."""
    k = np.zeros((CH, CW, 4), np.uint8)
    h, w = a.shape[:2]
    x0 = ax_c - ox_kose
    y0 = ay_c - oy_kose
    sx0, sy0 = max(0, -x0), max(0, -y0)
    sx1, sy1 = min(w, CW - x0), min(h, CH - y0)
    k[y0 + sy0:y0 + sy1, x0 + sx0:x0 + sx1] = a[sy0:sy1, sx0:sx1]
    return k


def govde_x(m):
    """Govde ortasi x (kaynak px): yuksekligin %30-%75'indeki piksellerin medyani (silah / pelerin etkisiz)."""
    ys, xs = np.where(m)
    y0, y1 = ys.min(), ys.max()
    h = y1 - y0
    s = (ys >= y0 + 0.30 * h) & (ys <= y0 + 0.75 * h)
    return float(np.median(xs[s]))


def kare_hazirla(rgb, m, olcek, yat=False, alt=None, cx=None):
    """Kaynak hucre -> kanvas (rgba, ayak cizgisi ayak tabaninda, govde x = AX)."""
    ys, xs = np.where(m)
    if alt is None:
        alt = ys.max() + 1.0
    if cx is None:
        cx = float(np.median(xs)) if yat else govde_x(m)
    adim = 1.0 / olcek
    en, enskor = None, -1
    for dx in np.linspace(-0.5 * adim, 0.5 * adim, 5):
        for dy in np.linspace(-0.5 * adim, 0.5 * adim, 5):
            k, (ik, jk) = kucult(rgb, m, cx + dx, alt + dy, olcek)
            sk = keskinlik(k)
            if sk > enskor:
                en, enskor = (k, ik, jk), sk
    k, ik, jk = en
    return kanvasa(k, ik, jk, AX, FEET)


# ---------------------------------------------------------------- palet --------
def palet_cikar(kareler, n=RENK_SAYISI):
    px = np.concatenate([k[k[:, :, 3] > 0][:, :3] for k in kareler.values()], 0)
    side = int(np.ceil(np.sqrt(len(px))))
    tuval = np.zeros((side * side, 3), np.uint8)
    tuval[:len(px)] = px
    q = Image.fromarray(tuval.reshape(side, side, 3)).quantize(colors=n, method=Image.MEDIANCUT, dither=Image.NONE)
    pp = np.array(q.getpalette()[:n * 3]).reshape(-1, 3)
    return pp.astype(np.float64)


def palete_oturt(a, pal):
    op = a[:, :, 3] > 0
    px = a[op][:, :3].astype(np.float64)
    wgt = np.array([2.0, 4.0, 3.0])
    d = (((px[:, None, :] - pal[None, :, :]) ** 2) * wgt).sum(2)
    a = a.copy()
    a[op, :3] = pal[d.argmin(1)].astype(np.uint8)
    return a


# ---------------------------------------------------------- birlestirme --------
def sinirlar(k):
    op = k[:, :, 3] > 0
    ys, xs = np.where(op)
    return ys.min(), ys.max() + 1, xs.min(), xs.max() + 1


def bel_satiri(k, bel):
    y0, y1, _, _ = sinirlar(k)
    return int(round(y0 + bel * (y1 - y0)))


def kalca_x(k, y):
    op = k[max(0, y - 2):y + 3, :, 3] > 0
    xs = np.where(op.any(0))[0]
    return (xs.min() + xs.max()) / 2.0 if len(xs) else AX


def birlestir(ust, alt, bel):
    """ust karesinin bel cizgisinin ustu + alt karesinin bel cizgisinin alti; dikis boslugu doldurulur."""
    wu = bel_satiri(ust, bel)
    wl = bel_satiri(alt, bel)
    dy = wl - wu
    dx = int(round(kalca_x(alt, wl) - kalca_x(ust, wu)))
    u = np.roll(np.roll(ust, dy, axis=0), dx, axis=1)
    cik = alt.copy()
    cik[:wl] = 0
    cik[:wl] = u[:wl]
    # alt resimde bel satirinin ustundeki (silah / pelerin) pikseller de korunmaz; dikis kontrolu:
    # yeni belin hemen ustunde opak olmayan ama altinda opak olan sutunlar -> tek satir ust satirdan uzat
    for x in range(CW):
        if cik[wl - 1, x, 3] == 0 and cik[wl, x, 3] > 0 and cik[wl - 2, x, 3] > 0:
            cik[wl - 1, x] = cik[wl, x]
    return cik


def govde_alcalt(k, bel, px):
    """Nefes: bel ustunu px kadar asagi it (ayak yerinde); alt govde ve bacaklar yerinde kalir."""
    wl = bel_satiri(k, bel)
    cik = k.copy()
    cik[:wl] = 0
    ust = np.zeros_like(k)
    ust[px:wl + px] = k[:wl]
    m = ust[:, :, 3] > 0
    cik[m] = ust[m]
    return cik


def kirp_yaz(k, ad, cap, havada=False):
    y0, y1, x0, x1 = sinirlar(k)
    a = k[y0:y1, x0:x1].copy()
    ox = AX - x0
    oy = (FEET - 18) - y0
    cap[ad] = (a, (int(ox), int(oy)))



def olum_gif(kv_dur):
    """Ones-07 olum GIF'i (kaynak/oncu07_olum.gif, 392x392, 10 kare): olcek duruş karesinin boyuna gore.
    Havadaki kareler (0-5) ayak cizgisini duruş karesindeki agirlik merkezi - ayak farkindan, yere inenler
    (6-9) maskenin alt kenarindan alir. Dondurur {ad: kanvas}."""
    im = Image.open(os.path.join(KOK, "araclar/grafik/v541/kaynak/oncu07_olum.gif"))
    kareler = []
    for i in range(im.n_frames):
        im.seek(i)
        a = np.array(im.convert("RGB")).astype(np.float64)
        m = a.max(2) > ESIK
        m = ndimage.binary_fill_holes(m)
        kareler.append((a, m))
    y0, y1, _, _ = sinirlar(kv_dur)
    olcek = (y1 - y0) / float(np.ptp(np.where(kareler[0][1].any(1))[0]) + 1)
    ys0, xs0 = np.where(kareler[0][1])
    alt0 = ys0.max() + 1.0
    cy0 = ys0.mean()
    cikti = {}
    for i, (a, m) in enumerate(kareler):
        ys, xs = np.where(m)
        if i <= 5:
            alt = ys.mean() + (alt0 - cy0)
            cx = govde_x(m) if i <= 3 else float(np.median(xs))
        else:
            alt = ys.max() + 1.0
            cx = float(np.median(xs))
        cikti["olum%d" % i] = kare_hazirla(a, m, olcek, alt=alt, cx=cx)
    return cikti, olcek


# Kizil Muhafiz vurulma (3) + olum (10): kaynak/vurulma_olum_temiz.png (1800x870, yazisiz / numarasiz; ilk
# surum vurulma_olum_sayfa.png etiketli idi). Satir 3: Kizil Muhafiz vurulma, satir 4: olum (Ones-07 satirlari
# 1-2'dedir ama Ones-07 icin v2 karelerine daha yakin olan GIF kullanildi, bkz. olum_gif).
KM_DOSYA = "vurulma_olum_temiz.png"
KM_VUR = dict(y=(460, 662), kol=[(0, 180), (180, 365), (365, 560)], sil=(0, 0))
KM_OLUM = dict(y=(680, 870), kol=[(0, 180), (180, 360), (360, 550), (550, 720), (720, 900), (900, 1080),
                                  (1080, 1260), (1260, 1440), (1440, 1620), (1620, 1800)], sil=(0, 0))
KM_ESIK = 28
KM_BOY = 47.0           # ayakta kare yuksekligi (px): v2 govdesiyle ayni (anten yok)


def km_sayfa():
    a = np.array(Image.open(os.path.join(KOK, "araclar/grafik/v541/kaynak", KM_DOSYA)).convert("RGB")).astype(np.float64)
    cikti = {}
    for ad, c in (("vur", KM_VUR), ("olum", KM_OLUM)):
        y0, y1 = c["y"]
        for i, (xa, xb) in enumerate(c["kol"]):
            rgb = a[y0:y1, xa:xb].copy()
            m = rgb.max(2) > KM_ESIK
            sx, sy = c["sil"]
            # etiket metni: sol ustteki dikdortgen (x < sx, y < sy - y0)
            if xa < sx and sy > 0:
                m[:max(0, sy - y0), :max(0, sx - xa)] = False
            m = ndimage.binary_opening(m, structure=np.ones((2, 2)))
            m = parca_temizle(rgb, ndimage.binary_fill_holes(m), ad)
            ys, xs = np.where(m)
            ya, yb, xa2, xb2 = max(0, ys.min() - 3), ys.max() + 4, max(0, xs.min() - 3), xs.max() + 4
            cikti["%s%d" % (ad, i)] = (rgb[ya:yb, xa2:xb2], m[ya:yb, xa2:xb2])
    return cikti


def km_vurulma_olum():
    """Dondurur ({ad: kanvas}, olcek): olcek ayakta karenin (olum0) yuksekligini KM_BOY'a getirir."""
    ham = km_sayfa()
    rgb0, m0 = ham["olum0"]
    h0 = float(np.ptp(np.where(m0.any(1))[0]) + 1)
    olcek = KM_BOY / h0
    ys0, xs0 = np.where(m0)
    alt0 = ys0.max() + 1.0
    cy0 = ys0.mean()
    cikti = {}
    for ad, (rgb, m) in ham.items():
        ys, xs = np.where(m)
        idx = int(ad[-1]) if ad.startswith("vur") else int(ad[4:])
        if ad.startswith("vur") or idx == 0:
            alt = ys.max() + 1.0
            cx = govde_x(m)
        elif idx <= 3:
            alt = ys.mean() + (alt0 - cy0)
            cx = float(np.median(xs)) if idx > 1 else govde_x(m)
        else:
            alt = ys.max() + 1.0
            cx = float(np.median(xs))
        cikti[ad] = kare_hazirla(rgb, m, olcek, alt=alt, cx=cx)
    return cikti, olcek


# 8 karelik kosu dongusu (kullanicinin ek sayfalari): kaynak/o7_kosu8.png, kaynak/km_kosu8.png (siyah zemin,
# tek satir, yazisiz). v2 sayfasindaki 6 karelik kosunun yerine gecer; capraz / dik nisan birlesimleri de bu
# kareler arasindan yeniden uretilir. Kareler soldan saga 8 bilesen.
KOSU8 = {"o7": "o7_kosu8.png", "km": "km_kosu8.png"}
KOSU_KARE = 8


def kosu8(on):
    a = np.array(Image.open(os.path.join(KOK, "araclar/grafik/v541/kaynak", KOSU8[on])).convert("RGB")).astype(np.float64)
    m = a.max(2) > 28
    lab, n = ndimage.label(ndimage.binary_dilation(m, iterations=4), structure=np.ones((3, 3)))
    parcalar = []
    for i, sl in enumerate(ndimage.find_objects(lab), 1):
        h = sl[0].stop - sl[0].start
        w = sl[1].stop - sl[1].start
        if h * w > 600:
            parcalar.append((sl[1].start, i, sl))
    parcalar.sort()
    assert len(parcalar) == KOSU_KARE, len(parcalar)
    kareler = []
    for _, i, sl in parcalar:
        y0, y1, x0, x1 = max(0, sl[0].start - 4), sl[0].stop + 4, max(0, sl[1].start - 4), sl[1].stop + 4
        mm = m[y0:y1, x0:x1] & ndimage.binary_dilation(lab[y0:y1, x0:x1] == i, iterations=4)
        mm = ndimage.binary_fill_holes(mm)
        kareler.append((a[y0:y1, x0:x1], mm))
    return kareler

# ------------------------------------------------------------- ana akis --------
def uret(on):
    ayar = KARAKTERLER[on]
    sayfa = sayfa_oku(ayar["dosya"])
    hc = hucreler(sayfa)
    olcek = ayar["olcek"]
    uc = {}
    ham = {}
    for ad, (rgb, m) in hc.items():
        m = parca_temizle(rgb, m, ad)
        if ad == "ates":
            m, uc_kaynak = alev_sil(rgb, m)
            uc["ates"] = uc_kaynak
        ham[ad] = (rgb, m)
    kv = {}
    for ad, (rgb, m) in ham.items():
        kv[ad] = kare_hazirla(rgb, m, olcek, yat=(ad == "yat"))
    y0d, y1d, _, _ = sinirlar(kv["dur"])
    kk8 = kosu8(on)
    h8 = float(np.median([np.ptp(np.where(m.any(1))[0]) + 1 for _, m in kk8]))
    olcek8 = (y1d - y0d) / h8
    print(on, "kosu8 olcegi: %.4f" % olcek8)
    for i, (rgb, m) in enumerate(kk8):
        kv["r%d" % i] = kare_hazirla(rgb, m, olcek8)
    # ziplama / inis: yuksekligi YUKSEKLIK'e gore ortala (alt bosluk)
    for ad in ("z1", "z2"):
        y0, y1, _, _ = sinirlar(kv[ad])
        bosluk = max(0, (YUKSEKLIK - (y1 - y0)) // 2)
        kv[ad] = np.roll(kv[ad], -bosluk, axis=0)
    if on == "o7":
        gk, gol = olum_gif(kv["dur"])
        print("o7 olum GIF olcegi: %.4f" % gol)
        kv.update(gk)
    if on == "km":
        kk, kol = km_vurulma_olum()
        print("km vurulma/olum olcegi: %.4f" % kol)
        kv.update(kk)
    pal = palet_cikar(kv, RENK_SAYISI + (6 if on == "o7" else (8 if on == "km" else 0)))
    kv = {a: palete_oturt(k, pal) for a, k in kv.items()}
    bel = ayar["bel"]
    cikti = {}
    kirp_yaz(kv["dur"], on + "_dur", cikti)
    kirp_yaz(kv["ates"], on + "_dur_f", cikti)
    kirp_yaz(kv["yu"], on + "_dur_y", cikti)
    kirp_yaz(kv["cu"], on + "_dur_u", cikti)
    kirp_yaz(kv["cd"], on + "_dur_d", cikti)
    kirp_yaz(govde_alcalt(kv["dur"], bel, 1), on + "_bekle_1", cikti)
    kirp_yaz(kv["yat"], on + "_yat", cikti)
    kirp_yaz(kv["inis"], on + "_inis", cikti)
    for i in range(KOSU_KARE):
        k = kv["r%d" % i]
        kirp_yaz(k, "%s_kos_n_%d" % (on, i), cikti)
        kirp_yaz(birlestir(kv["cu"], k, bel), "%s_kos_u_%d" % (on, i), cikti)
        kirp_yaz(birlestir(kv["cd"], k, bel), "%s_kos_d_%d" % (on, i), cikti)
    for j, z in enumerate(("z1", "z2")):
        kirp_yaz(kv[z], "%s_zipla_f_%d" % (on, j), cikti)
        kirp_yaz(birlestir(kv["cu"], kv[z], bel), "%s_zipla_u_%d" % (on, j), cikti)
        kirp_yaz(birlestir(kv["yu"], kv[z], bel), "%s_zipla_y_%d" % (on, j), cikti)
        kirp_yaz(birlestir(kv["cd"], kv[z], bel), "%s_zipla_d_%d" % (on, j), cikti)
        kirp_yaz(birlestir(kv["cd"], kv[z], bel), "%s_zipla_a_%d" % (on, j), cikti)
    if on == "km":
        for i in range(10):
            kirp_yaz(kv["olum%d" % i], "km_olum_%d" % i, cikti)
        for i in range(3):
            kirp_yaz(kv["vur%d" % i], "km_sendele_%d" % i, cikti)
    if on == "o7":
        for i in range(10):
            kirp_yaz(kv["olum%d" % i], "o7_olum_%d" % i, cikti)
        kirp_yaz(kv["olum1"], "o7_sendele_0", cikti)      # vurulma sendelemesi = GIF 2-3. kareler
        kirp_yaz(kv["olum2"], "o7_sendele_1", cikti)
    return cikti, uc, kv, pal, olcek


def uc_nokta(k, yon, ox_min=None):
    """Kanvasta namlu ucu: silahin nisan yonundeki en uc noktasi + 2 px. yon: 'sag', 'cu', 'yu', 'cd'."""
    op = k[:, :, 3] > 0
    ys, xs = np.where(op)
    top = ys.min()
    yuk = ys.max() - top
    if yon == "sag":
        s = (ys >= top + 0.15 * yuk) & (ys <= top + 0.65 * yuk)
        sk = np.where(s, xs, -999)
        i = int(np.argmax(sk))
        return xs[i] + 2.0, float(ys[i])
    if yon == "cu":
        sk = xs - ys
        i = int(np.argmax(sk))
        return xs[i] + 1.4, ys[i] - 1.4
    if yon == "yu":
        s = xs >= AX + 1
        sk = np.where(s, -ys, -999)
        i = int(np.argmax(sk))
        return float(xs[i]), ys[i] - 2.0
    if yon == "cd":
        s = (ys <= top + 0.62 * yuk) & (xs >= AX)
        sk = np.where(s, xs + ys, -999)
        i = int(np.argmax(sk))
        return xs[i] + 1.4, ys[i] + 1.4


def namlu_tablosu(on, kv, cikti):
    """{"nisan,durum": [x, y]}: ayak cizgisine ve govde ortasina gore (Tabanca.KOMANDO_NAMLU ile ayni olcut)."""
    YER, KOS, HAVA = 0, 1, 2
    t = {}

    def ekle(i, d, uc):
        t["%d,%d" % (i, d)] = [round(float(uc[0] - AX), 1), round(float(uc[1] - FEET), 1)]

    def kanvas(ad):
        a, (ox, oy) = cikti[on + "_" + ad]
        y0 = (FEET - 18) - oy
        x0 = AX - ox
        k = np.zeros((CH, CW, 4), np.uint8)
        k[y0:y0 + a.shape[0], x0:x0 + a.shape[1]] = a
        return k

    ekle(2, YER, uc_nokta(kanvas("dur_f"), "sag"))
    ekle(0, YER, uc_nokta(kanvas("dur_y"), "yu"))
    ekle(5, YER, uc_nokta(kanvas("yat"), "sag"))
    ekle(4, YER, uc_nokta(kanvas("yat"), "sag"))
    for d_, ad in ((KOS, "kos_%s_%d"), ):
        un = [uc_nokta(kanvas(ad % ("n", i)), "sag") for i in range(KOSU_KARE)]
        ekle(2, KOS, (np.mean([u[0] for u in un]), np.mean([u[1] for u in un])))
        uu = [uc_nokta(kanvas(ad % ("u", i)), "cu") for i in range(KOSU_KARE)]
        ekle(1, KOS, (np.mean([u[0] for u in uu]), np.mean([u[1] for u in uu])))
        ud = [uc_nokta(kanvas(ad % ("d", i)), "cd") for i in range(KOSU_KARE)]
        ekle(3, KOS, (np.mean([u[0] for u in ud]), np.mean([u[1] for u in ud])))
    ekle(2, HAVA, uc_nokta(kanvas("zipla_f_0"), "sag"))
    ekle(1, HAVA, uc_nokta(kanvas("zipla_u_0"), "cu"))
    ekle(0, HAVA, uc_nokta(kanvas("zipla_y_0"), "yu"))
    ekle(3, HAVA, uc_nokta(kanvas("zipla_d_0"), "cd"))
    u = uc_nokta(kanvas("zipla_d_0"), "cd")
    ekle(6, HAVA, (u[0] - 4, u[1] + 2))
    return t


def portre_yaz(on, kv):
    """HUD portresi 18x16: duruş karesinin miğfer / omuz bolgesi (kafanin ortasi, ust kenar)."""
    k = kv["dur"]
    op = k[:, :, 3] > 0
    ys, xs = np.where(op)
    top = ys.min() + (3 if on == "km" else 0)       # km: anteni kirp
    sel = op[top + 2:top + 12, :AX + 6]
    cols = np.where(sel.sum(0) >= 3)[0]
    cx = int(round((cols.min() + cols.max()) / 2.0))
    x0 = cx - 9
    kes = k[top:top + 16, x0:x0 + 18].copy()
    Image.fromarray(kes).save(os.path.join(KOK, "assets/v36/hud/portre_%s.png" % on))
    Image.fromarray(kes).save(os.path.join(KOK, "assets/v36/hud/portre_%s_2.png" % on))


def yaz(on):
    cikti, uc, kv, pal, olcek = uret(on)
    cj = os.path.join(UST_DIR, "capalar.json")
    capalar = json.load(open(cj))
    for ad, (a, (ox, oy)) in cikti.items():
        Image.fromarray(a).save(os.path.join(UST_DIR, ad + ".png"))
        capalar[ad] = [ox, oy]
    json.dump(capalar, open(cj, "w"), indent=1, sort_keys=True)
    nj = os.path.join(UST_DIR, "karakter_namlu.json")
    tum = json.load(open(nj)) if os.path.exists(nj) else {}
    tum[on] = namlu_tablosu(on, kv, cikti)
    json.dump(tum, open(nj, "w"), indent=1, sort_keys=True)
    portre_yaz(on, kv)
    print(on, "yazildi:", len(cikti), "kare;", "namlu:", tum[on])
    return cikti


def kontak(dizin):
    os.makedirs(dizin, exist_ok=True)
    Z = 4
    for on in KARAKTERLER:
        cikti, uc, kv, pal, olcek = uret(on)
        adlar = list(cikti)
        sut = 8
        hucre = (70 * Z, 62 * Z)
        satir = (len(adlar) + sut - 1) // sut
        im = Image.new("RGBA", (sut * hucre[0], satir * hucre[1]), (58, 58, 64, 255))
        d = ImageDraw.Draw(im)
        for i, ad in enumerate(adlar):
            a, (ox, oy) = cikti[ad]
            ci, cj_ = i % sut, i // sut
            x = ci * hucre[0] + 6 * Z
            y = cj_ * hucre[1] + 56 * Z - (oy + 18) * Z      # ayak cizgisi hucrede y = 40*Z
            sp = Image.fromarray(a).resize((a.shape[1] * Z, a.shape[0] * Z), Image.NEAREST)
            im.alpha_composite(sp, (int(x + (28 - ox) * Z), int(y)))
            d.line([(x + 28 * Z, y - 4), (x + 28 * Z, y + (oy + 18) * Z + 4)], fill=(255, 0, 255, 255))
            d.line([(ci * hucre[0], cj_ * hucre[1] + 56 * Z), ((ci + 1) * hucre[0], cj_ * hucre[1] + 56 * Z)],
                   fill=(0, 255, 255, 120))
            d.text((ci * hucre[0] + 2, cj_ * hucre[1] + 2), ad.replace(on + "_", ""), fill=(255, 255, 0, 255))
        im.save(os.path.join(dizin, "kontak_%s.png" % on))
        print("kontak", on, im.size)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        kontak(sys.argv[2])
    else:
        for on in KARAKTERLER:
            yaz(on)
