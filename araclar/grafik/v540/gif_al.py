"""v5.40: kullanicinin verdigi saydam zeminli RGBA kare dizilerini oyuna kazir (6x buyutulmus piksel sanati).

  YENGEC (kaynak/yengec/*/frame_NN.png, 210x216):
    yurume 8  -> yengec_yuru_0..7        saldiri 8 -> yengec_saldiri_0..7
    olum  10  -> yengec_olum_0..9  (+ yengec_olum_N_s: parlak mor/beyaz yildiz kisik surum)
  KOMANDO (kaynak/komando/*/, 320x320):
    bekleme 8 -> pg_bekle_0..7  (ayakta nefes; RGBA kareler oyun boyunda birebir ayni cikti, bu yuzden
                 gercek govde hareketi olan ilk GIF: kaynak/komando_bekle.gif)
    olum   12 -> pg_olum_0..11  (0-2 duruyor/isabet/sarsilma, 3-6 savrulma, 7-8 carpma, 9-11 yatis+duman)
                 pg_sendele_0..2 = olumun ilk 3 karesi (olumcul olmayan vurulma sendelemesi)
    ates    8 -> pg_ates_0..7   (namlu alevi/kivilcimi silinir; ates kodla cizilir). RGBA kareler de alev
                 silinince birebir ayni; kaynak/komando_ates_e.gif ve _f.gif'ten kare kare daha temiz secilir.

Yontem
  * Kareler tam 6x buyutulmus; kare basina izgara fazi kenar enerjisinden bulunur (guven > 0.6 ise
    kayipsiz: capa izgaraya oturtulur, her 6x6 blok tek piksel). Dondurulmus / yumusak kenarli kareler
    (olum 2-9, yengecin bazi olum kareleri) icin 6x6 alt-piksel fazindan en keskin olan secilir.
  * Kucultme: alan ortalamasi (yalniz on plan renkleriyle), yari saydam kenar yok (alfa >= 0.5);
    renkler oyunun paletine (komando 11, yengec 12 renk) oturtulur.
  * Komando capasi: ayak cizgisi (kare dibi) + bacak merkezi pg_08_0 ile ayni x'e (kayma yok);
    savrulan karelerde govde agirlik merkezi (fizik hareketi zaten veriyor, kare icinde ayri kayma yok).
  * Yengec capasi: kabuk (mavi) merkezi oyundaki yengec_0..3'un capa ofsetine; tuval sabit.
  * Kan: olum karesinde acik pembe/kirmizi leke kivilcim turuncusuna cevrilir.

    python3 gif_al.py                 # PNG'leri + capalar.json'u yazar
    python3 gif_al.py --kontak DIZIN  # kontak sayfalari
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

KOK = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
KAY = os.path.join(os.path.dirname(os.path.abspath(__file__)), "kaynak")
UST_DIR = os.path.join(KOK, "assets/v57/sprite")
AYAK = 18          # komando: karenin kokunun ayaktan yuksekligi (OyuncuGorunum.AYAK)


# ------------------------------------------------------------------ yukleme --
def gif_kareleri(ad):
    im = Image.open(os.path.join(KAY, ad))
    out = []
    for i in range(im.n_frames):
        im.seek(i)
        out.append(np.array(im.convert("RGB")).astype(np.float64))
    return out


def png_kareleri(klasor):
    d = os.path.join(KAY, "yengec", klasor)
    out = []
    for f in sorted(os.listdir(d)):
        if f.endswith(".png"):
            a = np.array(Image.open(os.path.join(d, f)).convert("RGBA"))
            out.append(a)
    return out


# ------------------------------------------------------------- oyun kareleri --
_at = {}


def atlas():
    if "a" not in _at:
        _at["a"] = Image.open(os.path.join(KOK, "assets/sprites.png")).convert("RGBA")
        _at["i"] = json.load(open(os.path.join(KOK, "assets/sprites.json")))
    return _at["a"], _at["i"]


def oyun_kare(anahtar):
    p = os.path.join(UST_DIR, anahtar + ".png")
    if os.path.exists(p):
        return np.array(Image.open(p).convert("RGBA"))
    a, idx = atlas()
    if anahtar in idx:
        x, y, w, h, ox, oy = idx[anahtar]
        return np.array(a.crop((x, y, x + w, y + h)))
    return None


def oyun_capa(anahtar):
    a, idx = atlas()
    p = os.path.join(UST_DIR, "capalar.json")
    cj = json.load(open(p)) if os.path.exists(p) else {}
    if anahtar in cj:
        return cj[anahtar]
    return idx[anahtar][4:6]


def palet(anahtarlar, en_az=1):
    from collections import Counter
    c = Counter()
    for k in anahtarlar:
        a = oyun_kare(k)
        if a is None:
            continue
        for p in a[a[:, :, 3] > 0][:, :3]:
            c[tuple(int(v) for v in p)] += 1
    return [k for k, n in c.most_common() if n >= en_az]


def mavi(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (b > r + 40) & (b > g + 25) & (b > 100)


# ------------------------------------------------------------- maske / olcek --
def maske_gif(rgb, esik=14, min_alan=14):
    m = rgb.max(2) > esik
    m = ndimage.binary_opening(m, structure=np.ones((2, 2)))
    lab, n = ndimage.label(m, structure=np.ones((3, 3)))
    if n:
        alan = ndimage.sum(m, lab, range(1, n + 1))
        for i, a in enumerate(alan, 1):
            if a < min_alan:
                m[lab == i] = False
    return ndimage.binary_fill_holes(m)


def alev_sil(rgb, m):
    """Namlu alevi / kivilcimi: sicak parlak (sari-turuncu-beyaz) pikseller silinir; govde kirmizisi kalir."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    sicak = m & (r > 170) & (g > 105) & (b < 190) & (r > b + 50)
    beyaz = m & (rgb.min(2) > 215)
    sil = ndimage.binary_dilation(sicak | beyaz, iterations=2) & m & ((r > 150) & (g > 80))
    m = m & ~sil
    m = ndimage.binary_opening(m, structure=np.ones((2, 2)))
    lab, n = ndimage.label(m, structure=np.ones((3, 3)))
    if n > 1:
        # govdeden kopuk kucuk lekeler (kivilcim artiklari) silinir; silah / govde parcalari kalir
        alan = ndimage.sum(m, lab, range(1, n + 1))
        for i, a in enumerate(alan, 1):
            if a < 0.02 * alan.max():
                m[lab == i] = False
    return ndimage.binary_fill_holes(m)


def kan_duzelt(rgb, m):
    """Kan yok: govdedeki acik pembe / soluk kirmizi leke kivilcim turuncusu / sicak sariya."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    leke = m & (r > 200) & (g > 75) & (r > g + 40) & (b > 60) & (b < g + 45)
    if leke.sum() < 12:
        return rgb, 0
    leke = ndimage.binary_dilation(ndimage.binary_opening(leke, np.ones((3, 3))), iterations=1) & m \
        & (r > 150) & (b < 200)
    rgb = rgb.copy()
    t = np.clip((g - 60) / 140.0, 0, 1)
    rgb[leke, 0] = 255
    rgb[leke, 1] = (150 + 70 * t)[leke]
    rgb[leke, 2] = (40 + 100 * t)[leke]
    return rgb, int(leke.sum())


# --------------------------------------------------------------- kucultme -----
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


def keskinlik(a):
    op = a[:, :, 3] > 0
    g = a[:, :, :3].astype(float).sum(2)
    dx = np.abs(np.diff(g, axis=1)) * (op[:, 1:] & op[:, :-1])
    dy = np.abs(np.diff(g, axis=0)) * (op[1:] & op[:-1])
    return float((dx ** 2).sum() + (dy ** 2).sum())


def kirp(a, capa):
    op = a[:, :, 3] > 0
    if not op.any():
        return a, capa
    ys = np.where(op.any(1))[0]
    xs = np.where(op.any(0))[0]
    return a[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1].copy(), (capa[0] - xs[0], capa[1] - ys[0])


def oturt(a, pal):
    """Opak piksel renklerini paletteki en yakin renge; donus: kare, ortalama renk hatasi."""
    p = np.array(pal, np.float64)
    op = a[:, :, 3] > 0
    px = a[op][:, :3].astype(np.float64)
    wgt = np.array([2.0, 4.0, 3.0])
    d = (((px[:, None, :] - p[None, :, :]) ** 2) * wgt).sum(2)
    a[op, :3] = p[d.argmin(1)].astype(np.uint8)
    return a, float(np.sqrt(d.min(1)).mean()) if len(px) else 0.0


def cerceve_ekle(a, capa):
    """1 px siyah dis cerceve (oyundaki komando karelerindeki gibi); capa 1 kayar."""
    op = np.pad(a[:, :, 3] > 0, 1)
    gen = ndimage.binary_dilation(op, structure=np.ones((3, 3)))
    out = np.zeros(op.shape + (4,), np.uint8)
    out[gen] = (0, 0, 0, 255)
    out[1:-1, 1:-1][a[:, :, 3] > 0] = a[a[:, :, 3] > 0]
    return out, (capa[0] + 1, capa[1] + 1)


def izgara_faz(a, s=6):
    """RGBA kareden 6 px'lik buyutme izgarasinin fazi ve guveni (kenar enerjisinin ne kadari izgarada)."""
    b = a.copy()
    b[b[:, :, 3] == 0] = 0
    b = b.astype(int)
    d = np.abs(np.diff(b, axis=1)).sum((0, 2))
    e = np.abs(np.diff(b, axis=0)).sum((1, 2))
    fx = [d[[i for i in range(len(d)) if (i + 1 - p) % s == 0]].sum() for p in range(s)]
    fy = [e[[i for i in range(len(e)) if (i + 1 - p) % s == 0]].sum() for p in range(s)]
    px, py = int(np.argmax(fx)), int(np.argmax(fy))
    return px, py, min(fx[px] / (sum(fx) + 1), fy[py] / (sum(fy) + 1))


def en_keskin(rgb, m, capa, olcek, pal, faz=None):
    """Kare 6x izgarada (guven > 0.6) ise capa izgaraya oturtulup TEK kucultme (kayipsiz blok
    ortalamasi); degilse tum 6x6 alt-piksel fazlarindan en keskin olan secilir."""
    s = int(round(1.0 / olcek))
    ax, ay = capa
    if faz is not None and faz[2] > 0.6:
        ax = faz[0] + s * round((ax - faz[0]) / s)
        ay = faz[1] + s * round((ay - faz[1]) / s)
        return kucult(rgb, m, (ax, ay), olcek)
    en, skor = None, -1.0
    for dy in range(-s // 2, s - s // 2):
        for dx in range(-s // 2, s - s // 2):
            k, cp = kucult(rgb, m, (ax + dx, ay + dy), olcek)
            sc = keskinlik(k)
            if sc > skor:
                en, skor = (k, cp), sc
    return en


# =============================================================== KOMANDO ======
REF = "pg_08_0"


def komando_palet():
    a, idx = atlas()
    return palet([k for k in idx if k.startswith("pg_") and k.endswith("_0")], 30)


def ref_olcu():
    """pg_08_0: mavi piksel sayisi, bacak merkezi x (sprite px, capa 16'ya gore) ofseti."""
    a = oyun_kare(REF)
    capa = oyun_capa(REF)
    op = a[:, :, 3] > 0
    n_mavi = int(mavi(a[:, :, :3].astype(int)).sum())
    ys, xs = np.nonzero(op)
    yb = ys.max() + 1
    alt = op.copy()
    alt[: int(yb - 0.4 * (yb - ys.min()))] = False
    yy, xx = np.nonzero(alt)
    return n_mavi, float(xx.mean() + 0.5) - capa[0]


def bacak_merkez(m):
    ys, xs = np.nonzero(m)
    yb = ys.max() + 1
    alt = m.copy()
    alt[: int(yb - 0.4 * (yb - ys.min()))] = False
    yy, xx = np.nonzero(alt)
    return xx.mean() + 0.5


class KomandoKaynak:
    """kaynak/komando/<klasor>/*.png (320x320 RGBA, 6x buyutulmus; siyah cerceve dahil)."""

    def __init__(self, klasor, alev=False):
        self.ad = klasor
        self.png = []
        for f in sorted(os.listdir(os.path.join(KAY, "komando", klasor))):
            if f.endswith(".png"):
                self.png.append(np.array(Image.open(os.path.join(KAY, "komando", klasor, f)).convert("RGBA")))
        self.kare = [p[:, :, :3].astype(np.float64) for p in self.png]
        self.olcek = 1.0 / 6.0
        self.faz = [izgara_faz(p) for p in self.png]
        self.mask = []
        for p, rgb in zip(self.png, self.kare):
            m = p[:, :, 3] > 128
            m = ndimage.binary_opening(m, structure=np.ones((2, 2)))
            if alev:
                m = alev_sil(rgb, m)
            self.mask.append(m)
        n_ref, self.ofs = ref_olcu()
        n0 = int((mavi(self.kare[0]) & self.mask[0]).sum())
        print("%s: olcek=6 (mavi alan kontrolu: %.2f)  izgara guveni %s" % (
            klasor, 1.0 / np.sqrt(n0 / n_ref), [round(f[2], 2) for f in self.faz]))

    def capa_ayak(self, i):
        m = self.mask[i]
        ys, xs = np.nonzero(m)
        return (bacak_merkez(m) - self.ofs / self.olcek, float(ys.max() + 1))

    def capa_govde(self, i, d):
        m = self.mask[i]
        ys, xs = np.nonzero(m)
        return (xs.mean() + 0.5 - d, float(ys.max() + 1))

    def d_ofset(self, i):
        m = self.mask[i]
        ys, xs = np.nonzero(m)
        return xs.mean() + 0.5 - self.capa_ayak(i)[0]

    def isle(self, i, capa, pal, kan=False):
        rgb = self.kare[i]
        m = self.mask[i]
        if kan:
            rgb, n = kan_duzelt(rgb, m)
            if n:
                print("  %s kare %d: %d kan/leke pikseli kivilcima cevrildi" % (self.ad, i, n))
        k, cp = en_keskin(rgb, m, capa, self.olcek, pal, self.faz[i])
        k, hata = oturt(k, pal)
        k, cp = kirp(k, cp)
        cp = (cp[0], k.shape[0] - AYAK)       # capa y: kare dibi (ayak cizgisi) + AYAK
        return k, cp, hata


class KomandoGif(KomandoKaynak):
    """Siyah zeminli GIF (439x439, ~7.4x buyutulmus, bulanik kenarli): olcek mavi alandan,
    maske esikle, siyah cerceve yeniden cizilir."""

    def __init__(self, ad, alev=False, olcek=None):
        self.ad = ad
        im = Image.open(os.path.join(KAY, ad))
        self.kare = []
        for i in range(im.n_frames):
            im.seek(i)
            self.kare.append(np.array(im.convert("RGB")).astype(np.float64))
        n_ref, self.ofs = ref_olcu()
        self.mask = []
        for rgb in self.kare:
            m = maske_gif(rgb)
            if alev:
                m = alev_sil(rgb, m)
            self.mask.append(m)
        # olcek: ilk karenin (alev silinmemis) mavi alanindan
        if alev:
            # namlu alevi: bekleme karelerindeki (0, 1, 7: alevsiz) namlu ucunun otesindeki her sey silinir
            uc = min(np.nonzero(self.mask[j].any(0))[0].max() for j in (0, 1, 7))
            for i, m in enumerate(self.mask):
                m[:, uc + 1:] = False
                lab, n = ndimage.label(m, structure=np.ones((3, 3)))
                if n > 1:
                    alan = ndimage.sum(m, lab, range(1, n + 1))
                    for j, a in enumerate(alan, 1):
                        if a < 0.02 * alan.max():
                            m[lab == j] = False
        n0 = int((mavi(self.kare[0]) & maske_gif(self.kare[0])).sum())
        olcek_mavi = 1.0 / np.sqrt(n0 / n_ref)
        self.olcek_mavi = 1.0 / olcek_mavi
        # mavi alan olcegi kareden kareye +-5% oynadigi (7.46 / 7.11 / 6.82) icin ayni uretimden
        # gelen uc GIF'te sabit 7.43 (kaynak boyu 343 px = oyunda 46 px) kullanilir
        self.olcek = olcek if olcek else 1.0 / 7.43
        self.faz = [None] * len(self.kare)
        print("%s: olcek 1/%.2f (mavi alan kontrolu 1/%.2f)" % (ad, 1.0 / self.olcek, 1.0 / olcek_mavi))

    def kan_kutu(self, i):
        """C 7. karede (idx 6) govdede soluk pembe/kirmizi kan lekesi: kivilcim turuncusuna."""
        if i != 6:
            return
        rgb = self.kare[i]
        y0, y1, x0, x1 = 195, 235, 85, 120
        sub = rgb[y0:y1, x0:x1]
        r, g, b = sub[..., 0], sub[..., 1], sub[..., 2]
        leke = (r > 170) & (g > 60) & (b < 210) & (r > b + 30) & self.mask[i][y0:y1, x0:x1]
        n = int(leke.sum())
        if n:
            sub = sub.copy()
            t = np.clip((g - 60) / 140.0, 0, 1)
            sub[leke, 0] = 255
            sub[leke, 1] = (150 + 70 * t)[leke]
            sub[leke, 2] = (40 + 100 * t)[leke]
            self.kare[i] = rgb.copy()
            self.kare[i][y0:y1, x0:x1] = sub
        print("  komando_olum_c kare %d: %d kan/leke pikseli kivilcim turuncusuna cevrildi" % (i, n))

    def isle(self, i, capa, pal, kan=False):
        k, cp = en_keskin(self.kare[i], self.mask[i], capa, self.olcek, pal, None)
        k, hata = oturt(k, pal)
        k, cp = cerceve_ekle(k, cp)
        k, cp = kirp(k, cp)
        cp = (cp[0], k.shape[0] - AYAK)
        return k, cp, hata


def komando_kareleri():
    pal = komando_palet()
    print("komando paleti:", len(pal), "renk")
    cikti = {}
    # bekleme: kullanicinin RGBA bekleme kareleri sert bir 6x izgarada AYNI kareyi 1-3 kaynak px
    # oynatiyor (oyun boyunda 8 kare birebir ayni) -> gercek govde hareketi olan ilk GIF kullanilir.
    B = KomandoGif("komando_bekle.gif")
    cikti["bekle"] = [B.isle(i, B.capa_ayak(i), pal) for i in range(len(B.kare))]
    # olum: el cizimi GIF'ler (RGBA olum kareleri programatik dondurulmus, yatis dikey cikiyordu):
    # savrulma D 1-7 (439 px, 1/7.43), yere carpma + sirtustu yatis + duman C 8-12 (358 px)
    D = KomandoGif("komando_tepme_d.gif")
    C = KomandoGif("komando_olum_c.gif")
    C.olcek = 1.0 / C.olcek_mavi       # 358 px tuval: olcek kendi mavi alanindan
    cikti["olum"] = []
    for kaynak, aralik in ((D, range(0, 7)), (C, range(7, 12))):
        d = kaynak.d_ofset(2)
        for i in aralik:
            capa = kaynak.capa_ayak(i) if (i <= 2 and kaynak is D) else kaynak.capa_govde(i, d)
            if kaynak is C:
                kaynak.kan_kutu(i)
            cikti["olum"].append(kaynak.isle(i, capa, pal))
    cikti["sendele"] = cikti["olum"][:3]
    # ates: RGBA kareler de oyun boyunda birebir ayni (alev silinince) -> E / F GIF'lerinden
    # kare kare daha temiz olan (palet hatasi + kenar puruzu)
    E = KomandoGif("komando_ates_e.gif", alev=True)
    F = KomandoGif("komando_ates_f.gif", alev=True)
    cikti["ates"] = []
    cikti["ates_kaynak"] = []
    for i in range(8):
        e = E.isle(i, E.capa_ayak(i), pal)
        f = F.isle(i, F.capa_ayak(i), pal)
        se = e[2] + 0.002 * perimetre(e[0]) + 3.0 * mavi_namlu(*e[:2])
        sf = f[2] + 0.002 * perimetre(f[0]) + 3.0 * mavi_namlu(*f[:2])
        sec = ("E", e) if se <= sf else ("F", f)
        cikti["ates"].append(sec[1])
        cikti["ates_kaynak"].append("%s(%.1f/%.1f)" % (sec[0], se, sf))
    # 4. kare (idx 3): namlu alevinin kirmizi kenar artiklari govdede kaliyor; govde 3. kareyle ayni
    # poz oldugundan 3. kare kullanilir (alev kodla cizilir)
    cikti["ates"][3] = cikti["ates"][2]
    cikti["ates_kaynak"][3] = "=idx2"
    print("ates kare kaynaklari:", cikti["ates_kaynak"])
    return cikti


def mavi_namlu(k, cp):
    """Govdenin sagindaki (silah bolgesi) mavi piksel sayisi: yapay zeka silaha mavi serit cizebiliyor."""
    x0 = int(cp[0]) + 13
    sag = k[:, x0:, :3].astype(int)
    return int((mavi(sag) & (k[:, x0:, 3] > 0)).sum())


def perimetre(k):
    op = k[:, :, 3] > 0
    return float((op[1:] != op[:-1]).sum() + (op[:, 1:] != op[:, :-1]).sum())


def namlu_ucu(k, cp):
    """Silahin en sag gri piksel x'i (capaya gore) ve satiri (ayak = cp y + 18)."""
    gri = (np.abs(k[:, :, 0].astype(int) - k[:, :, 1]) < 6) & (np.abs(k[:, :, 1].astype(int) - k[:, :, 2]) < 6) \
        & (k[:, :, 3] > 0) & (k[:, :, 0] > 80)
    ys, xs = np.nonzero(gri)
    if not len(xs):
        return None
    x = xs.max()
    y = ys[xs == x].mean()
    return (int(x - cp[0]), round(float(y - cp[1]), 1))


# ================================================================== YENGEC =====
def yengec_olcu():
    """Oyundaki yengec_0..3: mavi (kabuk) piksel sayisi ve kabuk merkezinin capaya gore ofseti."""
    ns, ofs = [], []
    for i in range(4):
        k = "yengec_%d" % i
        a = oyun_kare(k)
        cp = oyun_capa(k)
        mv = mavi(a[:, :, :3].astype(int)) & (a[:, :, 3] > 0)
        ys, xs = np.nonzero(mv)
        ns.append(mv.sum())
        ofs.append((xs.mean() + 0.5 - cp[0], ys.mean() + 0.5 - cp[1]))
    return float(np.mean(ns)), np.mean(ofs, axis=0)


def yengec_isle(klasor, pal, sabit_i=0):
    kare = png_kareleri(klasor)
    n_ref, ofs = yengec_olcu()
    rgb0 = kare[sabit_i][:, :, :3].astype(int)
    mv0 = mavi(rgb0) & (kare[sabit_i][:, :, 3] > 128)
    olcek = 1.0 / 6.0
    print("  yengec %s mavi alan olcek kontrolu: %.2f" % (klasor, 1.0 / np.sqrt(mv0.sum() / n_ref)))
    ys, xs = np.nonzero(mv0)
    ax = xs.mean() + 0.5 - ofs[0] / olcek
    ay = ys.mean() + 0.5 - ofs[1] / olcek
    out = []
    for a in kare:
        rgb = a[:, :, :3].astype(np.float64)
        m = a[:, :, 3] > 128
        yari = (a[:, :, 3] > 0) & (a[:, :, 3] < 255)
        if yari.any():
            # yari saydam mor balon: alttaki (ilk kare) govdenin ustune oturtup opak yap
            al = (a[:, :, 3:4].astype(np.float64) / 255.0)
            alt = kare[0][:, :, :3].astype(np.float64)
            var = (kare[0][:, :, 3] > 0)[:, :, None]
            zemin = np.where(var, alt, rgb)
            rgb = rgb * al + zemin * (1.0 - al)
            m = a[:, :, 3] > 0
        if klasor == "saldiri":
            m = hiz_cizgisi_sil(m)
        k, cp = en_keskin(rgb, m, (ax, ay), olcek, pal, izgara_faz(a))
        k, hata = oturt(k, pal)
        k, cp = kirp(k, cp)
        out.append((k, cp, hata))
    return out, olcek


def yengec_gif(ad, pal, speed_sil=False):
    """Siyah zeminli yengec GIF'i: olcek ilk karenin mavi (kabuk) alanindan, capa ilk karenin kabuk
    merkezi (sabit tuval; oyundaki yengec_0..3 ile ayni capa ofseti)."""
    im = Image.open(os.path.join(KAY, ad))
    kare = []
    for i in range(im.n_frames):
        im.seek(i)
        kare.append(np.array(im.convert("RGB")).astype(np.float64))
    n_ref, ofs = yengec_olcu()
    m0 = maske_gif(kare[0])
    mv0 = mavi(kare[0]) & m0
    olcek = 1.0 / np.sqrt(mv0.sum() / n_ref)
    ys, xs = np.nonzero(mv0)
    ax = xs.mean() + 0.5 - ofs[0] / olcek
    ay = ys.mean() + 0.5 - ofs[1] / olcek
    print("  yengec %s: olcek 1/%.2f" % (ad, 1.0 / olcek))
    out = []
    for rgb in kare:
        m = maske_gif(rgb)
        if speed_sil:
            m = hiz_cizgisi_sil(m)
        k, cp = en_keskin(rgb, m, (ax, ay), olcek, pal, None)
        k, hata = oturt(k, pal)
        k, cp = kirp(k, cp)
        out.append((k, cp, hata))
    return out


def hiz_cizgisi_sil(m):
    """Saldiri karelerindeki ince, govdeden kopuk hiz cizgileri (ayri cizilecek) silinir."""
    lab, n = ndimage.label(m, structure=np.ones((3, 3)))
    if n < 2:
        return m
    alan = ndimage.sum(m, lab, range(1, n + 1))
    buyuk = 1 + int(np.argmax(alan))
    out = m.copy()
    for i in range(1, n + 1):
        if i == buyuk:
            continue
        ys, xs = np.nonzero(lab == i)
        if ys.max() - ys.min() < 14 and xs.max() - xs.min() > 2 * (ys.max() - ys.min() + 1):
            out[lab == i] = False
    return out


def yengec_kareleri():
    pal = palet(["yengec_%d" % i for i in range(4)])
    print("yengec paleti:", len(pal))
    cikti = {}
    cikti["yuru"], ol = yengec_isle("yurume", pal)
    print("yengec yuru olcek %.3f, %d kare" % (ol, len(cikti["yuru"])))
    # saldiri ve olum: el cizimi GIF'ler (RGBA kareler programatik kaydirma / yari saydam halka idi)
    cikti["saldiri"] = yengec_gif("yengec_saldiri.gif", pal, speed_sil=True)
    cikti["olum"] = yengec_gif("yengec_olum.gif", pal)
    return cikti, pal


def yumusat_yengec(k, pal):
    """Parlak mor/beyaz yildiz renklerini bir kademe koyuya cek (isik hassasiyeti)."""
    a = k.copy()
    p = np.array(pal, np.int32)
    luma = p.sum(1)
    sirali = np.argsort(luma)
    op = a[:, :, 3] > 0
    px = a[op][:, :3].astype(np.int32)
    yeni = px.copy()
    for i, c in enumerate(p):
        if c.sum() > 560 or (c[0] > 200 and c[2] > 200):      # cok parlak: beyaz / pembe-mor
            # en yakin orta ton: ayni tonda ama ~%55 parlak
            hedef = (c * 0.55).astype(np.int32)
            j = int(np.argmin((((p - hedef) ** 2) * np.array([2, 4, 3])).sum(1)))
            yeni[(px == c).all(1)] = p[j]
    a[op, :3] = yeni.astype(np.uint8)
    return a


# ================================================================ yazma ========
def yaz_png(anahtar, a, capa, capalar):
    Image.fromarray(a).save(os.path.join(UST_DIR, anahtar + ".png"))
    capalar[anahtar] = [int(capa[0]), int(capa[1])]


def yaz():
    capalar = json.load(open(os.path.join(UST_DIR, "capalar.json")))
    yc, ypal = yengec_kareleri()
    for ad, anah in (("yuru", "yengec_yuru_%d"), ("saldiri", "yengec_saldiri_%d"), ("olum", "yengec_olum_%d")):
        for i, (k, cp, h) in enumerate(yc[ad]):
            yaz_png(anah % i, k, cp, capalar)
            if ad == "olum":
                yaz_png("yengec_olum_%d_s" % i, yumusat_yengec(k, ypal), cp, capalar)
    kc = komando_kareleri()
    for ad, anah in (("bekle", "pg_bekle_%d"), ("sendele", "pg_sendele_%d"), ("olum", "pg_olum_%d"),
                     ("ates", "pg_ates_%d")):
        for i, (k, cp, h) in enumerate(kc[ad]):
            yaz_png(anah % i, k, cp, capalar)
    json.dump(capalar, open(os.path.join(UST_DIR, "capalar.json"), "w"), indent=1, sort_keys=True)
    # namlu ucu raporu
    ref = oyun_kare(REF)
    print("namlu ucu pg_08_0:", namlu_ucu(ref, oyun_capa(REF)))
    for ad in ("bekle", "sendele", "ates", "olum"):
        print(ad, [namlu_ucu(k, cp) for k, cp, h in kc[ad]][:8])
    print("yazildi")
    return yc, kc


# ================================================================ kontak =======
def kontak(dizin):
    """Her grup icin: ust satir kaynak kare (6x buyuk kaynak, 8/6 oraninda), alt satir oyun karesi 8x."""
    os.makedirs(dizin, exist_ok=True)
    Z = 8
    bg = (58, 58, 64, 255)
    yc, ypal = yengec_kareleri()
    kc = komando_kareleri()
    gruplar = []
    def gif_pil0(ad):
        im = Image.open(os.path.join(KAY, ad))
        out = []
        for i in range(im.n_frames):
            im.seek(i)
            out.append(im.convert("RGBA").copy())
        return out
    gruplar.append(("yengec_yuru", yc["yuru"], [Image.fromarray(a) for a in png_kareleri("yurume")]))
    gruplar.append(("yengec_saldiri", yc["saldiri"], gif_pil0("yengec_saldiri.gif")))
    gruplar.append(("yengec_olum", yc["olum"], gif_pil0("yengec_olum.gif")))
    def gif_pil(ad):
        im = Image.open(os.path.join(KAY, ad))
        out = []
        for i in range(im.n_frames):
            im.seek(i)
            out.append(im.convert("RGBA").copy())
        return out
    olum_src = gif_pil("komando_tepme_d.gif")[:7] + gif_pil("komando_olum_c.gif")[7:12]
    gruplar.append(("komando_bekle", kc["bekle"], gif_pil("komando_bekle.gif")))
    gruplar.append(("komando_olum", kc["olum"], olum_src))
    gruplar.append(("komando_sendele", kc["sendele"], olum_src[:3]))
    gruplar.append(("komando_ates", kc["ates"], gif_pil("komando_ates_e.gif")))
    for ad, kareler, kay in gruplar:
        n = len(kareler)
        hw = max(max(k.shape[1] for k, _, _ in kareler), 30)
        hh = max(max(k.shape[0] for k, _, _ in kareler), 30)
        cw, ch = (hw + 4) * Z, (hh + 4) * Z
        sut = 4 if n <= 8 else 6
        sat = (n + sut - 1) // sut
        sh = Image.new("RGBA", (cw * sut, ch * sat * 2), bg)
        for i, ((k, cp, h), src) in enumerate(zip(kareler, kay)):
            r, c = divmod(i, sut)
            if src.size[0] in (439, 392, 358):
                bgm = np.array(src.convert("RGB")).max(2) > 14
                ys_, xs_ = np.nonzero(bgm)
                sc = src.crop((xs_.min(), ys_.min(), xs_.max() + 1, ys_.max() + 1))
                f_ = {439: 7.4, 358: 5.7, 392: 6.5}[src.size[0]]
            else:
                sc = src.crop(src.getbbox())
                f_ = 6.0
            sres = sc.resize((int(sc.width * Z / f_), int(sc.height * Z / f_)), Image.NEAREST)
            sh.alpha_composite(sres, (c * cw + 2 * Z, r * ch * 2 + 2 * Z))
            g = Image.fromarray(k).resize((k.shape[1] * Z, k.shape[0] * Z), Image.NEAREST)
            sh.alpha_composite(g, (c * cw + 2 * Z, r * ch * 2 + ch + 2 * Z))
        sh.save(os.path.join(dizin, "kontak_%s.png" % ad))
    print("kontak yazildi:", dizin)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        kontak(sys.argv[2])
    else:
        yaz()
