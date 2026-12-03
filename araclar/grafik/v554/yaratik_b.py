"""v5.54: kullanicinin 2. perde yaratik sayfasi B (kaynak/yaratik_B_spor_yumurta_mayin_balik_solucan.png, 1536x1024,
siyah zemin, yazisiz) oyuna kazinir. 8 satir:
  1 SPOR yuzme 4            -> spor_ucus_0..3
  2 SPOR patlama / olum 6   -> spor_olum_0..5      (yesil buluta dagilir)
  3 YUMURTA kumesi bekle 4  -> yumurta_bekle_0..3
  4 YUMURTA catlama 6       -> yumurta_catla_0..5  (kare 4: orumcek cikar; oyunda yengec dogdugu an)
  5 YUMURTA olum 6          -> yumurta_olum_0..5   (yesil sivi)
  6 MAYIN nabiz 4           -> mayin_nabiz_0..3    (yesil isik; 0 sonuk, 2 parlak)
  7 BALIK sicrama 9         -> balik_ziplama_0..8  (cizili su sicramasi SILINIR: oyunun kendi su kivilcimi var)
  8 SOLUCAN cik / isir / gom 10 -> solucan_hareket_0..9
Olum karelerinin (spor, yumurta) hepsi icin _s (isik hassasiyeti: parlak yesil / beyaz ~%55 kisik) surumu de yazilir.
Hepsi kaynakta saga bakar; oyunda sola bakinca ayna alinir (kod_attr 0x40).
Eski yumurta_N / yumurta_acik (yumurta_taret.gd'nin atlas kareleri) ve atlas spor_N / mayin / balik_N / tsolucan_* durur:
yeni kare adlari onlarla CAKISMAZ (yumurta_taret ayni ad ailesini kullanir).

Yontem: yaratik_a.py ile ayni (v5.42 ortak.py): siyah zemine gore on plan maskesi, alan ortalamasi ile kucultme
(5x5 faz aramasiyla en keskin izgara), yaratik basina palet, capa.
Capa: spor = ilk karenin govde merkezi (satirdaki kare ayni izgarada oldugundan 151,5 px adimla kayar: patlama bulutu
yerinde kalir); yumurta ve solucan = taban capanin 16 px altinda (izgara x, satir tabani medyan); mayin = kare ortasi;
balik = maske agirlik merkezi (govde).
Boyut: spor 19 px (eski 13-15; kutu degismedi), yumurta 36 (eski 31), mayin 44 (eski 42), balik 32 (eski 26), solucan 29
(eski 25) piksel genislik.

    python3 yaratik_b.py                 # PNG'leri + capalar.json'u yazar
    python3 yaratik_b.py --kontak DOSYA  # oyun karesi kontak sayfasi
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
KAYNAK = os.path.join(AD, "kaynak", "yaratik_B_spor_yumurta_mayin_balik_solucan.png")
DOLMA = os.path.join(AD, "kaynak", "yumurta_yeniden_dolma.png")      # 2508x627, tek satir 8 kare
UST_DIR = os.path.join(KOK, "assets/v57/sprite")

ZEMIN = 16.0
ADIM = 151.5                      # kaynakta kare izgarasi (px)
GEN = {"spor": 19.0, "yumurta": 36.0, "mayin": 44.0, "balik": 32.0, "solucan": 29.0}
PALET = {"spor": 40, "yumurta": 56, "mayin": 32, "balik": 40, "solucan": 48}
# (yaratik, tur, kare sayisi, satir y araligi anahtari)
SATIRLAR = [("spor", "ucus", 4), ("spor", "olum", 6), ("yumurta", "bekle", 4), ("yumurta", "catla", 6),
            ("yumurta", "olum", 6), ("mayin", "nabiz", 4), ("balik", "ziplama", 9), ("solucan", "hareket", 10)]
OLUM = ("spor", "yumurta")        # tur == "olum" olanlara _s yazilir (yumurta "dolma" kare 6: parilti, _s de yazilir)


def kareleri_bul(a):
    m = ortak.maske_yap(a, esik=10, min_alan=6)
    satir = ortak.araliklar(m.sum(1), 4)
    assert len(satir) == 8, satir
    out = []
    for si, ((y0, y1), (ad, tur, nk)) in enumerate(zip(satir, SATIRLAR)):
        c = ortak.araliklar(m[y0:y1 + 1].sum(0), 6)
        if si == 1:                                  # patlama: son iki toz grubu ayni kare
            c = c[:5] + [(c[5][0], c[6][1])]
        assert len(c) == nk, (si, len(c), nk, c)
        row = []
        for (x0, x1) in c:
            ya0, ya1, xa0, xa1 = y0 - 3, y1 + 4, max(0, x0 - 3), x1 + 4
            row.append((a[ya0:ya1, xa0:xa1].copy(), m[ya0:ya1, xa0:xa1].copy(), xa0, ya0))
        out.append(row)
    return out


def balik_temizle(rgb, m):
    """Su sicramasi (mavi, govdeden kopuk / govdeye yapisik damla + birikinti) silinir: yalniz en buyuk govde kalir."""
    # v5.54 (2): kuyruk ucunda kalan acik mavi su damlasi pikselleri: renkle sil (govde koyu mavi-gri / kirmizi,
    # su acik mavi: b > 150 ve b - r > 40), 1 px genisletip kenar piksellerini (mavimsi, kirmizi degil) da al.
    su = (rgb[:, :, 2] > 150) & (rgb[:, :, 2] - rgb[:, :, 0] > 40)
    kenar = ndimage.binary_dilation(su, structure=np.ones((3, 3)), iterations=1) & \
        (rgb[:, :, 2] > rgb[:, :, 0] + 12) & (rgb[:, :, 2] > 90)
    rgb = rgb.copy()
    rgb[su | kenar] = 0
    lab, n = ndimage.label(rgb.max(2) > 10, structure=np.ones((3, 3)))
    if n == 0:
        return rgb, m
    alan = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
    buyuk = int(np.argmax(alan)) + 1
    sil = np.zeros(m.shape, bool)
    for i in range(1, n + 1):
        if i == buyuk:
            continue
        k = lab == i
        px = rgb[k]
        mavi = float((px[:, 2] - px[:, 0]).mean())
        if alan[i - 1] < 60 or (alan[i - 1] < 2500 and mavi > 25):
            sil |= k
    # govdeye yapisik damlalar: acik mavi (b > r + 55, b > 150) ve govdenin alt-sol kisminda; govde koyu mavi / kirmizi
    sil_d = ndimage.binary_dilation(sil, iterations=1) & (rgb.max(2) > 0)
    rgb = rgb.copy()
    rgb[sil_d] = 0
    m2 = ndimage.binary_fill_holes(ortak.maske_yap(rgb, esik=10, min_alan=60))
    lab, n = ndimage.label(m2, structure=np.ones((3, 3)))
    if n > 1:
        alan = ndimage.sum(m2, lab, range(1, n + 1))
        m2 = lab == (int(np.argmax(alan)) + 1)
    return rgb, m2


def hazirla():
    a = np.array(Image.open(KAYNAK).convert("RGB")).astype(np.float64)
    sat = kareleri_bul(a)
    out = []
    for si, row in enumerate(sat):
        r2 = []
        for rgb, m, xa0, ya0 in row:
            if SATIRLAR[si][0] == "balik":
                rgb, m = balik_temizle(rgb, m)
            else:
                m = ndimage.binary_fill_holes(m)
            r2.append((rgb, m, xa0, ya0))
        out.append(r2)
    return out


def kutu(m):
    ys, xs = np.nonzero(m)
    return xs.min(), xs.max() + 1, ys.min(), ys.max() + 1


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
    # olcekler: yaratik basina referans karelerin ortalama genisligi
    ref = {"spor": [(0, range(4))], "yumurta": [(2, range(4))], "mayin": [(5, range(4))],
           "balik": [(6, (0, 8))], "solucan": [(7, range(10))]}
    ol = {}
    for ad, lst in ref.items():
        w = []
        for si, idx in lst:
            for i in idx:
                x0, x1, _, _ = kutu(sat[si][i][1])
                w.append(x1 - x0)
        ol[ad] = GEN[ad] / float(np.mean(w))
    ham = {}
    for si, (ad, tur, nk) in enumerate(SATIRLAR):
        row = sat[si]
        s = ol[ad]
        x0, x1, y0, y1 = kutu(row[0][1])
        c0x, c0y = (x0 + x1) / 2 + row[0][2], (y0 + y1) / 2 + row[0][3]      # mutlak kaynak px
        alt = float(np.median([kutu(r[1])[3] + r[3] for r in row]))
        for i, (rgb, m, xa0, ya0) in enumerate(row):
            bx0, bx1, by0, by1 = kutu(m)
            if ad == "spor":
                ax, ay = c0x + ADIM * i - xa0, c0y - ya0
            elif ad == "yumurta" or ad == "solucan":
                ax, ay = c0x + ADIM * i - xa0, alt - ya0 - ZEMIN / s
            elif ad == "mayin":
                ax, ay = (bx0 + bx1) / 2, (by0 + by1) / 2
            else:
                ys, xs = np.nonzero(m)
                ax, ay = float(xs.mean()), float(ys.mean())
            ham[(ad, tur, i)] = (rgb, m, ax, ay, s)
    k1 = {key: kare_yap(*v) for key, v in ham.items()}
    dolma_ham = dolma_hazirla(ol["yumurta"], k1)
    son = {}
    for ad in GEN:
        keys = [k for k in k1 if k[0] == ad]
        pal = ortak.palet_yap([k1[k][0] for k in keys], PALET[ad])
        for k in keys:
            kk, cp = k1[k]
            son[k] = (kirp(ortak.palete_oturt(kk, pal), cp), pal)
    pal = ortak.palet_yap([k1[k][0] for k in k1 if k[0] == "yumurta"], PALET["yumurta"])
    for i, (kk, cp) in enumerate(dolma_ham):
        son[("yumurta", "dolma", i)] = (kirp(ortak.palete_oturt(kk, pal), cp), pal)
    return son


def birlestir(c, n):
    """Kare sayisi n'den fazlaysa en yakin komsu gruplari birlestirir (parcalanan kabuk, parilti)."""
    c = list(c)
    while len(c) > n:
        j = int(np.argmin([c[i + 1][0] - c[i][1] for i in range(len(c) - 1)]))
        c[j:j + 2] = [(c[j][0], c[j + 1][1])]
    return c


def dolma_hazirla(ol_yumurta, k1):
    """Yumurta yeniden dolma (8 kare, yumurta_dolma_0..7): bekle ile ayni ayak cizgisi / x merkezi;
    olcek: dolu kume (kare 8) genisligi = bekle karelerinin ortalama genisligi (ol_yumurta yedegi)."""
    a = np.array(Image.open(DOLMA).convert("RGB")).astype(np.float64)
    m = ortak.maske_yap(a, esik=24, min_alan=12)
    satir = ortak.araliklar(m.sum(1), 4)
    y0, y1 = satir[0][0], satir[-1][1]
    sut = birlestir(ortak.araliklar(m[y0:y1 + 1].sum(0), 6), 8)
    assert len(sut) == 8, sut
    ham = []
    for (x0, x1) in sut:
        ya0, ya1, xa0, xa1 = y0 - 3, y1 + 4, max(0, x0 - 3), x1 + 4
        mm = ndimage.binary_fill_holes(m[ya0:ya1, xa0:xa1])
        ham.append((a[ya0:ya1, xa0:xa1].copy(), mm, xa0, ya0))
    bek = [k1[("yumurta", "bekle", i)] for i in range(4)]
    # bekle genisligi (oyun px): kare_yap ciktisinin opak genisligi
    bw = float(np.mean([(np.where((b[0][:, :, 3] > 0).any(0))[0].max() - np.where((b[0][:, :, 3] > 0).any(0))[0].min() + 1) for b in bek]))
    x0, x1, _, _ = kutu(ham[7][1])
    s = bw / float(x1 - x0)
    alt = float(np.median([kutu(r[1])[3] + r[3] for r in ham]))
    out = []
    for rgb, mm, xa0, ya0 in ham:
        bx0, bx1, _, _ = kutu(mm)
        out.append(kare_yap(rgb, mm, (bx0 + bx1) / 2.0, alt - ya0 - ZEMIN / s, s))
    print("dolma: olcek %.4f (kaynak genislik %d -> %.1f px), bekle genisligi %.1f" % (s, x1 - x0, (x1 - x0) * s, bw))
    return out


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
        if (tur == "olum" and ad in OLUM) or (tur == "dolma" and i == 6):
            Image.fromarray(yumusat(k, pal)).save(os.path.join(UST_DIR, anahtar + "_s.png"))
            capalar[anahtar + "_s"] = capalar[anahtar]
            n += 1
    json.dump(capalar, open(os.path.join(UST_DIR, "capalar.json"), "w"), indent=1, sort_keys=True)
    print("yazildi: %d kare" % n)


def kontak(dosya):
    son = kareler()
    Z = 4
    bg = (58, 58, 64, 255)
    cw, ch = 56 * Z, 48 * Z
    sh = Image.new("RGBA", (10 * cw, 9 * ch), bg)
    for si, (ad, tur, nk) in enumerate(SATIRLAR + [("yumurta", "dolma", 8)]):
        for i in range(nk):
            (k, cp), _ = son[(ad, tur, i)]
            g = Image.fromarray(k).resize((k.shape[1] * Z, k.shape[0] * Z), Image.NEAREST)
            ox, oy = i * cw + 24 * Z, si * ch + 26 * Z
            sh.alpha_composite(g, (ox - int(cp[0]) * Z, oy - int(cp[1]) * Z))
            for d in range(-5, 6):
                for xx, yy in ((ox + d, oy), (ox, oy + d)):
                    sh.putpixel((xx, yy), (255, 0, 80, 255))
            if ad in ("yumurta", "solucan"):           # taban cizgisi (capa + 16)
                for xx in range(cw - 4):
                    sh.putpixel((i * cw + xx, oy + int(ZEMIN) * Z), (0, 255, 255, 255))
    sh.save(dosya)
    print("kontak yazildi:", dosya)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        kontak(sys.argv[2])
    else:
        yaz()
