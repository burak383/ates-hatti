"""v5.43: kullanicinin birlesik sayfasi (kaynak/kizil_sicrayan_v4.png, 2172x724, siyah zemin, yazisiz) oyuna kazinir.
  satir 1  KIZIL MUHAFIZ ates + olum 10 kare -> km_olum_0..9 (+ km_sendele_0..2)
  satir 2  SICRAYAN bekleme 6                -> sicrayan_bekle_0..5
  satir 3  comel-sicra-hava-in 8             -> sicrayan_ziplama_0..7 (0 dik, 1 comelme, 2 kalkis, 3 yukselis,
                                                4 tepe, 5 dusus, 6 inis (toz), 7 toparlanma)
  satir 4  isirik 6                          -> sicrayan_isir_0..5
  satir 5  olum (yesil sivi + duman) 9       -> sicrayan_olum_0..8 (+ _s: isik hassasiyeti icin kisik surum)
Sicrayan kaynakta one / saga bakar; oyunda sola bakinca ayna alinir (kod_attr 0x40). Eski sicrayan_dur_0..3 /
sicrayan_zipla atlasta kalir (yaratik.gd'de ESKI_SICRAYAN = true ile geri acilir). Eski km_olum / km_sendele
kareleri karakter_uret.py'de (v5.41) kalir.

  satirlar (kaynak/asker_yuru_kos_bomba.png, 2172x724): ASKER (mor + gorsel miğferli, haki) yuru 8 / kos 8 / bomba atma 6
    -> <set>_yuru_0..7, <set>_kosu_0..7, <set>_bomba_0..5 (set: c k m o t u x z; c paletine oturtulur, digerlerine
    v5.39 kullanici_sayfa.py'deki c -> set renk esleme). Bomba karesi 3'te el bombasi elden cikar: sprite'taki ucan
    bomba (ve hiz cizgileri) SILINIR, oyundaki gercek bomba o karede dogar (bombaci.gd). Eski <set>_kos_0..32 ve atlas
    kareleri yerinde kalir (dusman.gd'de ESKI_ASKER = true ile geri acilir). Olcek: yuru_0 boyu = c_ates_0 boyu (35 px),
    capa = govde merkezi x (miğfer x'i c_kos_0 ile ayni konumda) ve ortak zemin cizgisi - 15.

Yontem (v5.41 orumcek.py / v5.42 ortak.py): siyah zemine gore on plan maskesi (kucuk lekeler elenir), satir /
sutun bosluklardan; alan ortalamasi ile kucultme (yalniz on plan renkleri, yari saydam kenar yok; 5x5 faz aramasiyla
en keskin izgara); sonra palete oturtma. Sicrayan: tek olcek (bekleme genisligi 32 px), capa = bas (turuncu) merkezi x;
yer kareleri taban cizgisine (capanin 16 px altinda, eski kareler gibi), havadaki kareler basin yerden yuksekligine
gore sabitlenir. Kizil: v5.41 karakter_uret.py ile ayni kanvas / capa / olcek (ayakta boy 47 px); palet = mevcut
km_* kareleri + sayfanin yeni renkleri.

    python3 v543.py                  # PNG'leri + capalar.json'u yazar
    python3 v543.py --kontak DIZIN   # kaynak <-> oyun karesi kontak sayfalari
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

AD = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AD, "..", "v542"))
sys.path.insert(0, os.path.join(AD, "..", "v539"))
sys.path.insert(0, os.path.join(AD, "..", "v541"))
import ortak  # noqa: E402
import karakter_uret as ku  # noqa: E402

KOK = os.path.abspath(os.path.join(AD, "..", "..", ".."))
KAY = os.path.join(AD, "kaynak")
UST_DIR = os.path.join(KOK, "assets/v57/sprite")

S_GENISLIK = 32.0        # bekleme karesi genisligi (px): eski sicrayan_dur 31-35 px
S_ESIK = 10
S_PALET = 48
S_ZEMIN = 16.0           # capa: yer karelerinde yaratigin tabani capanin 16 px altinda
S_HAVA = {(2, 3), (2, 4), (2, 5)}     # havadaki kareler: basin yerden yuksekligine gore; oteki hepsi taban cizgisine
SA = np.array(Image.open(os.path.join(KAY, "kizil_sicrayan_v4.png")).convert("RGB")).astype(np.float64)
SM = ortak.maske_yap(SA, esik=S_ESIK, min_alan=30)
# satir 0 Kizil Muhafiz (10), 1 bekleme (6), 2 comel-sicra-in (8), 3 isirik (6), 4 olum (9)
SSAT = ortak.dilimle(SM, [[1] * 10, [1] * 6, [1] * 8, [1] * 6, [1] * 9], bosluk_s=4)
S_OLCEK = S_GENISLIK / float(np.mean([SSAT[1][2][i][1] - SSAT[1][2][i][0] + 1 for i in range(6)]))
S_ADLAR = {1: "sicrayan_bekle_%d", 2: "sicrayan_ziplama_%d", 3: "sicrayan_isir_%d", 4: "sicrayan_olum_%d"}


def hucre(sat, i):
    a, b, h = SSAT[sat]
    c0, c1 = h[i]
    return a, b, c0, c1


def bas_merkez(rgb, m):
    """Turuncu basin agirlik merkezi (x, y); turuncu yoksa (olum kareleri) maske merkezi."""
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    t = m & (r > 150) & (r - b > 80) & (g > 70) & (g < 200) & (r > g + 30)
    if t.sum() < 40:
        t = m
    ys, xs = np.nonzero(t)
    return float(xs.mean()), float(ys.mean())


def kirp(a, capa):
    op = a[:, :, 3] > 0
    ys = np.where(op.any(1))[0]
    xs = np.where(op.any(0))[0]
    return a[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1].copy(), (capa[0] - xs[0], capa[1] - ys[0])


def hucre_kes(sat, i, pay=6):
    a, b, c0, c1 = hucre(sat, i)
    y0, y1, x0, x1 = a - pay, b + pay + 1, max(0, c0 - pay), c1 + pay + 1
    rgb = SA[y0:y1, x0:x1]
    m = SM[y0:y1, x0:x1].copy()
    m[:, :c0 - x0] = False
    m[:, c1 - x0 + 1:] = False
    m[:a - y0] = False                 # komsu satirlar yakin (5 px): yalniz kendi satirinin piksellerini al
    m[b - y0 + 1:] = False
    return rgb, ndimage.binary_fill_holes(m)


def s_hazirla():
    ham = {}
    for sat in range(1, 5):
        for i in range(len(SSAT[sat][2])):
            rgb, m = hucre_kes(sat, i)
            hx, hy = bas_merkez(rgb, m)
            alt = float(np.nonzero(m.any(1))[0].max() + 1)
            ham[(sat, i)] = (rgb, m, hx, hy, alt)
    ref = float(np.mean([ham[(1, i)][4] - ham[(1, i)][3] for i in range(6)]))   # bas merkezi -> taban (bekleme)
    out = {}
    for (sat, i), (rgb, m, hx, hy, alt) in ham.items():
        ay = (hy + ref if (sat, i) in S_HAVA else alt) - S_ZEMIN / S_OLCEK
        en, es = None, -1
        for dx in np.linspace(-0.5 / S_OLCEK, 0.5 / S_OLCEK, 5):
            for dy in np.linspace(-0.5 / S_OLCEK, 0.5 / S_OLCEK, 5):
                k, cp = ortak.kucult(rgb, m, (hx + dx, ay + dy), S_OLCEK)
                sk = ortak.keskinlik(k)
                if sk > es:
                    en, es = (k, cp), sk
        out[(sat, i)] = en
    pal = s_palet([k for k, _ in out.values()])
    return {key: kirp(ortak.palete_oturt(k, pal), cp) for key, (k, cp) in out.items()}, pal


def s_palet(kareler):
    """Medyan kesme (S_PALET renk) + az pikselli ama onemli renk kumeleri (mavi agiz / goz, gri duman, toz) icin
    ayri kume paletleri: yalniz medyan kesmede bu renkler yesil / turuncuya erirdi."""
    px = np.concatenate([k[k[:, :, 3] > 0][:, :3] for k in kareler], 0).astype(int)
    r, g, b = px[:, 0], px[:, 1], px[:, 2]
    kumeler = [(b > r + 40) & (b > g - 10),                                  # mavi (agiz, goz)
               (np.abs(r - g) < 14) & (np.abs(g - b) < 14) & (r > 70),       # gri / beyaz (duman, dis)
               (r > g) & (g > b) & (r < 210) & (r - b < 70) & (r > 90)]      # toz / kum
    tum = [ortak.palet_yap(kareler, S_PALET)]
    for kume, n in zip(kumeler, (4, 4, 3)):
        if kume.sum() > 30:
            fr = np.zeros((int(kume.sum()), 1, 4), np.uint8)
            fr[:, 0, :3] = px[kume]
            fr[:, 0, 3] = 255
            tum.append(ortak.palet_yap([fr], n))
    return [c for p in tum for c in p]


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


def s_yaz(capalar, sonuc, pal):
    for (sat, i), (k, cp) in sonuc.items():
        ad = S_ADLAR[sat] % i
        Image.fromarray(k).save(os.path.join(UST_DIR, ad + ".png"))
        capalar[ad] = [int(cp[0]), int(cp[1])]
        if sat == 4:
            Image.fromarray(yumusat(k, pal)).save(os.path.join(UST_DIR, ad + "_s.png"))
            capalar[ad + "_s"] = [int(cp[0]), int(cp[1])]


# ================================================================ KIZIL MUHAFIZ ========
KZ_BOY = 47.0
KZ_EK_RENK = 12          # sayfanin yeni renkleri (duman, toz, namlu parlamasi): mevcut paletin ustune
KZ_SENDELE = (0, 1, 2)   # km_sendele_0 (toparlanma) <- 0 durus, _1 (vurulma) <- 1 parlama, _2 (sarsilma) <- 2 geri savrulma
KZ_TEMEL = 0


def kz_kareler():
    hc = [hucre_kes(0, i, 4) for i in range(10)]
    rgb0, m0 = hc[0]
    h0 = float(np.ptp(np.where(m0.any(1))[0]) + 1)
    olcek = KZ_BOY / h0
    ys0, xs0 = np.where(m0)
    alt0, cy0 = ys0.max() + 1.0, ys0.mean()
    kv = {}
    for idx, (rgb, m) in enumerate(hc):
        ys, xs = np.where(m)
        if idx <= 1:
            alt, cx = ys.max() + 1.0, ku.govde_x(m)
        elif idx <= 3:
            alt, cx = ys.mean() + (alt0 - cy0), float(np.median(xs)) if idx > 1 else ku.govde_x(m)
        else:
            alt, cx = ys.max() + 1.0, float(np.median(xs))
        kv[idx] = ku.kare_hazirla(rgb, m, olcek, alt=alt, cx=cx)
    return kv, olcek


def kz_palet(kv):
    """Mevcut km_* kareleri (olum / sendele disi) + yeni karelerin ek renkleri."""
    global KZ_TEMEL
    mevcut = set()
    for f in os.listdir(UST_DIR):
        if f.startswith("km_") and f.endswith(".png") and "olum" not in f and "sendele" not in f:
            a = np.array(Image.open(os.path.join(UST_DIR, f)).convert("RGBA"))
            for c in a[a[:, :, 3] > 0][:, :3]:
                mevcut.add(tuple(int(v) for v in c))
    base = np.array(sorted(mevcut), np.float64)
    KZ_TEMEL = len(base)
    ek = ortak.palet_yap(list(kv.values()), 24)
    yeni = [c for c in ek if np.min((((base - np.array(c)) ** 2) * np.array([2, 4, 3])).sum(1)) > 900][:KZ_EK_RENK]
    return np.concatenate([base, np.array(yeni, np.float64).reshape(-1, 3)], 0)


def kz_yaz(capalar):
    kv, olcek = kz_kareler()
    pal = kz_palet(kv)
    cikti = {}
    for i in range(10):
        k = ku.palete_oturt(kv[i], pal)
        y0, y1, x0, x1 = ku.sinirlar(k)
        cikti["km_olum_%d" % i] = (k[y0:y1, x0:x1].copy(), (ku.AX - x0, (ku.FEET - 18) - y0))
    for j, i in enumerate(KZ_SENDELE):
        a, cp = cikti["km_olum_%d" % i]
        cikti["km_sendele_%d" % j] = (a.copy(), cp)
    for ad, (a, (ox, oy)) in cikti.items():
        Image.fromarray(a).save(os.path.join(UST_DIR, ad + ".png"))
        capalar[ad] = [int(ox), int(oy)]
    print("kizil: olcek %.4f, palet %d renk (ek %d)" % (olcek, len(pal), len(pal) - KZ_TEMEL))


# =================================================================== ASKER ============
ASK_DOSYA = "asker_yuru_kos_bomba.png"
ASK_BOY = 35.0
ASK_AD = ("yuru", "kosu", "bomba")


def asker_hucreler():
    """3 satir: [(rgb, maske, x0, y0), ...]; ucan bomba / hiz cizgileri (satir 3'te gövdeden ayri kucuk leke) silinir."""
    a = np.array(Image.open(os.path.join(KAY, ASK_DOSYA)).convert("RGB")).astype(np.float64)
    m = a.max(2) > 10
    m = ndimage.binary_opening(m, structure=np.ones((2, 2)))
    lab, n = ndimage.label(ndimage.binary_dilation(m, iterations=3), structure=np.ones((3, 3)))
    parcalar = []
    for i, sl in enumerate(ndimage.find_objects(lab), 1):
        ar = int((m & (lab == i)).sum())
        if ar >= 3000:
            parcalar.append(((sl[0].start + sl[0].stop) / 2.0, (sl[1].start + sl[1].stop) / 2.0, i, sl))
    assert len(parcalar) == 22, len(parcalar)
    satirlar = [[], [], []]
    for cy, cx, i, sl in parcalar:
        satirlar[0 if cy < 235 else (1 if cy < 480 else 2)].append((cx, i, sl))
    assert [len(r) for r in satirlar] == [8, 8, 6], [len(r) for r in satirlar]
    cikti = []
    for r in satirlar:
        r.sort()
        kareler = []
        for cx, i, sl in r:
            y0, y1, x0, x1 = max(0, sl[0].start - 4), sl[0].stop + 4, max(0, sl[1].start - 4), sl[1].stop + 4
            mm = (m & (lab == i))[y0:y1, x0:x1]
            kareler.append((a[y0:y1, x0:x1], ndimage.binary_fill_holes(mm), x0, y0))
        cikti.append(kareler)
    return cikti


def mifer_x(m, oran=0.22):
    ys, xs = np.nonzero(m)
    ust = ys.min() + oran * (ys.max() - ys.min())
    return float(np.median(xs[ys <= ust]))


def asker_kareler():
    import kullanici_sayfa as ks
    sat = asker_hucreler()
    yuru0 = sat[0][0][1]
    h0 = float(np.ptp(np.where(yuru0.any(1))[0]) + 1)
    olcek = ASK_BOY / h0
    # c_kos_0'in miğfer x'i capaya gore (cikis px): bu konum kaynakta capa x'i belirler
    ref = np.array(Image.open(os.path.join(UST_DIR, "c_kos_0.png")).convert("RGBA"))
    ys, xs = np.nonzero(ref[:, :, 3] > 0)
    ust = ys.min() + 0.22 * (ys.max() - ys.min())
    d_cik = float(np.median(xs[ys <= ust])) - json.load(open(os.path.join(UST_DIR, "capalar.json")))["c_kos_0"][0]
    ham = {}
    for r, kareler in enumerate(sat):
        alt = [np.nonzero(m.any(1))[0].max() + 1 + y0 for rgb, m, x0, y0 in kareler]
        zemin = float(np.median(sorted(alt)[-5:]))
        for i, (rgb, m, x0, y0) in enumerate(kareler):
            ax = mifer_x(m) - d_cik / olcek
            ay = zemin - y0
            en, es = None, -1
            for dx in np.linspace(-0.5 / olcek, 0.5 / olcek, 5):
                k, cp = ks.kucult(rgb, m, (ax + dx, ay), olcek)
                sk = ks.keskinlik(k)
                if sk > es:
                    en, es = (k, cp), sk
            k, cp = en
            ham[(r, i)] = (k, (cp[0], cp[1] - 15))
    return ham, olcek, ks


def asker_yaz(capalar):
    ham, olcek, ks = asker_kareler()
    pal = ks.c_paleti()
    for (r, i), (k, cp) in ham.items():
        ham[(r, i)] = ks.kirp(ks.palete_oturt(k, pal), cp)
    for sd in ks.SETLER:
        es = None if sd == "c" else ks.set_esleme(sd, pal)
        for (r, i), (k, cp) in ham.items():
            kk = k if es is None else ks.esle(k, es)
            ks.yaz_png("%s_%s_%d" % (sd, ASK_AD[r], i), kk, cp, capalar)
    print("asker: olcek %.4f, kareler %d x 8 set" % (olcek, len(ham)))
    return ham


def yaz():
    capalar = json.load(open(os.path.join(UST_DIR, "capalar.json")))
    sonuc, pal = s_hazirla()
    s_yaz(capalar, sonuc, pal)
    kz_yaz(capalar)
    asker_yaz(capalar)
    json.dump(capalar, open(os.path.join(UST_DIR, "capalar.json"), "w"), indent=1, sort_keys=True)
    print("yazildi")


def kontak(dizin):
    os.makedirs(dizin, exist_ok=True)
    Z = 5
    bg = (58, 58, 64, 255)
    sonuc, pal = s_hazirla()
    for sat, ad in ((1, "bekle"), (2, "ziplama"), (3, "isir"), (4, "olum")):
        kareler = [sonuc[(sat, i)] for i in range(len(SSAT[sat][2]))]
        hw = max(k.shape[1] for k, _ in kareler)
        hh = max(k.shape[0] for k, _ in kareler)
        cw, ch = (hw + 6) * Z, (hh + 6) * Z
        sh = Image.new("RGBA", (cw * 4, ch * 2 * ((len(kareler) + 3) // 4)), bg)
        for i, (k, cp) in enumerate(kareler):
            r, c = divmod(i, 4)
            a, b, c0, c1 = hucre(sat, i)
            src = Image.fromarray(SA[a - 6:b + 7, c0 - 6:c1 + 7].astype(np.uint8))
            sres = src.resize((max(1, int(src.width * S_OLCEK * Z)), max(1, int(src.height * S_OLCEK * Z))), Image.LANCZOS).convert("RGBA")
            sh.alpha_composite(sres, (c * cw + 2, r * ch * 2 + 2))
            g = Image.fromarray(k).resize((k.shape[1] * Z, k.shape[0] * Z), Image.NEAREST)
            ox, oy = c * cw + 2, r * ch * 2 + ch + 2
            sh.alpha_composite(g, (ox, oy))
            px, py = ox + int(cp[0]) * Z, oy + int(cp[1]) * Z
            for d in range(-6, 7):
                for xx, yy in ((px + d, py), (px, py + d)):
                    if 0 <= xx < sh.width and 0 <= yy < sh.height:
                        sh.putpixel((xx, yy), (255, 0, 80, 255))
        sh.save(os.path.join(dizin, "kontak_sicrayan_%s.png" % ad))
    kv, olcek = kz_kareler()
    pl = kz_palet(kv)
    Z = 4
    sh = Image.new("RGBA", (5 * ku.CW * Z, 2 * ku.CH * Z), bg)
    for i in range(10):
        k = ku.palete_oturt(kv[i], pl)
        r, c = divmod(i, 5)
        sh.alpha_composite(Image.fromarray(k).resize((ku.CW * Z, ku.CH * Z), Image.NEAREST), (c * ku.CW * Z, r * ku.CH * Z))
        for xx in range(ku.CW * Z):
            sh.putpixel((c * ku.CW * Z + xx, r * ku.CH * Z + ku.FEET * Z), (0, 255, 255, 255))
    sh.save(os.path.join(dizin, "kontak_kizil_olum.png"))
    ham, olcek, ks = asker_kareler()
    pal = ks.c_paleti()
    sat = asker_hucreler()
    Z = 5
    for r, ad in enumerate(ASK_AD):
        n = len(sat[r])
        cw, ch = 64 * Z, 56 * Z
        sh = Image.new("RGBA", (cw * 4, ch * 2 * ((n + 3) // 4)), bg)
        for i in range(n):
            k, cp = ks.kirp(ks.palete_oturt(ham[(r, i)][0].copy(), pal), ham[(r, i)][1])
            rr, cc = divmod(i, 4)
            rgb, m, x0, y0 = sat[r][i]
            src = Image.fromarray(np.dstack([rgb, np.where(m, 255, 0)]).astype(np.uint8))
            sres = src.resize((max(1, int(src.width * olcek * Z)), max(1, int(src.height * olcek * Z))), Image.LANCZOS)
            sh.alpha_composite(sres, (cc * cw + 2, rr * ch * 2 + 2))
            g = Image.fromarray(k).resize((k.shape[1] * Z, k.shape[0] * Z), Image.NEAREST)
            ox, oy = cc * cw + 24 * Z - int(cp[0]) * Z, rr * ch * 2 + ch + 20 * Z - int(cp[1]) * Z
            sh.alpha_composite(g, (ox, oy))
            for xx in range(cw):
                sh.putpixel((cc * cw + xx, rr * ch * 2 + ch + 35 * Z), (0, 255, 255, 255))
            for yy in range(8):
                sh.putpixel((cc * cw + 24 * Z, rr * ch * 2 + ch + 20 * Z + yy - 4), (255, 0, 80, 255))
        sh.save(os.path.join(dizin, "kontak_asker_%s.png" % ad))
    print("kontak yazildi:", dizin)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        kontak(sys.argv[2])
    else:
        yaz()
