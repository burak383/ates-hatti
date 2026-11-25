"""v5.43: kullanicinin SON PATRON "kale cekirdegi" sayfasi (kaynak/son_patron_kale.png, 1774x887, siyah zemin)
-> assets/v543/patron/kale/ Serit seritleri (esit KARE x KARE, sagda bakar) + kutular.json.
  satir 1  bekleme 5              -> Idle   (dongu)
  satir 2  kol darbesi 8          -> Attack (kollar kalkar 0-4, yere iner 5-7: toz)
  satir 3  cekirdek acilir + sarj 8 -> Charge (lazer / ates sarjinin telegrafi)
  satir 4  hasarli 4              -> Hasar  (oefke evresi < %30: bekleme yerine, dongu)
  satir 5  olum 10                -> Death
Yontem v5.42 ara_patron.py ile ayni (ortak.py): siyah zemine gore on plan maskesi, kare sinirlari esik 40'tan
(kareler birbirine degmez), on plan esik 24'ten (koyu zirh konturu kalir); alan ortalamasi ile kucultme (3x3 faz
aramasi); ortak palet (64 renk). Olcek: bekleme karesinin genisligi KALE_GENISLIK px. Capa: x = kule tabanin
(alttaki 22 kaynak px'in toz harici) ortasi, y = satirin zemin cizgisi (toz harici tabanlarin medyani).
kutular.json "g": gorunur kale kutusu (bekleme karesinin gövdesi, ayaga gore; sivri tepe haric).

    python3 kale.py                 # PNG + kutular.json yazar
    python3 kale.py --kontak DIZIN  # kaynak <-> oyun karesi kontak sayfasi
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
KAY = os.path.join(AD, "kaynak", "son_patron_kale.png")
CIKTI = os.path.join(KOK, "assets/v543/patron/kale")
KALE_GENISLIK = 190.0
PALET = 64
SATIRLAR = [("Idle", 5), ("Attack", 8), ("Charge", 8), ("Hasar", 4), ("Death", 10)]


def yukle():
    A = np.array(Image.open(KAY).convert("RGB")).astype(np.float64)
    m40 = ortak.maske_yap(A, esik=40, min_alan=30)
    m24 = ortak.maske_yap(A, esik=24, min_alan=30)
    sat = ortak.dilimle(m40, [[1] * n for _, n in SATIRLAR], bosluk_s=6, bosluk_c=12)
    return A, m24, sat


def toz(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(-1)
    sat = (mx - rgb.min(-1)) / np.maximum(mx, 1)
    return (r >= g - 4) & (g >= b) & (sat < 0.38) & (mx > 95)


def hucre(A, m24, sat, r, i, pay=6):
    a, b, h = sat[r]
    c0, c1 = h[i]
    ya, yb, xa, xb = a - pay, b + pay + 1, c0 - pay, c1 + pay + 1
    mm = m24[ya:yb, xa:xb].copy()
    mm[:, :pay - 1] = False
    mm[:, c1 - c0 + pay + 2:] = False
    return A[ya:yb, xa:xb], mm


def ham():
    A, m24, sat = yukle()
    kar = {}
    for r, (ad, n) in enumerate(SATIRLAR):
        for i in range(n):
            kar[(r, i)] = hucre(A, m24, sat, r, i)
    return kar


def taban(rgb, mm):
    d = toz(rgb) & mm
    nd = mm & ~d
    ys, xs = np.nonzero(nd)
    alt = ys.max() + 1
    bant = ys >= ys.max() - 22
    return (xs[bant].min() + xs[bant].max() + 1) / 2.0, float(alt)


def sivri_x(rgb, mm):
    """Ortadaki sivri tepenin x'i (mor / eflatun en ustteki piksel bandi)."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    aday = mm & (b > g + 25) & (r > g + 15)
    ys, xs = np.nonzero(aday)
    ust = ys.min()
    return float(np.median(xs[ys <= ust + 3])) + 0.5


def uret():
    kar = ham()
    # olcek: bekleme karelerinin ortalama genisligi
    gen = []
    for i in range(5):
        rgb, mm = kar[(0, i)]
        xs = np.nonzero(mm.any(0))[0]
        gen.append(xs.max() - xs.min() + 1)
    olcek = KALE_GENISLIK / float(np.mean(gen))
    zemin = {}
    for r, (ad, n) in enumerate(SATIRLAR):
        zemin[r] = float(np.median([taban(*kar[(r, i)])[1] for i in range(n)]))
    out = {}
    for (r, i), (rgb, mm) in kar.items():
        cx, _ = taban(rgb, mm)
        if r < 4:
            cx = sivri_x(rgb, mm)
        cy = zemin[r]
        en, es = None, -1
        adim = 1.0 / olcek
        for dx in np.linspace(-0.5 * adim, 0.5 * adim, 3):
            for dy in np.linspace(-0.5 * adim, 0.5 * adim, 3):
                k, cp = ortak.kucult(rgb, mm, (cx + dx, cy + dy), olcek)
                sk = ortak.keskinlik(k)
                if sk > es:
                    en, es = (k, cp), sk
        out[(r, i)] = en
    pal = ortak.palet_yap([k for k, _ in out.values()], PALET)
    sonuc = {}
    for key, (k, cp) in out.items():
        k = ortak.palete_oturt(k, pal)
        op = k[:, :, 3] > 0
        ys, xs = np.where(op.any(1))[0], np.where(op.any(0))[0]
        sonuc[key] = (k[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1].copy(), (cp[0] - xs[0], cp[1] - ys[0]))
    return sonuc, olcek


def olcu(sonuc):
    sol = sag = ust = alt = 0
    for (r, i), (k, cp) in sonuc.items():
        sol = max(sol, cp[0])
        sag = max(sag, k.shape[1] - cp[0])
        ust = max(ust, cp[1])
        alt = max(alt, k.shape[0] - cp[1])
    return sol, sag, ust, alt


def yerlestir(k, cp, K, capa):
    kare = np.zeros((K, K, 4), np.uint8)
    x0, y0 = int(round(capa[0] - cp[0])), int(round(capa[1] - cp[1]))
    kare[y0:y0 + k.shape[0], x0:x0 + k.shape[1]] = k
    return kare


def yaz():
    sonuc, olcek = uret()
    sol, sag, ust, alt = olcu(sonuc)
    K = int(np.ceil(max(sol + sag, ust + alt) / 8.0)) * 8
    cx = int(np.ceil(sol)) + (K - int(np.ceil(sol)) - int(np.ceil(sag))) // 2
    cy = K - 1 - int(np.ceil(alt)) if alt > 0 else K - 1
    capa = (cx, cy)
    os.makedirs(CIKTI, exist_ok=True)
    for r, (ad, n) in enumerate(SATIRLAR):
        kareler = [yerlestir(*sonuc[(r, i)], K, capa) for i in range(n)]
        Image.fromarray(np.concatenate(kareler, 1)).save(os.path.join(CIKTI, ad + ".png"))
    # gorunur kutu: bekleme karelerinin birlesimi, sivri tepe (dar satirlar) haric; ayaga gore
    k0 = [yerlestir(*sonuc[(0, i)], K, capa) for i in range(5)]
    op = np.any([k[:, :, 3] > 0 for k in k0], 0)
    gen = op.sum(1)
    ys = np.where(gen >= 40)[0]
    xs = np.where(op[ys[0]:ys[-1] + 1].any(0))[0]
    g = [int(xs[0] - capa[0]), int(ys[0] - capa[1]), int(xs[-1] - xs[0] + 1), int(ys[-1] - ys[0] + 1)]
    kutu = {ad: [{"g": g, "s": None, "e": None} for _ in range(n)] for ad, n in SATIRLAR}
    meta = {"kare": K, "capa": [capa[0], capa[1]], "olcek": round(olcek, 4), "kutu": kutu}
    json.dump(meta, open(os.path.join(CIKTI, "kutular.json"), "w"), separators=(",", ":"))
    print("kale: olcek %.4f KARE %d capa %s yayilim sol/sag/ust/alt %d %d %d %d g %s" % (olcek, K, capa, sol, sag, ust, alt, g))
    return sonuc, olcek, K, capa


def kontak(dizin):
    os.makedirs(dizin, exist_ok=True)
    sonuc, olcek, K, capa = yaz()
    Z = 2
    bg = (58, 58, 64, 255)
    for r, (ad, n) in enumerate(SATIRLAR):
        sh = Image.new("RGBA", (K * Z * min(n, 5), K * Z * ((n + 4) // 5)), bg)
        for i in range(n):
            rr, cc = divmod(i, 5)
            g = Image.fromarray(yerlestir(*sonuc[(r, i)], K, capa)).resize((K * Z, K * Z), Image.NEAREST)
            sh.alpha_composite(g, (cc * K * Z, rr * K * Z))
            px, py = cc * K * Z + capa[0] * Z, rr * K * Z + capa[1] * Z
            for d in range(-6, 7):
                sh.putpixel((px + d, py), (255, 0, 80, 255))
                sh.putpixel((px, py + d), (255, 0, 80, 255))
        sh.save(os.path.join(dizin, "kontak_kale_%s.png" % ad))
    print("kontak yazildi:", dizin)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        kontak(sys.argv[2])
    else:
        yaz()
