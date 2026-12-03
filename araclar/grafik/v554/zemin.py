#!/usr/bin/env python3
"""v5.54 zemin: kullanicinin cizdigi 3 ailelik zemin sayfasini (zemin_3aile.png) dilimler ve
tema atlaslarina uygular. Siyah arka plan anahtarlanir, parcalar oyun olcegine (16 px karo,
32 px levha) kuculur, yatay dikissiz seritler uretilir.

Cikti (assets/v554/zemin/<aile>/), aile = sanayi | organik | gemi:
  z{0-3}_{l,m0,m1,r}.png, k{0-3}_*.png  -> 16x16 zemin karolari ('#' ve '%')
  kopru_*.png, kaya_*.png                -> ince platform karolari ('=' ve '-')
  rampa_*.png                            -> yokus karolari (fizik cizgisiyle birebir, yeni levhadan turetilir)
  dolgu_1..4.png, serit_ust.png, nesne_*.png -> ham parcalar
  tiles_<tema>.png                       -> assets/<tema>/tiles.png'nin 256x256'ya tamamlanmis kopyasi:
                                            zemin / platform / yokus hucreleri yeni aileyle degismis
                                            + satir 12-15 "banka" (dolgu plaka varyantlari)
  banka.json                             -> banka yerlesimi (agirlik kadar tekrarli plaka listeleri)
Ton: her (aile, tema) icin dolgu parlakligi tema arka plani + eski zemin ortalamasina gore
karartilir, doygunluk AYAR[aile]["sat"] ile azaltilir (ton_ayari).
Varyasyon: oyun/dunya/dunya.gd _zemin_v554_uygula() dolgu karolarini banka plakalarindan, hucre
konumunun deterministik hash'iyle secer ('%' icin catlakli plakalar da var).
Oyuna baglama: Dunya.ZEMIN_V554 (bolum -> aile). Fizik (tiles.tres) degismez, yalniz doku.
Calistir: python3 araclar/grafik/v554/zemin.py   (repo kokunden)
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

KOK = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
KAYNAK = os.path.join(KOK, "araclar/grafik/v554/kaynak/zemin_3aile.png")
CIKTI = os.path.join(KOK, "assets/v554/zemin")
ESKI_ATLAS = os.path.join(KOK, "assets/demir/tiles.png")
ESKI_JSON = os.path.join(KOK, "assets/demir/tiles.json")

KARO = 16
LEVHA = 32           # 2 karo
PER = 108.0          # kaynak sayfada bir dolgu levhasinin kenari (px)
S = LEVHA / PER      # kaynak -> oyun olcegi (~0.296)
YUZEY = 6            # zemin cizgisi hucre tepesinden 6 px asagida (fizik_kurucu.YUZEY)
SLAB = 13            # ust levha yuksekligi (oyun px)
KOYU = 36            # siyah anahtar esigi (kanal maksimumu)

AILELER = {          # sayfadaki x araligi
    "sanayi": (0, 700),
    "organik": (700, 1450),
    "gemi": (1450, 2172),
}

sayfa = np.array(Image.open(KAYNAK).convert("RGB"))
M = sayfa.max(axis=2)
# arka plan: sayfa kosesine bagli koyu bilesen (parcalarin icindeki koyu bolgeler korunur)
_etiket, _ = ndimage.label(M <= KOYU)
ARKA = _etiket == _etiket[0, 0]
ALFA = (~ARKA).astype(np.uint8) * 255
RGBA = np.dstack([sayfa, ALFA])


def seritler(y0, y1, x0, x1, bosluk=2, eksen=0):
    """mask'in x (eksen=0) ya da y dogrultusundaki dolu araliklari"""
    dolu = (M[y0:y1, x0:x1] > 40)
    v = dolu.sum(axis=0 if eksen == 0 else 1) > 0
    out, s, g, e = [], None, 0, 0
    for i, b in enumerate(v):
        if b:
            if s is None:
                s = i
            g = 0
            e = i
        elif s is not None:
            g += 1
            if g > bosluk:
                out.append((s, e + 1))
                s = None
    if s is not None:
        out.append((s, e + 1))
    off = x0 if eksen == 0 else y0
    return [(a + off, b + off) for a, b in out]


def dikey_sinir(x0, x1, y0, y1):
    v = (M[y0:y1, x0:x1] > 40).sum(axis=1) > 0
    ys = np.where(v)[0]
    return y0 + int(ys.min()), y0 + int(ys.max()) + 1


def kirp(x0, y0, x1, y1):
    return RGBA[y0:y1, x0:x1].copy()


def kucult(a, w, h, opak=False, esik=128):
    """RGBA dizisini (w,h)'ye kucultur: premultiplied LANCZOS, alfa keskin (piksel sanati)"""
    im = Image.fromarray(a, "RGBA").convert("RGBa").resize((w, h), Image.LANCZOS).convert("RGBA")
    r = np.array(im)
    if opak:
        r[:, :, 3] = 255
    else:
        r[:, :, 3] = np.where(r[:, :, 3] >= esik, 255, 0)
    return r


def dikissiz(x0, x1, y0, y1, L_araligi, harman=4):
    """[x0,x1) araliginda, genisligi L olan ve iki ucu sorunsuz birlesen en iyi dilimi bulur.
    Dondurur: (L genisliginde dizi, s, L, hata). Basa, 'sonun devami' sutunlari harmanlanir;
    boylece sarma noktasi tam kesintisizdir."""
    rgb = sayfa[y0:y1].astype(float)
    en_iyi = None
    for L in L_araligi:
        for s in range(x0, x1 - L - harman + 1):
            a = rgb[:, s:s + harman]
            b = rgb[:, s + L:s + L + harman]
            hata = np.abs(a - b).mean()
            if en_iyi is None or hata < en_iyi[0]:
                en_iyi = (hata, s, L)
    hata, s, L = en_iyi
    d = RGBA[y0:y1, s:s + L].astype(float)
    dev = RGBA[y0:y1, s + L:s + L + harman].astype(float)
    for j in range(harman):
        w = (j + 0.5) / harman
        d[:, j] = dev[:, j] * (1 - w) + d[:, j] * w
    return d.astype(np.uint8), s, L, hata


def yapistir(hedef, par, x, y):
    """RGBA 'par'i hedefe (alfa kaplamasiyla) yazar; hedef parca disina tasmaz."""
    h, w = par.shape[:2]
    for yy in range(h):
        for xx in range(w):
            tx, ty = x + xx, y + yy
            if 0 <= tx < hedef.shape[1] and 0 <= ty < hedef.shape[0] and par[yy, xx, 3] > 0:
                hedef[ty, tx] = par[yy, xx]


def kaydet(a, yol):
    os.makedirs(os.path.dirname(yol), exist_ok=True)
    Image.fromarray(a, "RGBA").save(yol)



# ---------------------------------------------------------------------------------------
# aile parcalari (dilimleme)
# ---------------------------------------------------------------------------------------
# Aile ayari: hangi ust serit / dolgu levhasi hangi zemin takimi icin temel alinir.
#   z = '#' (toprak) takimi, k = '%' (metal) takimi; alt = degisim icin ikinci dolgu levhalari
AYAR = {
    "sanayi":  {"z": (2, 0), "k": (1, 2), "z_alt": 1, "k_alt": 3, "sat": 0.82, "kmax": 0.90},
    "organik": {"z": (2, 0), "k": (1, 3), "z_alt": 1, "k_alt": 0, "sat": 0.76, "kmax": 0.82},
    "gemi":    {"z": (2, 0), "k": (1, 2), "z_alt": 1, "k_alt": 3, "sat": 0.88, "kmax": 0.88},
}

# Hangi aile hangi tema atlasina uygulanir (oyun/dunya/dunya.gd ZEMIN_V554 ile tutarli).
HEDEF = {
    "sanayi": ["demir", "tren", "cekirdek"],
    "organik": ["karantina", "magara", "yaban", "kalp"],
    "gemi": ["anagemi", "asansor", "batik"],
}
# Yalniz bu (aile, tema) ciftleri uretilir; bos birakilirsa HEDEF'in hepsi.
SECIM = None

ATLAS_SATIR = 12          # tum tema atlaslari 12 satira (192 px) tamamlanir; banka bunun altinda
BANKA_SATIR = ATLAS_SATIR  # banka: satir 12-15 (z plakalari 12-13, k plakalari 14-15)


def parcalar(ad, X0, X1):
    """sayfadan bir ailenin ham parcalarini keser: ust seritler, dolgu levhalari, platformlar"""
    ust = seritler(10, 97, X0, X1)[:5]
    dolg = seritler(100, 215, X0, X1)
    plat2 = seritler(235, 295, X0, X1)
    dolgular = [(a, b) for a, b in dolg if (b - a) > 90][:4]
    platlar = [(a, b) for a, b in plat2 if 100 < (b - a) < 150][-3:]

    dol = []
    for (a, b) in dolgular:
        y0, y1 = dikey_sinir(a, b, 100, 215)
        dol.append(kucult(kirp(a, y0, b, y1), LEVHA, LEVHA, opak=True))

    def ust_serit(idx):
        a, b = ust[idx]
        y0, y1 = dikey_sinir(a, b, 10, 97)
        kes = y0 + 36
        gen = b - a
        Lmax = min(84, gen - 20)
        d, s, L, hata = dikissiz(a + 6, b - 6, y0, kes, range(62, Lmax + 1))
        levha = kucult(d, LEVHA, SLAB)
        ucw = int(round(KARO * L / LEVHA))
        sol = kucult(kirp(a, y0, a + ucw, kes), KARO, SLAB)
        sag = kucult(kirp(b - ucw, y0, b, kes), KARO, SLAB)
        return {"levha": levha, "sol": sol, "sag": sag, "hata": hata, "L": L}

    def plat_serit(idx):
        a, b = platlar[idx]
        y0, y1 = dikey_sinir(a, b, 235, 295)
        kes = y0 + 34
        gen = b - a
        Lmax = min(100, gen - 20)
        d, s, L, hata = dikissiz(a + 6, b - 6, y0, kes, range(64, Lmax + 1))
        orta = kucult(d, LEVHA, 10)
        ucw = int(round(KARO / S))
        sol = kucult(kirp(a, y0, a + ucw, kes), KARO, 10)
        sag = kucult(kirp(b - ucw, y0, b, kes), KARO, 10)
        return {"orta": orta, "sol": sol, "sag": sag, "hata": hata, "L": L}

    return {
        "ust": {i: ust_serit(i) for i in range(min(3, len(ust)))},
        "dol": dol,
        "kopru": plat_serit(len(platlar) - 1),
        "kaya": plat_serit(0),
        "ust_kutu": ust,
    }


def takim_kareleri(u, dolgu, pre):
    """bir zemin takimi (z ya da k): 4 satir x (l, m0, m1, r) 16x16 karo"""
    kareler = {}
    for sat in range(4):
        for yan in ("l", "m0", "m1", "r"):
            t = np.zeros((KARO, KARO, 4), np.uint8)
            j = 0 if yan in ("l", "m0") else KARO
            if sat == 0:
                par = u["sol"] if yan == "l" else u["sag"] if yan == "r" else u["levha"][:, j:j + KARO]
                t[YUZEY:KARO] = par[:KARO - YUZEY]
            elif sat == 1:
                par = u["sol"] if yan == "l" else u["sag"] if yan == "r" else u["levha"][:, j:j + KARO]
                ek = SLAB - (KARO - YUZEY)
                t[0:ek] = par[KARO - YUZEY:]
                t[ek:16] = dolgu[32 - (16 - ek):32, j:j + KARO]
            else:
                y = 0 if sat == 2 else KARO
                t[:] = dolgu[y:y + KARO, j:j + KARO]
            kareler["%s%d_%s" % (pre, sat, yan)] = t
    return kareler


def platform_kareleri(p, kareler):
    for ad_ in ("kopru", "kaya"):
        pl = p[ad_]
        for yan, par, j in (("sol", pl["sol"], 0), ("sag", pl["sag"], 0),
                            ("", pl["orta"], 0), ("2", pl["orta"], KARO)):
            t = np.zeros((KARO, KARO, 4), np.uint8)
            kes = par if yan in ("sol", "sag") else par[:, j:j + KARO]
            t[YUZEY:YUZEY + 10] = kes
            kareler[ad_ + ("_" + yan if yan else "")] = t


# ---------------------------------------------------------------------------------------
# ton, catlak, leke
# ---------------------------------------------------------------------------------------
def luma(a):
    return a[..., 0] * 0.299 + a[..., 1] * 0.587 + a[..., 2] * 0.114


def ton(a, kazanc=1.0, doygun=1.0):
    """RGBA dizisinin rengini karartir / doygunlugunu azaltir (alfa korunur)"""
    r = a.astype(np.float32).copy()
    L = luma(r)[..., None]
    r[..., :3] = (L + (r[..., :3] - L) * doygun) * kazanc
    r[..., :3] = np.clip(r[..., :3], 0, 255)
    return r.astype(np.uint8)


def ort_luma(a):
    m = a[..., 3] > 128
    return float(luma(a[..., :3].astype(float))[m].mean()) if m.any() else 0.0


def catlak(plaka, tohum):
    """32x32 opak plakaya deterministik catlak cizer (koyu cizgi + 1 px acik kenar)"""
    rs = np.random.RandomState(tohum)
    p = plaka.copy().astype(np.float32)
    koyu = np.array(p[..., :3].reshape(-1, 3).mean(0)) * 0.18
    ac = np.array(p[..., :3].reshape(-1, 3).mean(0)) * 1.25

    def boya(x, y, k):
        if 1 <= x < 31 and 1 <= y < 31:
            p[y, x, :3] = p[y, x, :3] * (1 - k) + koyu * k

    def yol(x, y, ang, uz, dal=True):
        for i in range(uz):
            ang += rs.uniform(-0.55, 0.55)
            x += np.cos(ang)
            y += np.sin(ang)
            xi, yi = int(round(x)), int(round(y))
            boya(xi, yi, 0.92)
            if 2 <= xi < 30 and 2 <= yi < 30 and rs.rand() < 0.5:
                p[yi + 1, xi + 1, :3] = p[yi + 1, xi + 1, :3] * 0.7 + ac * 0.3
            if dal and i > 3 and rs.rand() < 0.12:
                yol(x, y, ang + rs.choice([-1, 1]) * rs.uniform(0.6, 1.2), rs.randint(4, 9), False)

    for _ in range(rs.randint(1, 3)):
        kenar = rs.randint(4)
        t = rs.uniform(6, 26)
        bx, by = [(t, 1), (t, 30), (1, t), (30, t)][kenar]
        ang = [np.pi / 2, -np.pi / 2, 0.0, np.pi][kenar] + rs.uniform(-0.5, 0.5)
        yol(bx, by, ang, rs.randint(10, 20))
    return np.clip(p, 0, 255).astype(np.uint8)


def leke(plaka, tohum, guc=0.22):
    """yumusak koyu leke / pas izi (dusuk frekansli gurultu ile)"""
    rs = np.random.RandomState(tohum)
    n = ndimage.gaussian_filter(rs.rand(32, 32), 3.0, mode="wrap")
    n = (n - n.min()) / (n.max() - n.min() + 1e-6)
    m = np.clip((n - 0.55) * 2.2, 0, 1)[..., None] * guc
    p = plaka.astype(np.float32).copy()
    L = luma(p)[..., None]
    p[..., :3] = p[..., :3] * (1 - m) + (L * 0.55 + np.array([14, 8, 4])) * m
    return np.clip(p, 0, 255).astype(np.uint8)


def parlat(plaka, k):
    p = plaka.astype(np.float32).copy()
    p[..., :3] = np.clip(p[..., :3] * k, 0, 255)
    return p.astype(np.uint8)


def banka_plakalari(cfg, dol):
    """(z_listesi, k_listesi): her biri [(plaka32x32, agirlik), ...]"""
    zb = dol[cfg["z"][1]]
    kb = dol[cfg["k"][1]]
    za = dol[cfg["z_alt"]]
    ka = dol[cfg["k_alt"]]
    z = [(zb, 3), (parlat(zb, 1.07), 2), (parlat(zb, 0.92), 2),
         (leke(zb, 11), 2), (leke(parlat(zb, 0.96), 12, 0.3), 1), (za, 1)]
    k = [(kb, 3), (parlat(kb, 1.06), 1), (parlat(kb, 0.92), 1),
         (catlak(kb, 21), 3), (catlak(parlat(kb, 0.94), 22), 2),
         (catlak(leke(kb, 13), 23), 2), (ka, 1)]
    return z, k


# ---------------------------------------------------------------------------------------
# yokus (rampa) karolari
# ---------------------------------------------------------------------------------------
# Fizik: oyun/dunya/fizik_kurucu.gd EGIM_SOL; sol kenardaki yuzey yuksekligi, yukselende sag -8, alcalanda +8
RAMPALAR = {
    "rampa_yukari_6": (6.0, -1), "rampa_yukari_7": (-2.0, -1), "rampa_yukari_8": (14.0, -1),
    "rampa_asagi_9": (-1.0, 1), "rampa_asagi_10": (-9.0, 1), "rampa_asagi_11": (7.0, 1),
}
RAMPA_KALIN = 9.0     # yokus yuzey bandinin dikey kalinligi (levha bu kalinliga sikistirilir)
RAMPA_KAPAK = {"rampa_yukari_ust": ("rampa_yukari_6", 16.0), "rampa_asagi_ust": ("rampa_asagi_9", 16.0)}


def rampa_karo(sol, yon, levha, dolgu, faz, dy=0.0):
    """yuzey cizgisi (fizikle birebir) altinda kalan pikselleri levha + dolguyla boyar;
    levha dikey derinlikle ornekler (egim boyunca kayar), derinlik >= SLAB dolgu"""
    t = np.zeros((KARO, KARO, 4), np.uint8)
    for y in range(KARO):
        for x in range(KARO):
            ys = sol + dy + (-(x + 0.5) / 2 if yon < 0 else (x + 0.5) / 2)
            if y + 0.5 < ys:
                continue
            d = y + 0.5 - ys
            if d < RAMPA_KALIN:
                px = levha[min(int(d * SLAB / RAMPA_KALIN), SLAB - 1), (x + faz) % LEVHA]
                if px[3] > 0:
                    t[y, x] = px
                    continue
            t[y, x] = dolgu[(y + faz) % 32, (x + faz) % 32]
            t[y, x, 3] = 255
    return t


def rampa_kareleri(levha, dolgu):
    out = {}
    for ad, (sol, yon) in RAMPALAR.items():
        faz = 0 if ad.endswith("6") or ad.endswith("9") else 16
        out[ad] = rampa_karo(sol, yon, levha, dolgu, faz)
    for ad, (kaynak, dy) in RAMPA_KAPAK.items():
        sol, yon = RAMPALAR[kaynak]
        out[ad] = rampa_karo(sol, yon, levha, dolgu, 0, dy)
    return out


# ---------------------------------------------------------------------------------------
# tema atlasi
# ---------------------------------------------------------------------------------------
def tema_olcutleri(tema):
    """(arka plan ortalama parlakligi, eski zemin dolgu parlakligi) - ton ayari icin"""
    js = json.load(open(os.path.join(KOK, "assets", tema, "tiles.json")))
    im = np.array(Image.open(os.path.join(KOK, "assets", tema, "tiles.png")).convert("RGBA"))
    adlar = ["z2_m0", "k2_m0"] if "z2_m0" in js else ["toprak_a", "metal_blok"]
    esk = []
    for n in adlar:
        c = js[n]
        esk.append(ort_luma(im[c["y"] * 16:c["y"] * 16 + 16, c["x"] * 16:c["x"] * 16 + 16]))
    bg = []
    import glob
    for f in glob.glob(os.path.join(KOK, "assets", tema, "bg", "*.png")):
        a = np.array(Image.open(f).convert("RGBA"))
        bg.append(ort_luma(a))
    return (float(np.mean(bg)) if bg else 40.0), float(np.mean(esk))


def ton_ayari(aile, tema, yeni_luma):
    bg, eski = tema_olcutleri(tema)
    hedef = 0.15 * bg + 0.85 * eski
    kazanc = float(np.clip(hedef / max(yeni_luma, 1.0), 0.72, AYAR[aile]["kmax"]))
    return kazanc, AYAR[aile]["sat"], (bg, eski, hedef)


def tema_atlasi(aile, tema, kareler, rampalar, banka_z, banka_k, ust_fazlari):
    """tema atlasini (padded) + banka ile yazar, banka koordinatlarini dondurur"""
    kok = os.path.join(CIKTI, aile)
    js = json.load(open(os.path.join(KOK, "assets", tema, "tiles.json")))
    eski = np.array(Image.open(os.path.join(KOK, "assets", tema, "tiles.png")).convert("RGBA"))
    W = eski.shape[1]
    assert W == 256
    atlas = np.zeros((16 * KARO, W, 4), np.uint8)
    atlas[:eski.shape[0]] = eski
    yeni_luma = ort_luma(kareler["z2_m0"])
    kaz, sat, olc = ton_ayari(aile, tema, yeni_luma)

    def T(t):
        return ton(t, kaz, sat)

    esle = dict(kareler)
    esle.update(rampalar)
    # genel (demir disi) tema adlari
    esle.update({
        "ot_a": ust_fazlari[0], "ot_b": ust_fazlari[1], "ot_c": ust_fazlari[2],
        "ot_sol": kareler["z0_l"], "ot_sag": kareler["z0_r"],
        "toprak_a": kareler["z2_m0"], "toprak_b": kareler["z3_m1"], "toprak_c": kareler["z2_m1"],
        "toprak_sol": kareler["z2_l"], "toprak_sag": kareler["z2_r"],
        "metal_ust": kareler["k0_m0"], "metal_ust_sol": kareler["k0_l"], "metal_ust_sag": kareler["k0_r"],
        "metal_blok": kareler["k2_m0"],
    })
    yazilan = []
    for n, t in esle.items():
        if n not in js:
            continue
        h = js[n]
        x, y = int(h["x"]) * KARO, int(h["y"]) * KARO
        atlas[y:y + KARO, x:x + KARO] = T(t)
        yazilan.append(n)
    # banka
    banka = {"z": [], "k": []}
    for sinif, liste, satir0 in (("z", banka_z, BANKA_SATIR), ("k", banka_k, BANKA_SATIR + 2)):
        for p, (plaka, _w) in enumerate(liste):
            cx0 = p * 2
            hucre = []
            for r in range(2):
                for c in range(2):
                    q = np.zeros((KARO, KARO, 4), np.uint8)
                    q[:] = plaka[r * KARO:(r + 1) * KARO, c * KARO:(c + 1) * KARO]
                    x, y = (cx0 + c) * KARO, (satir0 + r) * KARO
                    atlas[y:y + KARO, x:x + KARO] = T(q)
                    hucre.append([cx0 + c, satir0 + r])
            banka[sinif].append(hucre)
    kaydet(atlas, os.path.join(kok, "tiles_%s.png" % tema))
    return banka, kaz, sat, olc, yazilan


def aile_uret(ad, X0, X1, temalar):
    kok = os.path.join(CIKTI, ad)
    os.makedirs(kok, exist_ok=True)
    cfg = AYAR[ad]
    p = parcalar(ad, X0, X1)
    dol = p["dol"]
    for i, d in enumerate(dol):
        kaydet(d, os.path.join(kok, "dolgu_%d.png" % (i + 1)))
    uz, dz = cfg["z"]
    uk, dk = cfg["k"]
    kareler = takim_kareleri(p["ust"][uz], dol[dz], "z")
    kareler.update(takim_kareleri(p["ust"][uk], dol[dk], "k"))
    platform_kareleri(p, kareler)
    kaydet(p["ust"][uz]["levha"], os.path.join(kok, "serit_ust.png"))
    for n, t in kareler.items():
        kaydet(t, os.path.join(kok, n + ".png"))
    # '#' ustu icin 3 faz (ot_a/b/c): ayni dikissiz levhanin 0 / 16 / 8 px kaymis dilimleri
    lev = p["ust"][uz]["levha"]
    ust_faz = []
    for kay in (0, 16, 8):
        r = np.roll(lev, -kay, axis=1)
        t = np.zeros((KARO, KARO, 4), np.uint8)
        t[YUZEY:KARO] = r[:KARO - YUZEY, 0:KARO]
        ust_faz.append(t)
    rampalar = rampa_kareleri(p["ust"][uz]["levha"], dol[dz])
    for n, t in rampalar.items():
        kaydet(t, os.path.join(kok, n + ".png"))
    bz, bk = banka_plakalari(cfg, dol)
    rapor = {}
    banka = None
    for tema in temalar:
        banka, kaz, sat, olc, yaz = tema_atlasi(ad, tema, kareler, rampalar, bz, bk, ust_faz)
        rapor[tema] = {"kazanc": round(kaz, 2), "doygun": sat,
                       "bg_eski_hedef": tuple(round(v, 1) for v in olc), "hucre": len(yaz)}
    # banka.json: olasilik agirliklari kadar tekrarlanmis plaka listeleri
    liste = {"satir0": BANKA_SATIR, "z": [], "k": []}
    for sinif, kaynak in (("z", bz), ("k", bk)):
        for p_i, (_pl, w) in enumerate(kaynak):
            liste[sinif].extend([banka[sinif][p_i]] * w)
    json.dump(liste, open(os.path.join(kok, "banka.json"), "w"))

    # sayfadaki tum parcalar (oyun olcegi)
    bolge = M[:, X0:X1] > 40
    etiket, n = ndimage.label(ndimage.binary_dilation(bolge, iterations=3))
    nesne_say = {}
    for sl in ndimage.find_objects(etiket):
        ys, xs = sl
        if (ys.stop - ys.start) * (xs.stop - xs.start) < 400:
            continue
        kova = int(np.searchsorted([100, 220, 420, 560], (ys.start + ys.stop) // 2))
        k = nesne_say.get(kova, 0)
        nesne_say[kova] = k + 1
        par = kirp(X0 + xs.start, ys.start, X0 + xs.stop, ys.stop)
        w = max(1, int(round(par.shape[1] * S)))
        h = max(1, int(round(par.shape[0] * S)))
        kaydet(kucult(par, w, h), os.path.join(kok, "nesne_%d_%02d.png" % (kova, k)))
    return rapor


def main():
    sonuc = {}
    for ad, (x0, x1) in AILELER.items():
        temalar = [t for t in HEDEF[ad] if SECIM is None or (ad, t) in SECIM]
        r = aile_uret(ad, x0, x1, temalar)
        sonuc[ad] = r
        print(ad, json.dumps(r))
    return sonuc


if __name__ == "__main__":
    main()
