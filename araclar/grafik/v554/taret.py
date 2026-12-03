"""v5.54: kullanicinin taret sayfalari oyuna kazinir.

Kaynak (siyah zemin, yazisiz):
  kaynak/taretler_set_c.png  1536x1024   ANA KAYNAK, normal taret + lazer taret (+ alt satir kale bataryasi, kullanilmaz)
      satir 1 normal bekleme 3 | 2 nisan (duzden dik yukari) 8 | 3 ates / tepme 4 | 4 yikim 6
      satir 5 lazer bekleme 3  | 6 sarj 7 | 7 ates 3 | 8 yikim 6
  kaynak/arka_topcu.png      1536x330    arka plan topcusu (buyuk kale bataryasi)
      satir 1 bekleme 4 | 2 ates / tepme 6 | 3 yikim 6

Yontem (v5.54 asker.py / v543 ile ayni): siyah anahtar maskesi, alan ortalamali kucultme (5x5 alt piksel
kaydirma ile en keskin izgara), set basina palet, taban capasi. Cikti: assets/v554/taret/<ad>.png + capalar.json
(Sprites.TARET_DIR; capa = oyundaki varlik kokune gore sprite orijini) + meta.json (namlu / pivot olculeri).

Adlar:
  taret_bekle_0..2   taret_nisan_0..7 (duz ... dik yukari)   taret_ates_0..3 (yatay ates + tepme)
  taret_enkaz        yikim satirinin son karesi: duman ve alev SILINIR (yalniz molozun alt kismi kalir;
                     patlamayi oyunun fx_bpat'i, dumani fx_duman / Parcacik cizer)
  lzr_bekle_0..2  lzr_sarj_0..6  lzr_ates_0..2   KAFA (kapsul; dondurulur) | lzr_taban (sabit ayak + sabit gorunum)
  lzr_enkaz          lazer molozu (duman silinir)
  topcu_bekle_0..3   topcu_ates_0..5   topcu_olum_0..5  (yikim karelerinde alev + duman cizili KALIR: oyun yalniz
                     basta tek buyuk patlama ekler, fx_duman yok)

Normal taret: capa = taban alt orta noktasi (ayak y + 15 = varlik kokunun 15 px asagisi, yere_otur(15) ile ayni).
Lazer: kafa capasi = kapsul merkezi (donme noktasi), taban capasi = taban alt orta (yere_otur(0)).
Topcu: capa = kale tabani alt orta.

    python3 taret.py                 # PNG'leri + capalar.json + meta.json yazar, olculeri yazdirir
    python3 taret.py --kontak DOSYA  # oyun karesi kontak sayfasi (namlu / pivot isaretli)
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

AD = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AD, "..", "v542"))
sys.path.insert(0, AD)
import ortak  # noqa: E402
from asker import kucult_en_keskin, kirp  # noqa: E402

KOK = os.path.abspath(os.path.join(AD, "..", "..", ".."))
KAY = os.path.join(AD, "kaynak")
CIKTI = os.path.join(KOK, "assets/v554/taret")

TARET_OLCEK = 0.30      # normal taret: taban ~26 px, namlu dahil ~37 px
LAZER_OLCEK = 0.62      # lazer taret: kapsul ~56 px (mermi yuksekligi eski tasarima yakin)
TOPCU_OLCEK = 0.60      # arka plan kalesi: ~115 px
ESIK = 10


def maske(a):
    m = a.max(2) > ESIK
    return ndimage.binary_opening(m, structure=np.ones((2, 2)))


def parcalar(a, m, min_alan=300):
    lab, n = ndimage.label(ndimage.binary_dilation(m, iterations=4), structure=np.ones((3, 3)))
    out = []
    for i, sl in enumerate(ndimage.find_objects(lab), 1):
        if int((m & (lab == i)).sum()) >= min_alan:
            y0, y1, x0, x1 = max(0, sl[0].start - 4), sl[0].stop + 4, max(0, sl[1].start - 4), sl[1].stop + 4
            mm = (m & (lab == i))[y0:y1, x0:x1]
            out.append([a[y0:y1, x0:x1].copy(), ndimage.binary_fill_holes(mm), x0, y0, sl[0].stop])
    return out


def set_c():
    """9 satir (8 + kale bataryasi): [[rgb, maske, x0, y0], ...] soldan saga."""
    a = np.array(Image.open(os.path.join(KAY, "taretler_set_c.png")).convert("RGB")).astype(np.float64)
    p = parcalar(a, maske(a))
    assert len(p) == 46, len(p)
    sinir = [150, 250, 355, 460, 556, 645, 735, 880, 5000]
    sat = [[] for _ in sinir]
    for c in p:
        for r, b in enumerate(sinir):
            if c[4] < b:
                sat[r].append(c)
                break
    sat = [sorted(s, key=lambda t: t[2]) for s in sat]
    assert [len(s) for s in sat] == [3, 8, 4, 6, 3, 7, 3, 6, 6], [len(s) for s in sat]
    return sat


def arka_topcu():
    a = np.array(Image.open(os.path.join(KAY, "arka_topcu.png")).convert("RGB")).astype(np.float64)
    m = maske(a)
    sat = []
    for y0, y1 in [(0, 108), (108, 205), (205, a.shape[0])]:
        mb = np.zeros_like(m)
        mb[y0:y1] = m[y0:y1]
        sat.append(sorted(parcalar(a, mb), key=lambda t: t[2]))
    assert [len(s) for s in sat] == [4, 6, 6], [len(s) for s in sat]
    return sat


def alt_x(m, son=6):
    """Taban: alt `son` satirin sol ucu ve sagi (kaynak px)."""
    ys, xs = np.nonzero(m)
    bm = ys >= ys.max() - son + 1
    return float(xs[bm].min()), float(xs[bm].max())


def kare_yap(hucre, olcek, capa_src):
    rgb, m, _, _ = hucre[:4]
    k, cp = kucult_en_keskin(rgb, m, capa_src, olcek)
    return k, cp


def namlu_src(m, bas_x):
    """En sag (namlu) ucu: en sag 3 sutunun orta satiri (kaynak px, hucre ici)."""
    ys, xs = np.nonzero(m)
    xr = xs.max()
    return float(xr), float(np.median(ys[xs >= xr - 2]))


def tara_taban_genislik(satir0):
    return float(np.mean([alt_x(h[1])[1] - alt_x(h[1])[0] for h in satir0]))


def moloz_kirp(h, oran):
    """Yikim son karesi: duman ve alev silinir; maskenin altindan `oran` kadari (moloz yigini) kalir."""
    rgb, m, x0, y0 = h[:4]
    m = m.copy()
    ys, xs = np.nonzero(m)
    h_ = ys.max() - ys.min() + 1
    m[: int(ys.max() - oran * h_)] = False
    lab, n = ndimage.label(m, structure=np.ones((3, 3)))
    if n > 1:
        alan = ndimage.sum(m, lab, range(1, n + 1))
        for i, al in enumerate(alan, 1):
            if al < 0.05 * alan.max():
                m[lab == i] = False
    return [rgb, m, x0, y0]


def merkez_x(m):
    ys, xs = np.nonzero(m)
    return (xs.min() + xs.max()) / 2.0


def uret():
    sat = set_c()
    meta = {}
    cikti = {}      # ad -> (RGBA kare, capa)
    gruplar = {}    # palet grubu -> [adlar]

    def ekle(ad, k, cp, grup):
        cikti[ad] = [k, cp]
        gruplar.setdefault(grup, []).append(ad)

    # ------------------------------------------------------------------ normal taret
    W = tara_taban_genislik(sat[0])
    kareler = []
    for r, ad, n in [(0, "taret_bekle_%d", 3), (1, "taret_nisan_%d", 8), (2, "taret_ates_%d", 4)]:
        for i in range(n):
            h = sat[r][i]
            sol, _ = alt_x(h[1])
            cx = sol + W / 2.0
            by = float(np.nonzero(h[1].any(1))[0].max() + 1)
            k, cp = kare_yap(h, TARET_OLCEK, (cx, by))
            ekle(ad % i, k, (cp[0], cp[1] - 15), "taret")
            kareler.append((r, i, h, cx, by))
    h = moloz_kirp(sat[3][5], 0.42)
    cx = merkez_x(h[1])
    by = float(np.nonzero(h[1].any(1))[0].max() + 1)
    k, cp = kare_yap(h, TARET_OLCEK, (cx, by))
    ekle("taret_enkaz", k, (cp[0], cp[1] - 15), "taret")
    # namlu ve pivot (tabana gore, kaynak px): pivot = (dik poz namlu x, yatay poz namlu y)
    # namlu ucu: pivot = (dik poz namlu ucu x'i, yatay poz namlu ucu y'si); her pozda pivottan en uzak piksel (taban haric)
    def ust_x(m, cx):
        ys, xs = np.nonzero(m)
        return float(np.median(xs[ys <= ys.min() + 2])) - cx

    poz = {}
    for r, i, h, cx, by in kareler:
        if r == 1:
            poz[i] = (h, cx, by)
    h7, cx7, by7 = poz[7]
    h0_, cx0_, by0_ = poz[0]
    piv = (ust_x(h7[1], cx7), namlu_src(h0_[1], 0)[1] - by0_)
    tip = {}
    for i, (h, cx, by) in poz.items():
        ys, xs = np.nonzero(h[1])
        d = np.hypot(xs - cx - piv[0], ys - by - piv[1])
        d[ys > by - 14] = -1
        j = int(np.argmax(d))
        # en uzak piksellerin (>= d.max() - 1.5) agirlik merkezi
        k = d >= d[j] - 1.5
        tip[i] = (float(xs[k].mean()) - cx, float(ys[k].mean()) - by)
    nisan = []
    for i in range(8):
        dx, dy = tip[i][0] - piv[0], tip[i][1] - piv[1]
        nisan.append({"aci": round(float(np.degrees(np.arctan2(-dy, dx))), 1), "boy": round(float(np.hypot(dx, dy) * TARET_OLCEK), 1),
                      "namlu": [round(tip[i][0] * TARET_OLCEK, 1), round(15 + tip[i][1] * TARET_OLCEK, 1)]})
    ates = []
    for i in range(4):
        h = sat[2][i]
        cx = alt_x(h[1])[0] + W / 2.0
        by = float(np.nonzero(h[1].any(1))[0].max() + 1)
        tx, ty = namlu_src(h[1], 0)
        ates.append([round((tx - cx) * TARET_OLCEK, 1), round(15 + (ty - by) * TARET_OLCEK, 1)])
    meta["taret"] = {"nisan": nisan, "ates_namlu": ates,
                     "pivot": [round(piv[0] * TARET_OLCEK, 1), round(15 + piv[1] * TARET_OLCEK, 1)]}

    # ------------------------------------------------------------------ lazer taret
    # kafa: kapsul (kaynak karesinin ust kismi); taban: ayak + dayanak (sabit). Kesim: bekleme_0'da kapsul alti
    # (satir sayisi birden cok dusen yer), tum karelerde dipten ayni uzaklik.
    h0 = sat[4][0]
    ys, xs = np.nonzero(h0[1])
    top, bot = ys.min(), ys.max() + 1
    say = h0[1].sum(1).astype(float)
    mx = say.max()
    cut = None
    for y in range(int(top + 0.55 * (bot - top)), int(bot)):
        if say[y] < 0.62 * mx:
            cut = y
            break
    cut_alt = bot - cut                         # dipten kesime uzaklik (kaynak px)
    Wl = tara_taban_genislik(sat[4])

    def kafa_kes(h):
        rgb, m, x0, y0 = h[:4]
        b = np.nonzero(m.any(1))[0].max() + 1
        k = int(b - cut_alt)
        mk = m.copy()
        mk[k:] = False
        mt = m.copy()
        mt[:k] = False
        return mk, mt, k

    # kapsul merkezi (donme noktasi): bekleme_0 kafa kutusunun merkezi
    mk0, mt0, k0 = kafa_kes(h0)
    yk, xk = np.nonzero(mk0)
    pvx, pvy = (xk.min() + xk.max()) / 2.0, (yk.min() + yk.max()) / 2.0
    # mercek merkezi: bekleme_0 koyu kirmizi pikseller
    rgb0 = h0[0]
    kir = mk0 & (rgb0[:, :, 0] > 170) & (rgb0[:, :, 1] < 100) & (rgb0[:, :, 2] < 100)
    ly, lx = np.nonzero(kir)
    mercek = (float(lx.mean()), float(ly.mean()))
    for r, ad, n in [(4, "lzr_bekle_%d", 3), (5, "lzr_sarj_%d", 7), (6, "lzr_ates_%d", 3)]:
        for i in range(n):
            h = sat[r][i]
            mk, _, k = kafa_kes(h)
            sol, sag = alt_x(h[1])
            cxf = sol + Wl / 2.0
            # kafa karesi kendi basina olculur: pivot = kare ici (cx, kafa orta y) bekleme_0 ile ayni goreli konum
            by = np.nonzero(h[1].any(1))[0].max() + 1
            px = cxf + (pvx - (alt_x(h0[1])[0] + Wl / 2.0))
            py = (by - (np.nonzero(h0[1].any(1))[0].max() + 1)) + pvy
            hh = [h[0], mk, h[2], h[3]]
            kk, cp = kare_yap(hh, LAZER_OLCEK, (px, py))
            ekle(ad % i, kk, cp, "lazer")
    # taban: bekleme_0'in alt kismi, capa = alt orta
    _, mt, k = kafa_kes(h0)
    sol, _ = alt_x(h0[1])
    cxt = sol + Wl / 2.0
    bt = float(np.nonzero(h0[1].any(1))[0].max() + 1)
    kk, cp = kare_yap([h0[0], mt, h0[2], h0[3]], LAZER_OLCEK, (cxt, bt))
    ekle("lzr_taban", kk, cp, "lazer")
    h = moloz_kirp(sat[7][5], 0.42)
    cx = merkez_x(h[1])
    by = float(np.nonzero(h[1].any(1))[0].max() + 1)
    kk, cp = kare_yap(h, LAZER_OLCEK, (cx, by))
    ekle("lzr_enkaz", kk, cp, "lazer")
    # olculer (cikis px, pivot'a gore): mercek merkezi, namlu (mercek on kenari), pivot yuksekligi
    ey = np.nonzero(mk0.any(1))[0]
    ns = namlu_src(mk0, 0)
    meta["lazer"] = {
        "pivot_yuk": round(float((bt - pvy) * LAZER_OLCEK), 1),
        "mercek": [round((mercek[0] - pvx) * LAZER_OLCEK, 1), round((mercek[1] - pvy) * LAZER_OLCEK, 1)],
        "namlu": [round((ns[0] - pvx) * LAZER_OLCEK, 1), round((ns[1] - pvy) * LAZER_OLCEK, 1)],
        "kafa_yari": [round(float((xk.max() - xk.min() + 1) / 2.0 * LAZER_OLCEK), 1), round(float((yk.max() - yk.min() + 1) / 2.0 * LAZER_OLCEK), 1)],
        "kafa_boy_px": [int(round((xk.max() - xk.min() + 1) * LAZER_OLCEK)), int(round((yk.max() - yk.min() + 1) * LAZER_OLCEK))],
        "toplam_yuk": round(float((bot - top) * LAZER_OLCEK), 1),
        "taban_genislik": round(float(Wl * LAZER_OLCEK), 1),
    }

    # ------------------------------------------------------------------ arka plan topcusu
    ts = arka_topcu()
    Wt = tara_taban_genislik(ts[0])
    tates = []
    for r, ad, n in [(0, "topcu_bekle_%d", 4), (1, "topcu_ates_%d", 6), (2, "topcu_olum_%d", 6)]:
        for i in range(n):
            h = ts[r][i]
            sol, _ = alt_x(h[1])
            cx = sol + Wt / 2.0
            by = float(np.nonzero(h[1].any(1))[0].max() + 1)
            k, cp = kare_yap(h, TOPCU_OLCEK, (cx, by))
            ekle(ad % i, k, cp, "topcu")
            tx, ty = namlu_src(h[1], 0)
            if r < 2:
                tates.append([ad % i, round((tx - cx) * TOPCU_OLCEK, 1), round((ty - by) * TOPCU_OLCEK, 1)])
    meta["topcu"] = {"namlu": tates, "taban_genislik": round(float(Wt * TOPCU_OLCEK), 1)}

    # ------------------------------------------------------------------ palet + yaz
    os.makedirs(CIKTI, exist_ok=True)
    capalar = {}
    for grup, adlar in gruplar.items():
        pal = ortak.palet_yap([cikti[a][0] for a in adlar], 64 if grup == "topcu" else 56)
        for a in adlar:
            k, cp = cikti[a]
            kk, cc = kirp(ortak.palete_oturt(k.copy(), pal), cp)
            cikti[a] = [kk, cc]
    for a, (k, cp) in cikti.items():
        Image.fromarray(k).save(os.path.join(CIKTI, a + ".png"))
        capalar[a] = [int(cp[0]), int(cp[1])]
    json.dump(capalar, open(os.path.join(CIKTI, "capalar.json"), "w"), indent=1, sort_keys=True)
    json.dump(meta, open(os.path.join(CIKTI, "meta.json"), "w"), indent=1)
    return cikti, meta


def kontak(dosya):
    cikti, meta = uret()
    Z = 3
    bg = (58, 58, 64, 255)
    satirlar = [
        ["taret_bekle_%d" % i for i in range(3)] + ["taret_ates_%d" % i for i in range(4)] + ["taret_enkaz"],
        ["taret_nisan_%d" % i for i in range(8)],
        ["lzr_bekle_%d" % i for i in range(3)] + ["lzr_ates_%d" % i for i in range(3)] + ["lzr_taban", "lzr_enkaz"],
        ["lzr_sarj_%d" % i for i in range(7)],
        ["topcu_bekle_%d" % i for i in range(4)] + ["topcu_ates_%d" % i for i in range(3)],
        ["topcu_ates_%d" % i for i in range(3, 6)] + ["topcu_olum_%d" % i for i in range(3)],
        ["topcu_olum_%d" % i for i in range(3, 6)],
    ]
    P = 70 * Z
    PH = 70 * Z
    sh = Image.new("RGBA", (8 * P + 8, len(satirlar) * PH + 8), bg)
    for r, adlar in enumerate(satirlar):
        topcu_sat = adlar[0].startswith("topcu")
        pw = int(P * (1.8 if topcu_sat else 1.0))
        for i, ad in enumerate(adlar):
            k, cp = cikti[ad]
            g = Image.fromarray(k).resize((k.shape[1] * Z, k.shape[0] * Z), Image.NEAREST)
            ox = 4 + i * (pw if topcu_sat else P)
            oy = 4 + r * PH
            kx, ky = ox + (pw if topcu_sat else P) // 2, oy + PH - 12 * Z
            sh.paste(g, (kx - int(cp[0]) * Z, ky - int(cp[1]) * Z), g)
            for xx in range(-20, 21):
                if 0 <= kx + xx < sh.width:
                    sh.putpixel((kx + xx, ky), (0, 255, 255, 255))
    sh = sh.convert("RGB")
    sh.save(dosya)
    print("kontak yazildi:", dosya, sh.size)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        kontak(sys.argv[2])
    else:
        c, meta = uret()
        print(json.dumps(meta, indent=1))
        for a, (k, cp) in sorted(c.items()):
            print(a, k.shape[1], "x", k.shape[0], "capa", cp)
