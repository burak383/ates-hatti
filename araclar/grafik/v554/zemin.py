#!/usr/bin/env python3
"""v5.54 zemin denemesi: kullanicinin cizdigi 3 ailelik zemin sayfasini (zemin_3aile.png)
dilimler. Siyah arka plan anahtarlanir, parcalar oyun olcegine (16 px karo, 32 px levha)
kuculur, yatay dikissiz seritler uretilir.

Cikti (her aile icin assets/v554/zemin/<aile>/):
  z{0-3}_{l,m0,m1,r}.png, k{0-3}_*.png  -> 16x16 zemin karolari ('#' ve '%' karakterleri)
  kopru_*.png, kaya_*.png                -> ince platform karolari ('=' ve '-')
  serit_ust.png / serit_alt.png          -> 32 px dikissiz ust ve alt serit
  dolgu_1..4.png                         -> 32x32 dolgu levhalari
  nesne_*.png                            -> sayfadaki tum diger parcalar, oyun olceginde
  tiles_demir.png                        -> assets/demir/tiles.png'nin kopyasi, yalniz
                                            zemin/platform karolari yenisiyle degismis atlas
Aileler: sanayi (endustriyel), organik, gemi.
Oyuna baglama: oyun/dunya/dunya.gd ZEMIN_V554 (bolum -> aile). Atlas yerlesimi
assets/demir/tiles.json'dan okunur; fizik (tiles.tres) degismez, yalniz doku degisir.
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


def aile_uret(ad, X0, X1):
    kok = os.path.join(CIKTI, ad)
    os.makedirs(kok, exist_ok=True)
    rapor = {}
    # --- parcalari bul: satir 0 (ust levhalar), satir 1 (dolgular + 2 platform), satir 2 (3 platform)
    ust = seritler(10, 97, X0, X1)
    dolg = seritler(100, 215, X0, X1)
    plat2 = seritler(235, 295, X0, X1)
    ust = ust[:5]
    # satir 1: ilk 4 dolgu levhasi, sonraki 2 platform
    dolgular = [(a, b) for a, b in dolg if (b - a) > 90][:4]
    # satir 2'nin 3 ince platformu: sondan 3
    platlar = [(a, b) for a, b in plat2 if 100 < (b - a) < 150][-3:]

    # --- dolgu levhalari (32x32, opak)
    dol = []
    for i, (a, b) in enumerate(dolgular):
        y0, y1 = dikey_sinir(a, b, 100, 215)
        par = kirp(a, y0, b, y1)
        d = kucult(par, LEVHA, LEVHA, opak=True)
        dol.append(d)
        kaydet(d, os.path.join(kok, "dolgu_%d.png" % (i + 1)))

    # --- ust serit: duz levha; kenarlardan 6 px pay birakilir. Levha SLAB (13) satir yuksekliginde:
    # ilk 10'u z0 karosunun yuzeyi, kalan 3'u z1'in ustu. Alt "asili" serit kullanilmaz.
    def ust_serit(idx):
        a, b = ust[idx]
        y0, y1 = dikey_sinir(a, b, 10, 97)
        kes = y0 + 36                               # levha alt kenari (kaynak px)
        gen = b - a
        Lmax = min(84, gen - 20)
        d, s, L, hata = dikissiz(a + 6, b - 6, y0, kes, range(62, Lmax + 1))
        levha = kucult(d, LEVHA, SLAB)
        ucw = int(round(KARO * L / LEVHA))          # 16 oyun-px'e denk kaynak genislik
        sol = kucult(kirp(a, y0, a + ucw, kes), KARO, SLAB)
        sag = kucult(kirp(b - ucw, y0, b, kes), KARO, SLAB)
        return {"levha": levha, "sol": sol, "sag": sag, "hata": hata, "L": L}

    # --- platform seridi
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

    # zemin ('z') ve metal ('k') iki ayri takim: ust levha + dolgu secimi
    takimlar = {"z": (min(2, len(ust) - 1), 0), "k": (min(1, len(ust) - 1), min(3, len(dol) - 1))}
    kareler = {}       # ad -> 16x16 RGBA
    ozet_hata = {}
    for pre, (ui, di) in takimlar.items():
        u = ust_serit(ui)
        ozet_hata[pre + "_ust"] = (u["L"], round(float(u["hata"]), 2))
        if pre == "z":
            kaydet(u["levha"], os.path.join(kok, "serit_ust.png"))
        dolgu = dol[di]
        for sat in range(4):
            for yan in ("l", "m0", "m1", "r"):
                t = np.zeros((KARO, KARO, 4), np.uint8)
                j = 0 if yan in ("l", "m0") else KARO
                if sat == 0:
                    # yalniz yuzey: ilk 6 px bos, altinda 10 px levha
                    par = u["sol"] if yan == "l" else u["sag"] if yan == "r" else u["levha"][:, j:j + KARO]
                    t[YUZEY:KARO] = par[:KARO - YUZEY]
                elif sat == 1:
                    par = u["sol"] if yan == "l" else u["sag"] if yan == "r" else u["levha"][:, j:j + KARO]
                    ek = SLAB - (KARO - YUZEY)          # levhanin z1'e tasan satirlari
                    t[0:ek] = par[KARO - YUZEY:]
                    t[ek:16] = dolgu[32 - (16 - ek):32, j:j + KARO]
                else:
                    y = 0 if sat == 2 else KARO
                    t[:] = dolgu[y:y + KARO, j:j + KARO]
                kareler["%s%d_%s" % (pre, sat, yan)] = t
    # platformlar: '=' (kopru) = sari seritli, '-' (kaya) = gri perçinli
    pl_kopru = plat_serit(len(platlar) - 1)
    pl_kaya = plat_serit(0)
    ozet_hata["kopru"] = (pl_kopru["L"], round(float(pl_kopru["hata"]), 2))
    ozet_hata["kaya"] = (pl_kaya["L"], round(float(pl_kaya["hata"]), 2))
    for ad_, pl in (("kopru", pl_kopru), ("kaya", pl_kaya)):
        for yan, par, j in (("sol", pl["sol"], 0), ("sag", pl["sag"], 0),
                            ("", pl["orta"], 0), ("2", pl["orta"], KARO)):
            t = np.zeros((KARO, KARO, 4), np.uint8)
            kes = par if yan in ("sol", "sag") else par[:, j:j + KARO]
            t[YUZEY:YUZEY + 10] = kes
            kareler[ad_ + ("_" + yan if yan else "")] = t
    # tek tek karolar
    for n, t in kareler.items():
        kaydet(t, os.path.join(kok, n + ".png"))

    # --- atlas: eski atlasin kopyasi, zemin/platform karolari degisir
    atlas = np.array(Image.open(ESKI_ATLAS).convert("RGBA"))
    harita = json.load(open(ESKI_JSON))
    eksik = []
    for n, t in kareler.items():
        if n not in harita:
            eksik.append(n)
            continue
        h = harita[n]
        x, y = int(h["x"]) * KARO, int(h["y"]) * KARO
        atlas[y:y + KARO, x:x + KARO] = t
    kaydet(atlas, os.path.join(kok, "tiles_demir.png"))

    # --- sayfadaki tum parcalar (oyun olcegi); satir kovasi y'ye gore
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
    rapor = {"eksik_atlas": eksik, "dikis_hata": ozet_hata, "nesne": sum(nesne_say.values())}
    return rapor, kareler, dol


def main():
    sonuc = {}
    for ad, (x0, x1) in AILELER.items():
        r, kareler, dol = aile_uret(ad, x0, x1)
        sonuc[ad] = r
        print(ad, r)
    return sonuc


if __name__ == "__main__":
    main()
