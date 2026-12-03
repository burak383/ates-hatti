"""v5.54: kullanicinin uc patron sayfasi (kaynak/patron_zehir_tanki.png, patron_kaya.png, patron_tirpan.png, siyah zemin,
yazisiz) -> assets/v554/patron/<ad>/ Serit seritleri (esit KARE x KARE, sagda bakar, oyunda sola bakinca ayna) + kutular.json.

  zehir_tanki  satirlar: bekle 5, yuru 8, ates 8, fuze 8, hasar 4, olum 10
  kaya         satirlar: bekle 6, yuru 8, yumruk 8, carp 8, ofke 4, olum 10
  tirpan       satirlar: bekle 6, yuru 8, tirpan(tirpan savurma) 8, kanca(uc disli kanca) 8, hasar 4, olum 10

Yontem v5.42 ortak.py / v5.43 kale.py ile ayni: siyah kapi, alan ortalamasi ile kucultme, ortak palet, zemin capasi.
Kareye BOYANMIS EFEKTLER silinir (oyun kendi cizer): tank namlu alevi + yan kivilcimlar (ates satiri), tank fuzeleri ve
izleri (fuze satiri), Tirpan'in kirmizi savurma izi ve kanca turuncu cizgileri. Olum karelerinin duman / parcalari kalir.

    python3 patron.py                  # PNG + kutular.json yazar
    python3 patron.py --kontak DIZIN   # kaynak <-> oyun karesi kontak sayfalari
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

AD = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AD, "..", "v542"))
import ortak  # noqa: E402

KOK = os.path.abspath(os.path.join(AD, "..", "..", ".."))
KAY = os.path.join(AD, "kaynak")
CIKTI = os.path.join(KOK, "assets/v554/patron")

ON_ESIK = 14    # on plan esigi: koyu kontur (tank palet, golem) korunur; kaynak zemini 0-1
KENAR_R = 150   # bicak kenari: bu parlakligin altindaki kirmizi koruma altinda
KENAR_YAKIN = 6    # ... ve metale bu kadar px yakin
BOLGE = 16    # savurma izinin ince uclarini kovalama yaricapi (px)

BOSS = {
    "zehir_tanki": dict(
        dosya="patron_zehir_tanki.png", palet=64,
        gruplar=[[1] * 5, [1] * 8, [1, 1, 4, 1, 1], [1, 1, 3, 1, 1, 1], [1] * 4, [1] * 10],
        satirlar=["bekle", "yuru", "ates", "fuze", "hasar", "olum"],
        olcek=("genislik", 182.0)),
    "kaya": dict(
        dosya="patron_kaya.png", palet=48,
        gruplar=[[1] * 6, [1] * 8, [1, 1, 1, (3, [725, 896]), 1, 1], [1] * 8, [1] * 4, [1] * 10],
        satirlar=["bekle", "yuru", "yumruk", "carp", "ofke", "olum"],
        olcek=("yukseklik", 80.0)),
    "tirpan": dict(
        dosya="patron_tirpan.png", palet=56,
        gruplar=[[1] * 6, [1] * 8, [1] * 8, [1] * 8, [1] * 4, [1] * 10],
        satirlar=["bekle", "yuru", "tirpan", "kanca", "hasar", "olum"],
        olcek=("yukseklik", 100.0)),
}

# serit adi -> [(satir, kare), ...]   (oyun kodunun bekledigi adlar)
SERITLER = {
    "zehir_tanki": {
        "Idle": [("bekle", i) for i in range(5)],
        "Drive": [("yuru", i) for i in range(8)],
        "Atis": [("ates", i) for i in range(8)],
        "Fuze": [("fuze", i) for i in range(8)],
        "FuzeKapa": [("fuze", 1), ("fuze", 0)],
        "Hasar": [("hasar", i) for i in range(4)],
        "Death": [("olum", i) for i in range(10)],
    },
    "kaya": {
        "Idle": [("bekle", i) for i in range(6)],
        "Walk": [("yuru", i) for i in range(8)],
        "Run": [("yuru", i) for i in range(8)],
        "Prepare": [("carp", i) for i in (0, 1, 2, 3, 3)],          # eller kalkar (firlatma / sicrama hazirligi)
        "Prepare2": [("yumruk", i) for i in (0, 1, 2, 2, 2)],        # yumruk geride (kosu oncesi)
        "Attack": [("carp", i) for i in (4, 5, 6, 7, 7, 7)],         # iki el yere: carpma
        "Attack2": [("yumruk", i) for i in (1, 2, 3, 4, 5, 6)],      # yumruk: uzanma kare 3-4
        "Attack3": [("carp", i) for i in (1, 2, 3, 3, 2, 1)],        # firlatma: eller tepede kare 2
        "Jump": [("carp", 3), ("carp", 3)],
        "Fall": [("carp", 3), ("carp", 3)],
        "Hasar": [("ofke", i) for i in range(4)],
        "Death": [("olum", i) for i in range(10)],
    },
    "tirpan": {
        "Idle": [("bekle", i) for i in range(6)],
        "Walk": [("yuru", i) for i in range(8)],
        "Prepare": [("tirpan", i) for i in (1, 2, 2)],
        "Prepare2": [("yuru", 6), ("yuru", 6)],
        "Prepare3": [("kanca", i) for i in (0, 1, 1)],
        "Attack": [("tirpan", i) for i in (2, 3, 4, 5, 6, 7)],
        "Attack3": [("kanca", i) for i in (1, 2, 3, 4, 5, 6)],
        "WalkAttack": [("tirpan", i) for i in (2, 3, 4, 5, 6, 7)],
        "Jump": [("yuru", 5), ("yuru", 6), ("yuru", 1)],
        "Fall": [("yuru", 2), ("yuru", 3)],
        "Hasar": [("hasar", i) for i in range(4)],
        "Death": [("olum", i) for i in range(10)],
    },
}


def yukle(ad):
    c = BOSS[ad]
    B = np.array(Image.open(os.path.join(KAY, c["dosya"])).convert("RGB")).astype(np.float64)
    m40 = ortak.maske_yap(B, esik=40, min_alan=30)
    m24 = ortak.maske_yap(B, esik=ON_ESIK, min_alan=30)
    # koyu kontur pikselleri (esik alti) delik birakmasin: yalniz KUCUK delikler dolar (kol ile govde arasi bos kalir)
    delik = ndi.binary_fill_holes(m24) & ~m24
    lab, n = ndi.label(delik)
    for i in range(1, n + 1):
        if (lab == i).sum() <= 150:
            m24 |= lab == i
    sat = ortak.dilimle(m40, c["gruplar"], bosluk_s=6, bosluk_c=12)
    hucre = {}
    for si, (a, b, h) in enumerate(sat):
        for ki, (c0, c1) in enumerate(h):
            hucre[(c["satirlar"][si], ki)] = (a, b, c0, c1)
    return B, m24, hucre


def ham_kare(B, m, h, pad=6):
    """Hucreyi (satir araligi, sutun araligi) kes; yan hucrelerin pikselleri maskeden cikar; sagda bakar (ayna)."""
    a, b, c0, c1 = h
    y0, y1 = max(0, a - pad), min(B.shape[0], b + pad + 1)
    x0, x1 = max(0, c0 - pad), min(B.shape[1], c1 + pad + 1)
    rgb = B[y0:y1, x0:x1].copy()
    mm = m[y0:y1, x0:x1].copy()
    mm[:, :c0 - x0] = False
    mm[:, c1 - x0 + 1:] = False
    return rgb[:, ::-1].copy(), mm[:, ::-1].copy(), (y0, x0)


# ---------------------------------------------------------------- efekt silme --

def sil_kirmizi_iz(rgb, mm):
    """Tirpan savurma izi: kalin (5x5 acilmis) parlak kirmizi bilesenler; halesiyle birlikte silinir."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    kirmizi = (r > 90) & (g < 0.45 * r) & (b < 0.45 * r) & mm
    kalin = ndi.binary_opening(kirmizi, np.ones((5, 5)))
    lab, n = ndi.label(kalin)
    sil = np.zeros_like(mm)
    for i in range(1, n + 1):
        k = lab == i
        if k.sum() > 300 and rgb[k, 0].mean() > 165:
            sil |= k
    if not sil.any():
        return mm
    parlak = np.minimum(np.minimum(r, g), b) > 160
    izli = mm & ((r > 1.25 * g) | parlak)
    kalin_kal = kalin & ~ndi.binary_dilation(sil, iterations=2)    # silinmeyen kalin kirmizilar (bacak plakalari) korunur
    ucu = ndi.binary_dilation(sil, iterations=2) & izli & ~kalin_kal
    # izin ince uclari: silinen govdeden izli piksellerle (kalin kirmizilar haric) en cok 16 px yayilir
    bolge = ndi.binary_dilation(sil, iterations=BOLGE)
    aday = izli & bolge & ~kalin_kal
    lab2, n2 = ndi.label(aday | sil, structure=np.ones((3, 3)))
    sil = np.zeros_like(mm)
    for i in set(np.unique(lab2[ndi.binary_dilation(ucu | sil, iterations=1) | (kalin & ~kalin_kal)])) - {0}:
        sil |= lab2 == i
    # bicagin kendisi (gri metal + yanindaki kirmizi ic bant) korunur: metale 4 px'ten yakin pikseller silinmez
    metal = mm & ~izli & (rgb.max(-1) > 55)
    sil &= ~ndi.binary_dilation(metal, iterations=4)
    # bicagin koyu kirmizi dis kenari (tip kancasi) da korunur: metale 10 px'ten yakin, parlak olmayan kirmizi pikseller
    # (izin parlak cekirdegi r>150 silinmeye devam eder; yalniz koyu halka kalir)
    koyu_kenar = mm & (r > 1.3 * g) & (r <= KENAR_R) & ndi.binary_dilation(metal, iterations=KENAR_YAKIN)
    koyu_kenar = ndi.binary_opening(koyu_kenar, np.ones((3, 3))) | (koyu_kenar & ndi.binary_dilation(metal, iterations=4))
    sil &= ~koyu_kenar
    out = mm & ~sil
    # izin birakti ince kil / sarmasik kuyruklar (3x3 acilmayla tutunamayanlar): yalniz iz bolgesinde, metalden >=3 px uzakta
    ince = out & ~ndi.binary_opening(out, np.ones((3, 3))) & bolge & ~ndi.binary_dilation(metal, iterations=3)
    out &= ~ince
    # sil sonrasi kalan kucuk lekeler (izin kenari): govdeye bagli degilse at
    lab, n = ndi.label(out, structure=np.ones((3, 3)))
    if n > 1:
        alan = ndi.sum(out, lab, range(1, n + 1))
        buyuk = int(np.argmax(alan)) + 1
        for i in range(1, n + 1):
            if i != buyuk and alan[i - 1] < 120:
                out[lab == i] = False
    return out


def sil_kanca_cizgi(rgb, mm):
    """Tirpan kanca: dis uclarindaki turuncu hiz cizgileri. Parlak turuncu / sari ince cizgiler: 3 px'ten ince yatay
    sarili bilesenler (govdeye degmeyenler) silinir."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    sicak = mm & (r > 200) & (g > 90) & (b < 140) & (r > g * 1.1)
    ince = sicak & ~ndi.binary_opening(sicak, np.ones((4, 4)))
    # ince cizgiyi yatay komsulariyla genislet
    iz = ndi.binary_dilation(ince, structure=np.ones((1, 7))) & sicak
    return mm & ~iz


def tank_siluet(ref_rgb, ref_mm):
    ys, xs = np.nonzero(ref_mm)
    return ref_mm, xs.max(), ys.max()


def tank_efekt_sil(rgb, mm, ref, satir):
    """Tank (sola bakan KAYNAK degil, sagda bakan aynali kare): ates / fuze satirlarindaki boyanmis efekti sil.
    Izin verilen bolge = bekleme karesinin (arka-alt hizali) siluetinin genisletilmisi (+ fuze satirinda firlatma
    kutusu: kaldirilan firlatici). Namlu agzinin alev halesi bekleme karesindeki agizla degistirilir."""
    ref_rgb, ref_mm = ref
    ys, xs = np.nonzero(mm)
    # aynali kare: on (namlu) SAGDA, arka SOLDA; hizalama: arka (min x) ve alt (max y)
    arka, alt = xs.min(), ys.max()
    rys, rxs = np.nonzero(ref_mm)
    rarka, ralt = rxs.min(), rys.max()
    dx, dy = arka - rarka, alt - ralt
    H, W = mm.shape
    kay = np.zeros_like(mm)
    sy0, sy1 = max(0, -dy), min(H, ref_mm.shape[0] - dy)
    sx0, sx1 = max(0, -dx), min(W, ref_mm.shape[1] - dx)
    kay_rgb = np.zeros_like(rgb)
    kay[sy0:sy1, sx0:sx1] = ref_mm[sy0 + dy:sy1 + dy, sx0 + dx:sx1 + dx]
    kay_rgb[sy0:sy1, sx0:sx1] = ref_rgb[sy0 + dy:sy1 + dy, sx0 + dx:sx1 + dx]
    izin = ndi.binary_dilation(kay, iterations=4)
    if satir == "fuze":
        # kaldirilan firlatici: arkadan ~110 px (kaynak) ve ustu serbest
        izin[:, arka + 0:arka + 118] = True
        # bekleme siluetinin ust satirlarinin ustu da firlatici icin serbest (x < 118 yukarida)
    out = mm & izin
    if satir == "ates":
        on = rxs.max() + dx
        z0 = on - 26
        out[:, z0:] = kay[:, z0:]
        rgb = rgb.copy()
        rgb[:, z0:] = np.where(kay[:, z0:, None], kay_rgb[:, z0:], rgb[:, z0:])
    # artakalan kucuk lekeleri at
    lab, n = ndi.label(out, structure=np.ones((3, 3)))
    if n > 1:
        alan = ndi.sum(out, lab, range(1, n + 1))
        buyuk = int(np.argmax(alan)) + 1
        for i in range(1, n + 1):
            if i != buyuk and alan[i - 1] < 80:
                out[lab == i] = False
    return rgb, out


def temizle(ad, kar):
    """kar: {(satir, i): (rgb, mm, (y0, x0))} (sagda bakan). Efektleri sil."""
    if ad == "zehir_tanki":
        ref = (kar[("bekle", 0)][0], kar[("bekle", 0)][1])
        for (s, i), (rgb, mm, o) in list(kar.items()):
            if s in ("ates", "fuze"):
                rgb2, mm2 = tank_efekt_sil(rgb, mm, ref, s)
                kar[(s, i)] = (rgb2, mm2, o)
    elif ad == "tirpan":
        for (s, i), (rgb, mm, o) in list(kar.items()):
            if s == "tirpan":
                kar[(s, i)] = (rgb, sil_kirmizi_iz(rgb, mm), o)
            elif s == "kanca":
                kar[(s, i)] = (rgb, sil_kanca_cizgi(rgb, mm), o)
    return kar


# ------------------------------------------------------------------ capa --

def alt_bant(mm, oran=0.10, en_az=6):
    ys, xs = np.nonzero(mm)
    h = ys.max() - ys.min()
    alt = ys >= ys.max() - max(en_az, int(h * oran))
    return xs[alt].min(), xs[alt].max()


def capa_x(ad, satir, mm):
    ys, xs = np.nonzero(mm)
    if satir == "olum":
        return (xs.min() + xs.max() + 1) / 2.0
    if ad == "zehir_tanki":
        a, b = alt_bant(mm, 0.0, 22)
    else:
        a, b = alt_bant(mm)
    return (a + b + 1) / 2.0


def uret(ad):
    c = BOSS[ad]
    B, m24, hucre = yukle(ad)
    kar = {}
    for k, h in hucre.items():
        kar[k] = ham_kare(B, m24, h)
    kar = temizle(ad, kar)
    # zemin: satir basina karelerin alt kenari medyani (temizlenmis maskeden)
    zemin = {}
    for s in c["satirlar"]:
        zemin[s] = float(np.median([np.nonzero(kar[k][1])[0].max() + 1 for k in kar if k[0] == s]))
    # olcek
    tur, hedef = c["olcek"]
    if tur == "genislik":
        v = [np.ptp(np.nonzero(kar[("bekle", i)][1])[1]) + 1 for i in range(len(c["gruplar"][0]))]
    else:
        v = [np.ptp(np.nonzero(kar[("bekle", i)][1])[0]) + 1 for i in range(len(c["gruplar"][0]))]
    olcek = hedef / float(np.median(v))
    print(ad, "olcek %.4f (bekleme %s %.0f)" % (olcek, tur, np.median(v)))
    out = {}
    adim = 1.0 / olcek
    for k, (rgb, mm, o) in kar.items():
        cx = capa_x(ad, k[0], mm)
        cy = zemin[k[0]]
        en, es = None, -1
        for dx in np.linspace(-0.5 * adim, 0.5 * adim, 3):
            for dy in np.linspace(-0.5 * adim, 0.5 * adim, 3):
                kk, cp = ortak.kucult(rgb, mm, (cx + dx, cy + dy), olcek)
                sk = ortak.keskinlik(kk)
                if sk > es:
                    en, es = (kk, cp), sk
        out[k] = en
    pal = ortak.palet_yap([k for k, _ in out.values()], c["palet"])
    sonuc = {}
    for k, (kk, cp) in out.items():
        kk = ortak.palete_oturt(kk, pal)
        op = kk[:, :, 3] > 0
        ys, xs = np.where(op.any(1))[0], np.where(op.any(0))[0]
        sonuc[k] = (kk[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1].copy(), (cp[0] - xs[0], cp[1] - ys[0]))
    return sonuc, olcek


def kare_olcu(ad, sonuc):
    kullan = set(a for s in SERITLER[ad].values() for a in s)
    sol = sag = ust = alt = 0
    for a in kullan:
        k, cp = sonuc[a]
        sol = max(sol, cp[0])
        sag = max(sag, k.shape[1] - cp[0])
        ust = max(ust, cp[1])
        alt = max(alt, k.shape[0] - cp[1])
    return sol, sag, ust, alt


def yerlestir(k, cp, K, capa):
    kare = np.zeros((K, K, 4), np.uint8)
    x0, y0 = int(capa[0] - cp[0]), int(capa[1] - cp[1])
    kare[y0:y0 + k.shape[0], x0:x0 + k.shape[1]] = k
    return kare


def kutular(ad, sonuc, K, capa):
    out = {}
    nb = sum(1 for s, _ in [("bekle", 0)] if True)
    bek = [a for a in SERITLER[ad]["Idle"]]
    on0 = max(sonuc[a][0].shape[1] - sonuc[a][1][0] for a in bek)
    for anim, liste in SERITLER[ad].items():
        o = []
        for a in liste:
            k, cp = sonuc[a]
            op = k[:, :, 3] > 0
            ys = np.where(op.any(1))[0]
            xs = np.where(op.any(0))[0]
            g = [int(xs[0] - cp[0]), int(ys[0] - cp[1]), int(xs[-1] - xs[0] + 1), int(ys[-1] - ys[0] + 1)]
            s = None
            e = None
            if ad != "zehir_tanki" and (anim.startswith("Attack") or anim == "WalkAttack"):
                lim = on0 + 5
                tum = np.where(op.any(0))[0]
                if tum[-1] - cp[0] + 1 > lim:
                    sx0 = lim - 12 + cp[0]
                    kol = op[:, sx0:]
                    yy = np.where(kol.any(1))[0]
                    xx = np.where(kol.any(0))[0] + sx0
                    s = [int(xx[0] - cp[0]), int(yy[0] - cp[1]), int(xx[-1] - xx[0] + 1), int(yy[-1] - yy[0] + 1)]
                    on = tum[-1]
                    sut = np.where(op[:, max(0, on - 3):on + 1].any(1))[0]
                    e = [int(on - cp[0]), int((sut[0] + sut[-1]) // 2 - cp[1])]
            idx = len(o)
            if ad == "kaya" and anim == "Attack2" and idx in (3, 4):
                # yumruk kareleri: govde onunden cikan yumruk = en ondeki 28 sutun (gorunur yumruk, +uzatma yok)
                on = xs[-1]
                sx0 = max(0, on - 27)
                yy = np.where(op[:, sx0:on + 1].any(1))[0]
                s = [int(sx0 - cp[0]), int(yy[0] - cp[1]), int(on - sx0 + 1), int(yy[-1] - yy[0] + 1)]
                e = [int(on - cp[0]), int((yy[0] + yy[-1]) // 2 - cp[1])]
            if ad == "tirpan" and (anim.startswith("Attack") or anim == "WalkAttack"):
                # bacak uclarinin otesi (>= 46 px on): bicak / uc disli kanca
                sx0 = 46 + cp[0]
                s = e = None
                if sx0 < op.shape[1] and op[:, sx0:].any():
                    xx = np.where(op[:, sx0:].any(0))[0] + sx0
                    yy = np.where(op[:, sx0:].any(1))[0]
                    if xx[-1] - xx[0] + 1 >= 14:
                        s = [int(xx[0] - cp[0]), int(yy[0] - cp[1]), int(xx[-1] - xx[0] + 1), int(yy[-1] - yy[0] + 1)]
                        sut = np.where(op[:, max(0, xx[-1] - 3):xx[-1] + 1].any(1))[0]
                        e = [int(xx[-1] - cp[0]), int((sut[0] + sut[-1]) // 2 - cp[1])]
            if ad == "kaya" and anim == "Attack3":
                # firlatma: eller tepede; el noktasi = en ust 14 satirin agirlik merkezi
                yy, xx = np.nonzero(op[:ys[0] + 14])
                e = [int(xx.mean() - cp[0]), int(yy.mean() - cp[1])]
            o.append({"g": g, "s": s, "e": e})
        out[anim] = o
    return out


def yaz(ad):
    sonuc, olcek = uret(ad)
    sol, sag, ust, alt = kare_olcu(ad, sonuc)
    K = int(np.ceil(max(sol + sag, ust + alt) / 8.0)) * 8
    cx = int(np.ceil(sol)) + (K - int(np.ceil(sol)) - int(np.ceil(sag))) // 2
    cy = K - 1 - int(np.ceil(alt)) if alt > 0 else K - 1
    capa = (cx, cy)
    dizin = os.path.join(CIKTI, ad)
    os.makedirs(dizin, exist_ok=True)
    for anim, liste in SERITLER[ad].items():
        kareler = [yerlestir(*sonuc[a], K, capa) for a in liste]
        Image.fromarray(np.concatenate(kareler, 1)).save(os.path.join(dizin, anim + ".png"))
    kt = kutular(ad, sonuc, K, capa)
    meta = {"kare": K, "capa": [capa[0], capa[1]], "olcek": round(olcek, 4), "kutu": kt}
    json.dump(meta, open(os.path.join(dizin, "kutular.json"), "w"), separators=(",", ":"))
    print(ad, "KARE", K, "capa", capa, "yayilim sol/sag/ust/alt %d %d %d %d" % (sol, sag, ust, alt))
    return sonuc, olcek, K, capa


def kontak(ad, dizin):
    os.makedirs(dizin, exist_ok=True)
    sonuc, olcek, K, capa = yaz(ad)
    Z = 2
    bg = (58, 58, 64, 255)
    for anim, liste in SERITLER[ad].items():
        n = len(liste)
        sut = min(n, 5)
        sat = (n + sut - 1) // sut
        sh = Image.new("RGBA", (K * Z * sut, K * Z * sat), bg)
        for i, a in enumerate(liste):
            r, c = divmod(i, sut)
            g = Image.fromarray(yerlestir(*sonuc[a], K, capa)).resize((K * Z, K * Z), Image.NEAREST)
            sh.alpha_composite(g, (c * K * Z, r * K * Z))
            px, py = c * K * Z + capa[0] * Z, r * K * Z + capa[1] * Z
            for d in range(-5, 6):
                for xx, yy in ((px + d, py), (px, py + d)):
                    if 0 <= xx < sh.width and 0 <= yy < sh.height:
                        sh.putpixel((xx, yy), (255, 0, 80, 255))
        sh.save(os.path.join(dizin, "kontak_%s_%s.png" % (ad, anim)))
    print("kontak yazildi:", dizin)


if __name__ == "__main__":
    adlar = list(BOSS)
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        for a in adlar:
            kontak(a, sys.argv[2])
    else:
        for a in adlar:
            yaz(a)
