"""v5.39: kullanicinin verdigi sprite sayfasini (kaynak/kullanici_sayfa.png, 1536x1024, saf siyah
zemin) oyuna kazir.

  Satir 1: asker ATES   (8 kare)        -> <set>_ates_0..7
  Satir 2: asker OLUM   (9 kare)        -> <set>_olum_0..8   (kan yok: ilk karedeki kirmizi leke kivilcim)
  Satir 3-4: BUYUK PATLAMA (16 kare)    -> patlama_b_0..15

Yontem
  * Dilimleme: siyah zemine gore esik (maks kanal) -> kucuk lekeler elenir, delikler dolar;
    her satirin kare siniri sutun bosluklarindan (>= 10 px) otomatik bulunur.
  * Saydamlik: kenar anti-alias'i esikle kesilir (yari saydam kenar yok): alfa = kapsama >= 0.5.
  * Kucultme: alan ortalamasi (kutu suzgeci), YALNIZ on plan piksellerinin renkleriyle (siyah
    zeminle karisan kenar rengi koyulasmaz; renk icin maske 2 px asindirilir).
  * Asker: oyundaki c_kos_0 ile ayni boy (35 px) ve capa (ayak cizgisi + 15 = kaynak ayak satiri;
    govde merkezi x). Renkler c setinin 40 renkli paletine en yakin renge oturtulur; diger asker
    setlerine (k m o t u x z) c -> set renk eslemesi c_*/set_* karelerinden cikarilir (sekiller ayni).
  * Patlama: tum kareler tek olcek (0.30), tek ortak palet (medyan kesme, 32 renk), capa = izgara
    hucresinin merkezi.

    python3 kullanici_sayfa.py            # PNG'leri + capalar.json'u yazar
    python3 kullanici_sayfa.py --kontak DIZIN   # kontak sayfalari
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

KOK = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
KAYNAK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "kaynak", "kullanici_sayfa.png")
UST_DIR = os.path.join(KOK, "assets/v57/sprite")
SETLER = ["c", "k", "m", "o", "t", "u", "x", "z"]

ESIK = 10                 # siyah zemin: maks kanal bu degerin ustuyse on plan
ASKER_OLCEK = 35.0 / 153.0
PATLAMA_OLCEK = 0.30
GOVDE_X = 92.0            # ates satirinda govde merkezi (hucre icinde, kaynak px)
YER = 199                 # ates satirinda ayak cizgisi (ilk bos satir)
OLUM_YER = 459            # olum satirinda zemin (ilk bos satir ~ son opak + 1)
PAT_Y = (628.0, 884.0)    # patlama satirlari 3 / 4 icin ates topu merkezi (kaynak y)

sayfa = np.array(Image.open(KAYNAK).convert("RGB")).astype(np.int32)


# ----------------------------------------------------------------- dilimleme --
def maske_yap(rgb, esik=ESIK, min_alan=14):
    """Siyah zemine gore on plan maskesi; kucuk lekeler elenir, ic delikler dolar."""
    m = rgb.max(2) > esik
    m = ndimage.binary_opening(m, structure=np.ones((2, 2)))
    lab, n = ndimage.label(m, structure=np.ones((3, 3)))
    if n:
        alan = ndimage.sum(m, lab, range(1, n + 1))
        for i, a in enumerate(alan, 1):
            if a < min_alan:
                m[lab == i] = False
    return ndimage.binary_fill_holes(m)


def araliklar(v, bosluk):
    """v>0 olan ardisik dizilerin (bas, son) listesi; `bosluk`tan kucuk bosluklar birlesir."""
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


TUM_MASKE = maske_yap(sayfa)


def dilimle():
    """[(satir0, satir1, [(sutun0, sutun1), ...]), ...] (kapsayici)."""
    sat = []
    for (a, b) in araliklar(TUM_MASKE.sum(1), 12):
        sut = araliklar(TUM_MASKE[a:b + 1].sum(0), 10)
        sat.append((a, b, sut))
    return sat


# ------------------------------------------------------------ kucultme --------
def agirlik(n_cik, n_gir, kayma, adim):
    """(n_cik x n_gir) alan ortalamasi matrisi: cikis i, girdi [kayma+i*adim, kayma+(i+1)*adim)."""
    w = np.zeros((n_cik, n_gir))
    for i in range(n_cik):
        a, b = kayma + i * adim, kayma + (i + 1) * adim
        for k in range(max(0, int(np.floor(a))), min(n_gir, int(np.ceil(b)))):
            w[i, k] = max(0.0, min(b, k + 1) - max(a, k))
    return w / adim


def kucult(rgb, m, capa, olcek, esik_alfa=0.5):
    """rgb (h,w,3), m (h,w) bool, capa (ax, ay) kaynak px. Kucuk karenin capasi tam piksel sinirinda.
    Donus: rgba (H,W,4) uint8, (ox, oy) yeni capa."""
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
    # renk: asindirilmis maskeyle (kenar anti-alias'i siyahla karisik)
    me = ndimage.binary_erosion(m, iterations=2).astype(float)
    ch = []
    for c in range(3):
        ch.append(wy @ (rgb[:, :, c] * me) @ wx.T)
    ws = wy @ me @ wx.T
    ch2 = []
    for c in range(3):
        ch2.append(wy @ (rgb[:, :, c] * mf) @ wx.T)
    out = np.zeros((ny, nx, 4), np.uint8)
    for c in range(3):
        a = np.where(ws > 0.06, ch[c] / np.maximum(ws, 1e-6), ch2[c] / np.maximum(kap, 1e-6))
        out[:, :, c] = np.clip(a, 0, 255)
    out[:, :, 3] = np.where(kap >= esik_alfa, 255, 0)
    return out, (-i0, -j0)


def kirp(a, capa):
    """Saydam kenarlari kirp; capa'yi kaydir."""
    op = a[:, :, 3] > 0
    if not op.any():
        return a, capa
    ys = np.where(op.any(1))[0]
    xs = np.where(op.any(0))[0]
    return a[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1].copy(), (capa[0] - xs[0], capa[1] - ys[0])


# ------------------------------------------------------------ renk paleti -----
def oyun_kare(anahtar):
    """c_kos_0 gibi oyun karesi (assets/v57/sprite ya da atlas): RGBA dizisi ya da None."""
    p = os.path.join(UST_DIR, anahtar + ".png")
    if os.path.exists(p):
        return np.array(Image.open(p).convert("RGBA"))
    idx = _atlas_idx()
    if anahtar in idx:
        x, y, w, h, ox, oy = idx[anahtar]
        return np.array(_atlas().crop((x, y, x + w, y + h)))
    return None


_at = {}


def _atlas():
    if "a" not in _at:
        _at["a"] = Image.open(os.path.join(KOK, "assets/sprites.png")).convert("RGBA")
    return _at["a"]


def _atlas_idx():
    if "i" not in _at:
        _at["i"] = json.load(open(os.path.join(KOK, "assets/sprites.json")))
    return _at["i"]


KARELER = ["kos_%d" % i for i in range(33)] + ["27_1", "24_1", "vurul", "dur_1", "nisan", "26_1"]


def c_paleti():
    from collections import Counter
    sayi = Counter()
    for k in KARELER:
        a = oyun_kare("c_" + k)
        if a is None:
            continue
        for p in a[a[:, :, 3] > 0][:, :3]:
            sayi[tuple(int(v) for v in p)] += 1
    return [c for c, _ in sayi.most_common()]


def set_esleme(s, pal):
    """c rengi -> s setinin rengi (ayni sekilli kareler piksel piksel karsilastirilir)."""
    from collections import Counter, defaultdict
    mp = defaultdict(Counter)
    for k in KARELER:
        a = oyun_kare("c_" + k)
        b = oyun_kare(s + "_" + k)
        if a is None or b is None or a.shape != b.shape:
            continue
        m = (a[:, :, 3] > 0) & (b[:, :, 3] > 0)
        for pa, pb in zip(a[m][:, :3], b[m][:, :3]):
            mp[tuple(int(v) for v in pa)][tuple(int(v) for v in pb)] += 1
    return {c: mp[c].most_common(1)[0][0] for c in pal if c in mp}


def palete_oturt(a, pal):
    """RGBA karenin opak piksellerini paletteki en yakin renge (agirlikli RGB) oturtur."""
    p = np.array(pal, np.float64)
    op = a[:, :, 3] > 0
    px = a[op][:, :3].astype(np.float64)
    wgt = np.array([2.0, 4.0, 3.0])
    d = (((px[:, None, :] - p[None, :, :]) ** 2) * wgt).sum(2)
    a[op, :3] = p[d.argmin(1)].astype(np.uint8)
    return a


def esle(a, es):
    b = a.copy()
    op = b[:, :, 3] > 0
    px = b[op][:, :3]
    yeni = np.array([es.get(tuple(int(v) for v in p), tuple(int(v) for v in p)) for p in px], np.uint8)
    b[op, :3] = yeni
    return b


# -------------------------------------------------------------- kare dizileri -----
def kirmizi_duzelt(rgb, m):
    """Kan yok: belirgin kirmizi pikselleri kivilcim turuncusuna / sicak sariya cevirir."""
    r = rgb[:, :, 0].astype(float)
    g = rgb[:, :, 1].astype(float)
    b = rgb[:, :, 2].astype(float)
    kirmizi = m & (r > 90) & (r > 1.7 * g) & (r > 1.5 * b)
    if kirmizi.any():
        t = np.clip(r / 220.0, 0, 1)        # parlaklik: turuncu (255,150,40) .. sicak sari (255,220,140)
        rgb = rgb.copy()
        rgb[kirmizi, 0] = 255
        rgb[kirmizi, 1] = (150 + 70 * t)[kirmizi]
        rgb[kirmizi, 2] = (40 + 100 * t)[kirmizi]
    return rgb, int(kirmizi.sum())


def olum_sutunlari(sat):
    """2. satirin 9 karesi: son karenin kopuk lekeleri (kucuk bosluk) tek kare sayilir."""
    a, b, sut = sat[1]
    sut = list(sut)
    # 9 kare beklenir; genis bosluklarla 9'dan fazla ciktiysa en yakin komsulari birlestir
    while len(sut) > 9:
        gap = [sut[i + 1][0] - sut[i][1] for i in range(len(sut) - 1)]
        k = int(np.argmin(gap))
        sut[k:k + 2] = [(sut[k][0], sut[k + 1][1])]
    return sut


def yaz_png(anahtar, a, capa, capalar):
    Image.fromarray(a).save(os.path.join(UST_DIR, anahtar + ".png"))
    capalar[anahtar] = [int(capa[0]), int(capa[1])]


def tum_kareler():
    """Dondurur: dict ad -> liste[(rgba, capa)] (c paletine oturtulmus) ve patlama (ortak paletli)."""
    sat = dilimle()
    olum_sut = olum_sutunlari(sat)
    sat[1] = (sat[1][0], sat[1][1], olum_sut)
    pal = c_paleti()
    cikti = {"ates": [], "olum": [], "patlama": []}

    # --- ates satiri
    a, b, sut = sat[0]
    f = ASKER_OLCEK
    for i in range(8):
        c0, c1 = sut[i]
        y0, y1 = a - 6, b + 7
        x0, x1 = i * 192, i * 192 + 192
        x0 = max(0, min(x0, c0 - 6))
        x1 = min(sayfa.shape[1], max(x1, c1 + 7))
        rgb = sayfa[y0:y1, x0:x1].astype(np.float64)
        m = TUM_MASKE[y0:y1, x0:x1].copy()
        m[:, :c0 - x0] = False
        m[:, c1 - x0 + 1:] = False
        capa = ((i * 192 + GOVDE_X) - x0, YER - y0)
        # x evresi arama: en keskin kutu izgarasi
        en, enskor = None, -1
        for dx in np.linspace(-0.5 / f, 0.5 / f, 5):
            k, cp = kucult(rgb, m, (capa[0] + dx, capa[1]), f)
            skor = keskinlik(k)
            if skor > enskor:
                en, enskor = (k, cp), skor
        k, cp = en
        cp = (cp[0], cp[1] - 15)       # capa = nesne merkezi; ayak cizgisi merkezin 15 px altinda
        k, cp = kirp(palete_oturt(k, pal), cp)
        cikti["ates"].append((k, cp))

    # --- olum satiri
    a, b, sut = sat[1]
    ort_ayakta = None
    kayit = []
    for i in range(9):
        c0, c1 = sut[i]
        y0, y1 = a - 6, b + 7
        x0, x1 = max(0, c0 - 6), min(sayfa.shape[1], c1 + 7)
        rgb = sayfa[y0:y1, x0:x1].astype(np.float64)
        m = TUM_MASKE[y0:y1, x0:x1].copy()
        m[:, :c0 - x0] = False
        m[:, c1 - x0 + 1:] = False
        rgb, nkirmizi = kirmizi_duzelt(rgb, m)
        if nkirmizi:
            print("  olum karesi %d: %d kirmizi piksel kivilcima cevrildi" % (i, nkirmizi))
        yy, xx = np.nonzero(m)
        kayit.append((rgb, m, x0, y0, xx.mean(), yy.mean(), yy.max() + 1))
    # ayakta (0): agirlik merkezi ile ayak arasi (kaynak px)
    ort0 = kayit[0][5]
    alt0 = kayit[0][6]
    for i, (rgb, m, x0, y0, cx, cy, alt) in enumerate(kayit):
        if i == 0:
            capa = (cx, alt0)
        elif i <= 2:
            # havada: govdenin agirlik merkezi, ayakta duran karedeki yerinde (ayak = agirlik merkezi + ayarli fark)
            capa = (cx, cy + (alt0 - ort0))
        else:
            # yere inmis: zemin cizgisi. Sicrama / yatan govde alt satiri = ayak cizgisi
            capa = (cx, alt)
        # 3. kare gecis: agirlik merkezi hizasi ile zemin arasinda en fazla ayak cizgisini asma
        if i == 3:
            capa = (cx, min(cy + (alt0 - ort0), alt))
        en, enskor = None, -1
        for dx in np.linspace(-0.5 / f, 0.5 / f, 5):
            k, cp = kucult(rgb, m, (capa[0] + dx, capa[1]), f)
            skor = keskinlik(k)
            if skor > enskor:
                en, enskor = (k, cp), skor
        k, cp = en
        cp = (cp[0], cp[1] - 15)       # capa = nesne merkezi; ayak cizgisi merkezin 15 px altinda
        k, cp = kirp(palete_oturt(k, pal), cp)
        cikti["olum"].append((k, cp))

    # --- patlama
    kaynaklar = []
    for r in (2, 3):
        a, b, sut = sat[r]
        for i in range(8):
            c0, c1 = sut[i]
            y0, y1 = a - 6, b + 7
            x0, x1 = max(0, c0 - 6), min(sayfa.shape[1], c1 + 7)
            rgb = sayfa[y0:y1, x0:x1].astype(np.float64)
            m = maske_yap(sayfa[y0:y1, x0:x1], esik=22, min_alan=10)
            m[:, :c0 - x0] = False
            m[:, c1 - x0 + 1:] = False
            capa = (i * 192 + 96 - x0, PAT_Y[r - 2] - y0)
            k, cp = kucult(rgb, m, capa, PATLAMA_OLCEK)
            kaynaklar.append((k, cp))
    # ortak palet (medyan kesme)
    px = np.concatenate([k[k[:, :, 3] > 0][:, :3] for k, _ in kaynaklar], 0)
    n = int(np.ceil(np.sqrt(len(px))))
    tuval = np.zeros((n * n, 3), np.uint8)
    tuval[:len(px)] = px
    q = Image.fromarray(tuval.reshape(n, n, 3)).quantize(colors=32, method=Image.MEDIANCUT, dither=Image.NONE)
    pp = np.array(q.getpalette()[:96]).reshape(-1, 3)
    pal_p = [tuple(int(v) for v in c) for c in pp]
    for k, cp in kaynaklar:
        k = palete_oturt(k, pal_p)
        k, cp = kirp(k, cp)
        cikti["patlama"].append((k, cp))
    return cikti, pal


def keskinlik(a):
    """Dusuk = bulanik: komsu piksel renk farki toplaminin kare ortalamasi (kenarlar kisa ve sert olmali)."""
    op = a[:, :, 3] > 0
    g = a[:, :, :3].astype(float).sum(2)
    dx = np.abs(np.diff(g, axis=1)) * (op[:, 1:] & op[:, :-1])
    dy = np.abs(np.diff(g, axis=0)) * (op[1:] & op[:-1])
    # farklar tek piksel yerine sert tek adimda toplanirsa kare toplam yuksektir
    return float((dx ** 2).sum() + (dy ** 2).sum())


def yaz():
    cikti, pal = tum_kareler()
    capalar = json.load(open(os.path.join(UST_DIR, "capalar.json")))
    for s in SETLER:
        es = None if s == "c" else set_esleme(s, pal)
        for ad, anah in (("ates", "ates"), ("olum", "olum")):
            for i, (k, cp) in enumerate(cikti[ad]):
                kk = k if es is None else esle(k, es)
                yaz_png("%s_%s_%d" % (s, anah, i), kk, cp, capalar)
    for i, (k, cp) in enumerate(cikti["patlama"]):
        yaz_png("patlama_b_%d" % i, k, cp, capalar)
    json.dump(capalar, open(os.path.join(UST_DIR, "capalar.json"), "w"), indent=1, sort_keys=True)
    print("yazildi: ates", len(cikti["ates"]), "olum", len(cikti["olum"]), "patlama", len(cikti["patlama"]))
    return cikti


# ---------------------------------------------------------------- kontak --------
def kontak(dizin):
    os.makedirs(dizin, exist_ok=True)
    cikti, pal = tum_kareler()
    sat = dilimle()
    sat[1] = (sat[1][0], sat[1][1], olum_sutunlari(sat))
    Z = 4
    bg = (58, 58, 64, 255)

    def kaynak_kare(satir, i):
        a, b, sut = sat[satir]
        c0, c1 = sut[i]
        return Image.fromarray(sayfa[a - 6:b + 7, max(0, c0 - 6):c1 + 7].astype(np.uint8))

    for ad, satirlar, olcek in (("ates", [0], ASKER_OLCEK), ("olum", [1], ASKER_OLCEK), ("patlama", [2, 3], PATLAMA_OLCEK)):
        kareler = cikti[ad]
        n = len(kareler)
        kaynaklar = []
        if ad == "patlama":
            for r in (2, 3):
                kaynaklar += [kaynak_kare(r, i) for i in range(8)]
        else:
            kaynaklar = [kaynak_kare(satirlar[0], i) for i in range(n)]
        # hucre boyu: oyun karesi x Z, kaynak kare olcek*Z ile ayni olcekte (LANCZOS)
        hw = max(max(k.shape[1] for k, _ in kareler), 40)
        hh = max(max(k.shape[0] for k, _ in kareler), 40)
        cw, ch = (hw + 4) * Z, (hh + 4) * Z
        sut = 8 if n > 9 else n
        satir_say = (n + sut - 1) // sut
        sh = Image.new("RGBA", (cw * sut, ch * satir_say * 2), bg)
        for i, ((k, cp), src) in enumerate(zip(kareler, kaynaklar)):
            r, c = divmod(i, sut)
            # kaynak (ust)
            sw, shh = int(src.width * olcek * Z), int(src.height * olcek * Z)
            sres = src.resize((max(1, sw), max(1, shh)), Image.LANCZOS).convert("RGBA")
            sh.alpha_composite(sres, (c * cw + 2, r * ch * 2 + 2))
            # oyun karesi (alt)
            g = Image.fromarray(k).resize((k.shape[1] * Z, k.shape[0] * Z), Image.NEAREST)
            sh.alpha_composite(g, (c * cw + 2, r * ch * 2 + ch + 2))
        sh.save(os.path.join(dizin, "kontak_%s.png" % ad))
    # c_kos_0 karsilastirma + set ornekleri
    print("kontak yazildi:", dizin)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        kontak(sys.argv[2])
    else:
        yaz()
