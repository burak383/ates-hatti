"""v5.45: yeni Mavi Komando karelerini oyun olcegine (ayakta boy 46 px, ayak cizgisi capanin 18 px alti) indirir.

Yontem (v5.43 oyuncu_ek.py ile ayni): alan ortalamasi (5x5 faz aramasi), MEVCUT pg paletine (21 renk) oturtma (+ ek renkler,
PALET_EK), 1 px dis cizgi tutarliligi. Cikti: kare adi -> (RGBA, (capa_x, capa_y)).
  python3 uret.py --kontak DIZIN     # ham kare kontak sayfalari (3x)
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

AD = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AD)
sys.path.insert(0, os.path.join(AD, "..", "v542"))
import ortak  # noqa: E402
import kes  # noqa: E402
from kes import doyum  # noqa: E402

KOK = os.path.abspath(os.path.join(AD, "..", "..", ".."))
UST = os.path.join(KOK, "assets/v57/sprite")
AYAK = 18.0
AYAK_BOY = 46.0
DISLAR = ("pg_takla", "pg_yatis", "pg_kos8", "pg_yukari", "pg_tirman")


def pg_palet():
    cols = set()
    for f in os.listdir(UST):
        if f.startswith("pg_") and f.endswith(".png") and not f.startswith(DISLAR):
            ar = np.array(Image.open(os.path.join(UST, f)).convert("RGBA"))
            cols.update(tuple(int(v) for v in c) for c in np.unique(ar[ar[:, :, 3] > 0][:, :3], axis=0))
    return sorted(cols)


def boy(m):
    ys = np.nonzero(m.any(1))[0]
    return ys.max() + 1 - ys.min()


def kask_gen(rgb, m):
    ys = np.nonzero(m.any(1))[0]
    y0 = ys.min()
    h = ys.max() + 1 - y0
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mavi = m & (b > r + 50) & (b > 120)
    sub = mavi[y0:y0 + int(0.22 * h)]
    xs = np.nonzero(sub.any(0))[0]
    return xs.max() - xs.min() + 1


def olcekler(k):
    o = {}
    o["ana"] = AYAK_BOY / float(np.median([boy(c[1]) for c in k["ana_bekle"]]))
    o["ek"] = AYAK_BOY / float(np.median([boy(c[1]) for c in k["ek_bekle"]]))
    kask_oyun = np.median([kask_gen(c[0], c[1]) for c in k["ek_bekle"]]) * o["ek"]
    o["gif"] = kask_oyun / float(np.median([kask_gen(c[0], c[1]) for c in k["gif_kos"]]))
    return o


def ank_x(rgb, m, tum=False):
    """Govde merkezi: doygun (mavi / kirmizi) piksellerin x ortalamasi, orta satirlarda (silah gri: hesaba girmez)."""
    s = doyum(rgb)
    ys = np.nonzero(m.any(1))[0]
    y0, h = ys.min(), ys.max() + 1 - ys.min()
    sel = m & (s > 0.35)
    if not tum:
        sel[:y0 + int(0.25 * h)] = False
        sel[y0 + int(0.75 * h):] = False
    xs = np.nonzero(sel.any(0))[0]
    w = sel.sum(0)
    return float((np.arange(len(w)) * w).sum() / max(1, w.sum()))


def zemin_abs(hucreler, ust=3):
    """Satirin ayak cizgisi (mutlak y): en alttaki ust karenin ortancasi."""
    alt = sorted(c[2][1] + np.nonzero(c[1].any(1))[0].max() + 1 for c in hucreler)
    return float(np.median(alt[-ust:]))


def kucult_kare(hucre, olcek, mod, zemin=None, merkez_k=None, x_mod=None):
    """mod 'yer': ayak cizgisi = zemin (mutlak y); mod 'hava': kutle merkezi capaya gore merkez_k (cikis px) kadar."""
    rgb, m, org = hucre
    ax = ank_x(rgb, m, tum=(x_mod == "tum")) if x_mod != "sol" else float(np.nonzero(m.any(0))[0].min())
    if mod == "yer":
        if zemin is None:
            zemin = org[1] + np.nonzero(m.any(1))[0].max() + 1
        ay = (zemin - org[1]) - AYAK / olcek
    elif mod == "ust":
        ay = np.nonzero(m.any(1))[0].min() + 28.0 / olcek
    else:
        ys, xs = np.nonzero(m)
        ay = ys.mean() - merkez_k[1] / olcek
    en, es = None, -1
    for dx in np.linspace(-0.5 / olcek, 0.5 / olcek, 5):
        for dy in ([0.0] if mod == "yer" else np.linspace(-0.5 / olcek, 0.5 / olcek, 5)):
            k, cp = ortak.kucult(rgb, m, (ax + dx, ay + dy), olcek)
            sk = ortak.keskinlik(k)
            if sk > es:
                en, es = (k, cp), sk
    k, cp = en
    return k, cp


def kirp(k, cp):
    op = k[:, :, 3] > 0
    ys, xs = np.where(op.any(1))[0], np.where(op.any(0))[0]
    return k[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1].copy(), (cp[0] - xs[0], cp[1] - ys[0])


def zemine_oturt(k, cp, temas=True):
    """Ayak tabani tam capanin AYAK px altinda: yalniz temas karelerinde (capa kaydirilir)."""
    k, cp = kirp(k, cp)
    alt = np.where((k[:, :, 3] > 0).any(1))[0].max() + 1
    return k, (cp[0], alt - int(AYAK))


def ciz_tutarla(k, pal):
    """1 px dis cizgi: siluetin kenar pikselleri koyu (paletin en koyu rengi: siyah / koyu mavi) degilse koyulastirilir.
    Kaynakta cizgi zaten koyu; alan ortalamasi sonrasi acilan kenar pikselleri duzeltilir."""
    op = k[:, :, 3] > 0
    ic = ndimage.binary_erosion(op, structure=np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]]))
    kenar = op & ~ic
    p = np.array(pal, np.float64)
    koyu = [i for i in range(len(p)) if p[i].sum() < 180]
    lum = k[:, :, :3].astype(float).sum(2)
    for y, x in zip(*np.nonzero(kenar & (lum > 330))):
        # en yakin koyu renk (sade: komsu ic piksellerin gölgesi) -> 28,89,140 mavi tonlari ic, kenar: siyah
        k[y, x, :3] = (0, 0, 0) if k[y, x, 2] < 200 else p[koyu[1] if len(koyu) > 1 else koyu[0]].astype(np.uint8)
    return k


def hepsi():
    k = kes.kareler()
    o = olcekler(k)
    return k, o


WGT = np.array([2.0, 4.0, 3.0])


def palet_genislet(kareler, mevcut, renkli=13, gri=6, hedef_hata=60.0):
    """Mevcut pg paletine, yeni cizimin en kotu karsilanan renklerinden ek renkler ekler (en cok `renkli` renkli +
    `gri` gri). Doner: yeni palet (mevcut + ek) ve ek listesi."""
    px = np.concatenate([a[a[:, :, 3] > 0][:, :3].reshape(-1, 3) for a in kareler], 0)
    q = (px // 6) * 6 + 3
    renk, say = np.unique(q, axis=0, return_counts=True)
    renk = renk.astype(np.float64)
    pal = [tuple(c) for c in mevcut]
    ek = []
    nr = ng = 0
    for _ in range(renkli + gri):
        p = np.array(pal, np.float64)
        d = (((renk[:, None, :] - p[None, :, :]) ** 2) * WGT).sum(2).min(1)
        hata = d * say
        sat = (renk.max(1) - renk.min(1)) / np.maximum(renk.max(1), 1)
        gri_m = sat < 0.16
        izin = np.where(gri_m, ng < gri, nr < renkli)
        hata = np.where(izin, hata, 0)
        j = int(hata.argmax())
        if hata[j] <= 0:
            break
        # kume: j'ye yakin (aynı tur) renklerin agirlikli ortalamasi
        yak = ((((renk - renk[j]) ** 2) * WGT).sum(1) < 900) & (gri_m == gri_m[j])
        c = (renk[yak] * say[yak, None]).sum(0) / say[yak].sum()
        c = tuple(int(round(v)) for v in c)
        if gri_m[j]:
            ng += 1
        else:
            nr += 1
        pal.append(c)
        ek.append(c)
    return pal, ek


def uret_satir(hucreler, olcek, mod, zemin=None, pal=None, merkez_k=None, x_mod=None, zemine=False):
    out = []
    for h in hucreler:
        k, cp = kucult_kare(h, olcek, mod, zemin, merkez_k, x_mod)
        if pal is not None:
            k = ortak.palete_oturt(k, pal)
        k, cp = kirp(k, cp)
        if zemine:
            alt = np.where((k[:, :, 3] > 0).any(1))[0].max() + 1
            cp = (cp[0], alt - int(AYAK))
        out.append((k, cp))
    return out


def kontak_yaz(satirlar, yol, Z=3):
    """satirlar: [[(k, cp), ...], ...]; her kare capa (kirmizi) ve ayak cizgisi (camgobegi) ile."""
    bg = (58, 58, 64, 255)
    cw, ch = 70, 70
    n = max(len(s) for s in satirlar)
    sh = Image.new("RGBA", (cw * Z * n, ch * Z * len(satirlar)), bg)
    for r, s in enumerate(satirlar):
        for i, (k, cp) in enumerate(s):
            g = Image.fromarray(k).resize((k.shape[1] * Z, k.shape[0] * Z), Image.NEAREST)
            px, py = i * cw * Z + 30 * Z, r * ch * Z + 48 * Z
            sh.alpha_composite(g, (px - int(cp[0]) * Z, py - int(cp[1]) * Z))
            for xx in range(cw * Z):
                sh.putpixel((i * cw * Z + xx, py + int(AYAK) * Z), (0, 255, 255, 255))
            for d in range(-4, 5):
                sh.putpixel((px + d, py), (255, 0, 80, 255))
                sh.putpixel((px, py + d), (255, 0, 80, 255))
    sh.save(yol)


if __name__ == "__main__":
    k, o = hepsi()
    print(o)
