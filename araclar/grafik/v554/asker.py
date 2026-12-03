"""v5.54: kullanicinin L1 / L2 / L4 asker sayfalari (kaynak/asker_L1_e.png, asker_L2_f.png, asker_L4_n.png, 1448x1086,
siyah zemin, yazisiz) oyuna kazinir. v5.43 (v543.py asker) ve v5.39 (kullanici_sayfa.py) yontemi:
siyah zemin maskesi, alan ortalamasi ile kucultme (5 fazli en keskin izgara), palete oturtma, ayak cizgisi capasi.

Setler (bolumun `dusman_seti` degeri): L1 "e" (bolum1.tscn eskiden bos "" idi; "" ile "e" ayni eski atlas karelerini
kullaniyordu), L2 "f", L4 "n".

Satirlar (hepsinde ayni): 1 bekleme 4 | 2 kosu 8 | 3 yuru 8 | 4 ayakta ates 6 (namlu alevi) | 5 bomba atma 6 |
6 vurulma + olum 9 | 7 nisan 3 poz (capraz yukari, capraz yukari, ileri / hafif yukari).

Cikti (assets/v57/sprite, capalar.json), c / k / m ... setleriyle ayni adlar:
  <set>_ates_0..3   bekleme 0..3 (nisan / soluma)          <set>_ates_4..7  ates satirinin 1..4. kareleri
                    (4 kivilcim, 5 buyuk alev, 6 tepme, 7 donus; alev SILINIR, oyunda NamluAlevi cizer)
  <set>_olum_0..8   vurulma + olum (kivilcimlar SILINIR; Isabet kendi kivilcimini cizer)
  <set>_kosu_0..7, <set>_yuru_0..7, <set>_bomba_0..5 (ucan bomba + hiz cizgileri SILINIR; bombayi bombaci.gd dogurur)
  <set>_nisan_0..2  YENI: nisanci yukari bakis pozlari (keskin_nisanci.gd)
  <set>_26t_1       kum torbasi (siper.gd): HD setlerdeki 49x20 / capa (16,4) olcusunde, set renginde
Boy: yuru_0 = 35 px (c_ates_0 / v543 ile ayni), capa x = miğfer x'i c_kos_0 ile ayni, taban cizgisi = capa y + 15.

    python3 asker.py                 # PNG'leri + capalar.json'u yazar, namlu uclarini yazdirir
    python3 asker.py --kontak DOSYA  # kaynak <-> oyun karesi kontak sayfasi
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
KAY = os.path.join(AD, "kaynak")
UST_DIR = os.path.join(KOK, "assets/v57/sprite")

# set: (kaynak dosya, bombanin elden ciktigi kare (bombaci.gd BOMBA_BIRAK ile ayni))
SETLER = {"e": ("asker_L1_e.png", 3), "f": ("asker_L2_f.png", 4), "n": ("asker_L4_n.png", 4)}
SATIR_N = [4, 8, 8, 6, 6, 9, 3]
ASK_BOY = 35.0
ESIK = 10
PALET_N = 56
ADLAR = {1: "kosu_%d", 2: "yuru_%d", 4: "bomba_%d", 5: "olum_%d", 6: "nisan_%d"}


def hucreler(ad):
    """7 satir x kare: [(rgb, maske, x0, y0), ...]. Ucan bomba / hiz cizgileri / ayrik kivilcimlar (kare disi kucuk
    lekeler) burada elenir; namlu alevi (govdeye bitisik) `alev_kes` ile silinir."""
    a = np.array(Image.open(os.path.join(KAY, ad)).convert("RGB")).astype(np.float64)
    m = a.max(2) > ESIK
    m = ndimage.binary_opening(m, structure=np.ones((2, 2)))
    lab, n = ndimage.label(ndimage.binary_dilation(m, iterations=3), structure=np.ones((3, 3)))
    parca = []
    for i, sl in enumerate(ndimage.find_objects(lab), 1):
        if int((m & (lab == i)).sum()) >= 1500:
            parca.append((sl[0].stop, sl[1].start, i, sl))
    assert len(parca) == sum(SATIR_N), len(parca)
    parca.sort()
    sat, k = [], 0
    for n_ in SATIR_N:
        r = sorted(parca[k:k + n_], key=lambda t: t[1])
        k += n_
        kareler = []
        for _, _, i, sl in r:
            y0, y1, x0, x1 = max(0, sl[0].start - 4), sl[0].stop + 4, max(0, sl[1].start - 4), sl[1].stop + 4
            mm = (m & (lab == i))[y0:y1, x0:x1]
            kareler.append([a[y0:y1, x0:x1], ndimage.binary_fill_holes(mm), x0, y0])
        sat.append(kareler)
    return sat


def mifer_x(m, oran=0.22):
    ys, xs = np.nonzero(m)
    return float(np.median(xs[ys <= ys.min() + oran * (ys.max() - ys.min())]))


def ayak_x(m, oran=0.25):
    ys, xs = np.nonzero(m)
    return float(np.median(xs[ys >= ys.max() - oran * (ys.max() - ys.min())]))


def alev_kes(sat):
    """Ates satiri: alevsiz kareler (0, 1, 5) miğfere gore namlu ucunun x'ini verir (lim). Namlu alevi olan kareler
    (maske lim'in sagina tasar): alev tabani namluya gomulu oldugundan, lim - PAY'in sagi silinir ve yerine alevsiz
    referans karenin (5) namlu ucu (miğfer x'ine ve miğfer tepesine gore hizali) konur. Alev SILINIR."""
    kar = sat[3]
    lim = max(float(np.nonzero(kar[j][1].any(0))[0].max()) - mifer_x(kar[j][1]) for j in (0, 1, 5)) + 2.0
    PAY = 16
    rrgb, rm, _, _ = kar[5]
    rhx = mifer_x(rm)
    rtop = int(np.nonzero(rm.any(1))[0].min())
    for j, (rgb, m, x0, y0) in enumerate(kar):
        hx = mifer_x(m)
        tasan = int(m[:, int(np.floor(hx + lim)) + 1:].sum())
        c0 = int(np.floor(hx + lim)) - PAY
        if tasan > 40 and j != 5:
            top = int(np.nonzero(m.any(1))[0].min())
            m[:, max(0, c0):] = False
            for yy in range(m.shape[0]):
                sy = yy - top + rtop
                if not 0 <= sy < rm.shape[0]:
                    continue
                for xx in range(max(0, c0), m.shape[1]):
                    sx = int(round(xx - hx + rhx))
                    if 0 <= sx < rm.shape[1] and rm[sy, sx]:
                        m[yy, xx] = True
                        rgb[yy, xx] = rrgb[sy, sx]
        m[:, int(np.floor(hx + lim)) + 1:] = False
    return lim


def kivilcim_sil(sat):
    """Vurulma satiri 1. ve 2. kare: govdeye degen parlak sari / beyaz kivilcim pikselleri silinir (govde renklerine
    benzemeyen: cok parlak ve doygun sari), bosalan delikler en yakin govde rengiyle dolar."""
    for j in (1, 2):
        rgb, m, x0, y0 = sat[5][j]
        r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
        kiv = m & (r > 235) & (g > 190) & (b < 115)
        kiv = ndimage.binary_dilation(kiv, iterations=1) & m
        if kiv.sum() == 0:
            continue
        iyi = m & ~kiv
        lab, n = ndimage.label(iyi, structure=np.ones((3, 3)))
        if n > 1:                                   # ayrilan kucuk lekeler
            alan = ndimage.sum(iyi, lab, range(1, n + 1))
            for i, al in enumerate(alan, 1):
                if al < 0.1 * alan.max():
                    iyi[lab == i] = False
        ic = ndimage.binary_fill_holes(iyi) & ~iyi   # govdenin icinde kalan delikler
        yakin = ndimage.distance_transform_edt(~iyi, return_indices=True)[1]
        rgb[ic] = rgb[yakin[0][ic], yakin[1][ic]]
        sat[5][j][1] = iyi | ic


def kucult_en_keskin(rgb, m, capa, olcek):
    en, es = None, -1
    for dx in np.linspace(-0.5 / olcek, 0.5 / olcek, 5):
        for dy in np.linspace(-0.5 / olcek, 0.5 / olcek, 5):
            k, cp = ortak.kucult(rgb, m, (capa[0] + dx, capa[1] + dy), olcek)
            sk = ortak.keskinlik(k)
            if sk > es:
                en, es = (k, cp), sk
    return en


def kirp(a, capa):
    op = a[:, :, 3] > 0
    ys, xs = np.where(op.any(1))[0], np.where(op.any(0))[0]
    return a[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1].copy(), (capa[0] - xs[0], capa[1] - ys[0])


def referans_d_cik():
    """c_kos_0'in miğfer x'i, capasina gore (cikis px)."""
    ref = np.array(Image.open(os.path.join(UST_DIR, "c_kos_0.png")).convert("RGBA"))
    ys, xs = np.nonzero(ref[:, :, 3] > 0)
    ust = ys.min() + 0.22 * (ys.max() - ys.min())
    return float(np.median(xs[ys <= ust])) - json.load(open(os.path.join(UST_DIR, "capalar.json")))["c_kos_0"][0]


def kareleri_hazirla(ad):
    sat = hucreler(ad)
    alev_kes(sat)
    kivilcim_sil(sat)
    h0 = float(np.ptp(np.where(sat[2][0][1].any(1))[0]) + 1)      # yuru_0 boyu
    olcek = ASK_BOY / h0
    d_cik = referans_d_cik()
    # bekleme karelerinde miğfer x - ayak x (nisan satirinda miğfer yerine ayak kullanilir: tufek miğferin ustunde)
    fark = float(np.mean([mifer_x(sat[0][i][1]) - ayak_x(sat[0][i][1]) for i in range(4)]))
    ham = {}
    for r, kareler in enumerate(sat):
        alt = [np.nonzero(m.any(1))[0].max() + 1 + y0 for rgb, m, x0, y0 in kareler]
        zemin = float(np.median(sorted(alt)[-5:])) if r != 5 else None
        if r == 5:
            m0 = kareler[0][1]
            ys0, _ = np.nonzero(m0)
            alt0 = ys0.max() + 1.0 + kareler[0][3]
            cy0 = ys0.mean() + kareler[0][3]
        for i, (rgb, m, x0, y0) in enumerate(kareler):
            ys, xs = np.nonzero(m)
            if r == 6:
                ax = ayak_x(m) + fark - d_cik / olcek
            elif r == 5 and i >= 3:
                ax = float(xs.mean())
            else:
                ax = mifer_x(m) - d_cik / olcek
            if r == 5:
                alt_i = ys.max() + 1.0 + y0
                if i == 0:
                    zy = alt0
                elif i <= 2:
                    zy = alt_i                                      # ayakta: ayaklar yerde
                elif i == 3:
                    zy = min(ys.mean() + y0 + (alt0 - cy0), alt_i)  # son hava karesi
                else:
                    zy = alt_i                                      # yere inmis / yatan
                ay = zy - y0
            else:
                ay = zemin - y0
            k, cp = kucult_en_keskin(rgb, m, (ax, ay), olcek)
            ham[(r, i)] = (k, (cp[0], cp[1] - 15))
    return ham, olcek, sat


def isim(r, i):
    """(satir, kare) -> [oyun anahtarlari]."""
    if r == 0:
        return ["ates_%d" % i]
    if r == 3:
        return ["ates_%d" % (3 + i)] if 1 <= i <= 4 else []
    return [ADLAR[r] % i]


def palet(kareler):
    return ortak.palet_yap(kareler, PALET_N)


def siper_torbasi(set_, capalar):
    """Kum torbasi: HD setlerdeki 49x20 (16,4) olcusu; e: c'nin torbasi, f / n: luminansa gore set renklerine."""
    src = np.array(Image.open(os.path.join(UST_DIR, "c_26t_1.png")).convert("RGBA"))
    cp = json.load(open(os.path.join(UST_DIR, "capalar.json")))["c_26t_1"]
    if set_ != "e":
        rampa = {"f": [(34, 34, 42), (92, 96, 108), (176, 180, 192), (232, 118, 24)],
                 "n": [(26, 20, 40), (92, 38, 120), (214, 36, 150), (70, 224, 240)]}[set_]
        op = src[:, :, 3] > 0
        px = src[op][:, :3].astype(np.float64)
        lum = (px * [0.3, 0.59, 0.11]).sum(1)
        lo, hi = lum.min(), lum.max()
        t = ((lum - lo) / max(1.0, hi - lo)) ** 1.6 * (len(rampa) - 1)
        rp = np.array(rampa, np.float64)
        i0 = np.clip(np.floor(t).astype(int), 0, len(rampa) - 2)
        f = (t - i0)[:, None]
        src[op, :3] = np.round(rp[i0] * (1 - f) + rp[i0 + 1] * f).astype(np.uint8)
    Image.fromarray(src).save(os.path.join(UST_DIR, "%s_26t_1.png" % set_))
    capalar["%s_26t_1" % set_] = [int(cp[0]), int(cp[1])]


def namlu_ucu(k, cp):
    """Karenin en sag (namlu) ucu: en sag opak pikselin en ustteki satiri, capaya gore."""
    op = k[:, :, 3] > 0
    xs = np.where(op.any(0))[0]
    x = xs.max()
    y = np.where(op[:, x])[0].min()
    return int(x - cp[0]), int(y - cp[1])


def yaz():
    capalar = json.load(open(os.path.join(UST_DIR, "capalar.json")))
    for s, (dosya, birak) in SETLER.items():
        ham, olcek, sat = kareleri_hazirla(dosya)
        pal = palet([k for k, _ in ham.values()])
        yazilan = {}
        for (r, i), (k, cp) in ham.items():
            kk, cc = kirp(ortak.palete_oturt(k.copy(), pal), cp)
            for ad in isim(r, i):
                yazilan[ad] = (kk, cc)
        for ad, (kk, cc) in yazilan.items():
            Image.fromarray(kk).save(os.path.join(UST_DIR, "%s_%s.png" % (s, ad)))
            capalar["%s_%s" % (s, ad)] = [int(cc[0]), int(cc[1])]
        siper_torbasi(s, capalar)
        print("%s: olcek %.4f, %d kare, palet %d, bomba birak %d" % (s, olcek, len(yazilan), len(pal), birak))
        print("   namlu ucu (capaya gore): ates_0 %s ates_5 %s nisan_0..2 %s" % (
            namlu_ucu(*yazilan["ates_0"]), namlu_ucu(*yazilan["ates_5"]),
            [namlu_ucu(*yazilan["nisan_%d" % j]) for j in range(3)]))
    json.dump(capalar, open(os.path.join(UST_DIR, "capalar.json"), "w"), indent=1, sort_keys=True)
    print("yazildi")


def kontak(dosya):
    Z = 3
    bg = (58, 58, 64, 255)
    bolumler = []
    for s, (d, _) in SETLER.items():
        ham, olcek, sat = kareleri_hazirla(d)
        pal = palet([k for k, _ in ham.values()])
        bolumler.append((s, ham, olcek, sat, pal))
    satir_say = 7
    P = 44 * Z
    sh = Image.new("RGBA", (9 * P + 8, satir_say * P * len(bolumler) + 8), bg)
    y = 4
    for s, ham, olcek, sat, pal in bolumler:
        for r in range(7):
            for i in range(SATIR_N[r]):
                k, cp = kirp(ortak.palete_oturt(ham[(r, i)][0].copy(), pal), ham[(r, i)][1])
                g = Image.fromarray(k).resize((k.shape[1] * Z, k.shape[0] * Z), Image.NEAREST)
                ox = 4 + i * P
                oy = y
                zy = oy + 38 * Z                             # taban cizgisi (capa + 15)
                px, py = ox + 26 * Z, zy - 15 * Z
                sh.alpha_composite(g, (px - int(cp[0]) * Z, py - int(cp[1]) * Z))
                for xx in range(P - 4):
                    if ox + xx < sh.width:
                        sh.putpixel((ox + xx, zy), (0, 255, 255, 255))
                for yy in range(-4, 5):
                    sh.putpixel((px, py + yy), (255, 0, 80, 255))
            y += P
    sh = sh.crop((0, 0, sh.width, y + 4))
    sh.save(dosya)
    print("kontak yazildi:", dosya, sh.size)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        kontak(sys.argv[2])
    else:
        yaz()
