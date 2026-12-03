"""v5.54: kullanicinin 2. perde yaratik sayfasi A (kaynak/yaratik_A_ahtapot_salyangoz_kurbaga.png, 1182x1330, siyah
zemin, yazisiz) oyuna kazinir. 9 satir:
  1 AHTAPOT bekleme 6      -> ahtapot_bekle_0..5
  2 AHTAPOT saldiri 6      -> ahtapot_saldiri_0..5   (kare 2: asit damlasi birakilir; cizili damla SILINIR)
  3 AHTAPOT olum 8         -> ahtapot_olum_0..7
  4 SALYANGOZ surunme 4    -> salyangoz_yuru_0..3
  5 SALYANGOZ saldiri 8    -> salyangoz_saldiri_0..7 (kare 4: asit tukurulur; cizili mermi / damlalar SILINIR)
  6 SALYANGOZ olum 8       -> salyangoz_olum_0..7
  7 KURBAGA hareket-ziplama 6 -> kurbaga_hareket_0..5 (0,1,4,5 yurume; 2 yukselis, 3 tepe / dusus; 4 inis)
  8 KURBAGA atis 6         -> kurbaga_ates_0..5      (kare 2-4: cizili isin / ok SILINIR)
  9 KURBAGA olum 8         -> kurbaga_olum_0..7
Olum karelerinin hepsi icin _s (isik hassasiyeti: parlak yesil / beyaz ~%55 kisik) surumu de yazilir.
Hepsi kaynakta saga bakar; oyunda sola bakinca ayna alinir (kod_attr 0x40).

Yontem (v5.42 ortak.py / v5.43 v543.py): siyah zemine gore on plan maskesi, bilesenlere gore kareler, alan ortalamasi ile
kucultme (5x5 faz aramasiyla en keskin izgara), yaratik basina palet, capa. Mermi / asit / isin: yesil bilesen ve
renk kurallariyla silinir; govdenin icine kalan delik en yakin govde rengiyle doldurulur.
Capa: yer yaratiklari (salyangoz, kurbaga) tabani capanin 16 px altinda (eski kareler gibi); x = kabuk (salyangoz) /
sirt cantasi solu (kurbaga) + sabit kayma. Ahtapot: kabuk merkezi (govde), olum karelerinin son yarisi tabana gore.
Boyut: ahtapot 24 px, salyangoz 37 px, kurbaga 35 px genislik (eski 20 / 32 / 32; kutular degismedi).

    python3 yaratik_a.py                 # PNG'leri + capalar.json'u yazar
    python3 yaratik_a.py --kontak DOSYA  # oyun karesi kontak sayfasi
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

AD = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AD, "..", "v542"))
import ortak  # noqa: E402

KOK = os.path.abspath(os.path.join(AD, "..", "..", ".."))
KAYNAK = os.path.join(AD, "kaynak", "yaratik_A_ahtapot_salyangoz_kurbaga.png")
UST_DIR = os.path.join(KOK, "assets/v57/sprite")

ZEMIN = 16.0                      # yer yaratiklarinda taban, capanin 16 px altinda
GEN = {"ahtapot": 24.0, "salyangoz": 37.0, "kurbaga": 35.0}
PALET = {"ahtapot": 40, "salyangoz": 48, "kurbaga": 48}
SATIRLAR = [("ahtapot", "bekle", 6), ("ahtapot", "saldiri", 6), ("ahtapot", "olum", 8),
            ("salyangoz", "yuru", 4), ("salyangoz", "saldiri", 8), ("salyangoz", "olum", 8),
            ("kurbaga", "hareket", 6), ("kurbaga", "ates", 6), ("kurbaga", "olum", 8)]


def yesil(a, d=25):
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    return (g > r + d) & (g > b + d)


def temizle(a):
    """Mermi / asit / isin piksellerini siler. Doner: a (siyahlanmis), silinen maske."""
    a = a.copy()
    sil = np.zeros(a.shape[:2], bool)
    # --- ahtapot saldirisi (y 150..330): govdede yesil yok -> kucuk yesil bilesenler (damla + iz)
    ye = yesil(a, 12) & (a.max(2) > 8)
    ye[:150] = False
    ye[330:] = False
    lab, n = ndimage.label(ye, structure=np.ones((3, 3)))
    for i in range(1, n + 1):
        if (lab == i).sum() < 900:
            sil |= lab == i
    # --- salyangoz saldirisi (y 590..690): kabuk (en buyuk yesil bilesen) disindaki yesil bilesenler
    ye = yesil(a, 12) & (a.max(2) > 8)
    ye[:590] = False
    ye[690:] = False
    lab, n = ndimage.label(ye, structure=np.ones((3, 3)))
    for i in range(1, n + 1):
        if (lab == i).sum() < 1500:
            sil |= lab == i
    # --- kurbaga isini (y 990..1090): namlu ucundan sagdaki ince cizgi + ok
    m = a.max(2) > 8
    for (x0, x1) in ((330, 530), (530, 710), (710, 860)):
        sub = m[990:1090, x0:x1]
        r, g, b = [a[990:1090, x0:x1, c].astype(int) for c in range(3)]
        mx, mn = np.maximum(np.maximum(r, g), b), np.minimum(np.minimum(r, g), b)
        isin = ((g > 150) & (b < 150) & (g > r - 10)) | ((mx - mn < 70) & (mx > 120)) | ((r > 170) & (g > 170) & (b < 190))
        gov = sub & ~isin
        gc = np.where(gov.any(0))[0]
        kes = None
        for c in range(gc.max(), -1, -1):
            if gov[:, c].sum() >= 8:      # namlu ucu: sutun yuksekligi >= 8 olan en sagdaki govde sutunu
                kes = c
                break
        hh = sub.sum(0)
        for c in range(40, len(hh) - 3):     # ince cizgi (isin) basliyor: 3 sutun art arda <= 10 px
            if (hh[c:c + 3] <= 10).all() and c < kes:
                kes = c - 1
                break
        sil[990:1090, x0 + kes + 1:x1] |= sub[:, kes + 1:]
    sil_k = ndimage.binary_dilation(sil, iterations=1) & (a.max(2) > 0)
    a[sil_k] = 0
    return a, sil_k


def doldur(a, sil):
    """Silinen piksellerden govdenin icinde kalanlari (delik) en yakin kalan govde rengiyle doldur."""
    kalan = a.max(2) > 8
    kapali = ndimage.binary_fill_holes(ndimage.binary_closing(kalan, structure=np.ones((3, 3)), iterations=2))
    ic = sil & kapali & ~kalan
    if ic.any():
        idx = ndimage.distance_transform_edt(~kalan, return_distances=False, return_indices=True)
        a[ic] = a[idx[0][ic], idx[1][ic]]
    return a


def kareleri_bul(a):
    m = ortak.maske_yap(a, esik=10, min_alan=6)
    satir = ortak.araliklar(m.sum(1), 4)
    assert len(satir) == 9, satir
    lab, n = ndimage.label(m, structure=np.ones((3, 3)))
    out = []
    for (y0, y1), (_, _, nk) in zip(satir, SATIRLAR):
        parca = []
        for i, sl in enumerate(ndimage.find_objects(lab), 1):
            if sl[0].start >= y0 - 2 and sl[0].stop <= y1 + 3:
                if int((lab[sl] == i).sum()) > 700:
                    parca.append((sl[1].start, i, sl))
        parca.sort()
        assert len(parca) == nk, (y0, len(parca), nk)
        row = []
        for _, i, sl in parca:
            p = 3
            ya0, ya1, xa0, xa1 = max(0, sl[0].start - p), sl[0].stop + p, max(0, sl[1].start - p), sl[1].stop + p
            mm = (lab == i)[ya0:ya1, xa0:xa1]
            row.append((a[ya0:ya1, xa0:xa1], ndimage.binary_fill_holes(mm)))
        out.append(row)
    return out


def hazirla():
    a0 = np.array(Image.open(KAYNAK).convert("RGB")).astype(np.float64)
    a, sil = temizle(a0)
    a = doldur(a, sil)
    return kareleri_bul(a)


def olcekler(sat):
    o = {}
    for ad in GEN:
        i = [k for k, s in enumerate(SATIRLAR) if s[0] == ad][0]
        w = np.mean([np.ptp(np.where(m.any(0))[0]) + 1 for _, m in sat[i]])
        o[ad] = GEN[ad] / w
    return o


def olcu(rgb, m, ad):
    ys, xs = np.nonzero(m)
    d = {"sol": float(xs.min()), "sag": float(xs.max() + 1), "alt": float(ys.max() + 1), "ust": float(ys.min())}
    d["cx"] = (d["sol"] + d["sag"]) / 2
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    if ad == "ahtapot":
        k = m & (b > r + 15)                     # mavi-mor kabuk
    elif ad == "salyangoz":
        k = m & yesil(rgb, 20)                   # yesil kabuk
    else:
        k = m
    if k.sum() < 30:
        k = m
    yk, xk = np.nonzero(k)
    d["kx"], d["ky"] = float(np.median(xk)), float(yk.mean())
    d["my"] = float(ys.mean())
    return d


def kare_yap(rgb, m, ax, ay, olcek):
    en, es = None, -1
    for dx in np.linspace(-0.5 / olcek, 0.5 / olcek, 5):
        for dy in np.linspace(-0.5 / olcek, 0.5 / olcek, 5):
            k, cp = ortak.kucult(rgb, m, (ax + dx, ay + dy), olcek)
            sk = ortak.keskinlik(k)
            if sk > es:
                en, es = (k, cp), sk
    return en


def kirp(k, cp):
    op = k[:, :, 3] > 0
    ys = np.where(op.any(1))[0]
    xs = np.where(op.any(0))[0]
    return k[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1].copy(), (cp[0] - xs[0], cp[1] - ys[0])


def kareler():
    sat = hazirla()
    ol = olcekler(sat)
    ham = {}
    for si, (ad, tur, nk) in enumerate(SATIRLAR):
        for i, (rgb, m) in enumerate(sat[si]):
            ham[(ad, tur, i)] = (rgb, m, olcu(rgb, m, ad), ol[ad])
    ref = {}
    for ad, tur, idx in (("ahtapot", "bekle", range(6)), ("salyangoz", "yuru", range(4)),
                         ("kurbaga", "hareket", (0, 1, 4, 5))):
        o = [ham[(ad, tur, i)][2] for i in idx]
        ref[ad] = {k: float(np.mean([x[k] for x in o])) for k in o[0]}
    cikti = {}
    for (ad, tur, i), (rgb, m, o, s) in ham.items():
        R = ref[ad]
        if ad == "ahtapot":
            ax, ay = o["kx"], o["ky"]
            if tur == "olum" and i >= 4:             # kabuk cokerken taban hizasi ayni kalir
                o3 = ham[(ad, tur, 3)][2]
                ay = o["alt"] - (o3["alt"] - o3["ky"])
        elif ad == "salyangoz":
            ax = o["kx"] + (R["cx"] - R["kx"])       # kabuk merkezi + sabit kayma (bbox merkezine)
            ay = o["alt"] - ZEMIN / s
        else:
            ax = o["cx"] if (tur == "olum" and i >= 5) else o["sol"] + (R["cx"] - R["sol"])
            ay = o["alt"] - ZEMIN / s
            if tur == "hareket" and i in (2, 3):     # havada: govde merkezi yer karesiyle ayni
                ay = o["my"] + (R["alt"] - R["my"]) - ZEMIN / s
        cikti[(ad, tur, i)] = (rgb, m, ax, ay, s)
    k1 = {key: kare_yap(*v) for key, v in cikti.items()}
    son = {}
    for ad in GEN:
        keys = [k for k in k1 if k[0] == ad]
        pal = ortak.palet_yap([k1[k][0] for k in keys], PALET[ad])
        for k in keys:
            kk, cp = k1[k]
            son[k] = (kirp(ortak.palete_oturt(kk, pal), cp), pal)
    return son


def yumusat(k, pal):
    """Isik hassasiyeti: parlak yesil / beyaz pikselleri ~%55 parlakliga ceker."""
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


def yaz():
    capalar = json.load(open(os.path.join(UST_DIR, "capalar.json")))
    son = kareler()
    n = 0
    for (ad, tur, i), ((k, cp), pal) in son.items():
        anahtar = "%s_%s_%d" % (ad, tur, i)
        Image.fromarray(k).save(os.path.join(UST_DIR, anahtar + ".png"))
        capalar[anahtar] = [int(round(cp[0])), int(round(cp[1]))]
        n += 1
        if tur == "olum":
            Image.fromarray(yumusat(k, pal)).save(os.path.join(UST_DIR, anahtar + "_s.png"))
            capalar[anahtar + "_s"] = capalar[anahtar]
            n += 1
    json.dump(capalar, open(os.path.join(UST_DIR, "capalar.json"), "w"), indent=1, sort_keys=True)
    print("yazildi: %d kare" % n)


def kontak(dosya):
    son = kareler()
    Z = 4
    bg = (58, 58, 64, 255)
    cw, ch = 56 * Z, 44 * Z
    sh = Image.new("RGBA", (8 * cw, 9 * ch), bg)
    for si, (ad, tur, nk) in enumerate(SATIRLAR):
        for i in range(nk):
            (k, cp), _ = son[(ad, tur, i)]
            g = Image.fromarray(k).resize((k.shape[1] * Z, k.shape[0] * Z), Image.NEAREST)
            ox, oy = i * cw + 24 * Z, si * ch + 26 * Z
            sh.alpha_composite(g, (ox - int(cp[0]) * Z, oy - int(cp[1]) * Z))
            for d in range(-5, 6):
                for xx, yy in ((ox + d, oy), (ox, oy + d)):
                    sh.putpixel((xx, yy), (255, 0, 80, 255))
            if ad != "ahtapot":                        # taban cizgisi (capa + 16)
                for xx in range(cw - 4):
                    sh.putpixel((i * cw + xx, oy + int(ZEMIN) * Z), (0, 255, 255, 255))
    sh.save(dosya)
    print("kontak yazildi:", dosya)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        kontak(sys.argv[2])
    else:
        yaz()
