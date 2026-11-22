"""v5.42: kullanicinin EFEKT sayfasini (kaynak/efektler.png, 1448x1086, saf siyah zemin) oyuna kazir.
Cikti: assets/v542/efekt/<anahtar>.png + capalar.json (Sprites._ust_yukle bu klasoru de okur).

  Satir 1: KUCUK PATLAMA 8 kare   -> patlama_k_0..7   (Patlama: eski dikenli dizinin yerine)
  Satir 2: ISABET KIVILCIMI 6     -> isabet_k_0..5    (Dunya.isabet_efekti / kivilcim)
  Satir 3: SILAH KAPSULU 8 kare   -> kapsul_0..7      (silah kutusu / ucan kapsul; icindeki tufek SILINDI,
                                                        oyun silah simgesini ustune cizer)
  Satir 4: KALKAN BALONCUGU 6     -> balon_0..5       (oyuncu kalkani / dogus korumasi, KALKAN dronu)
  Satir 5: DUMAN PUF'U 6          -> puf_0..5         (patron inisi, dusman olum dumani)

Yontem: sutunlar esit bolunur (kareler esit aralikli), satir araligi on plandan bulunur.
  * patlama / kivilcim / puf: alfa = parlaklik (siyah zemin ADD gibi okunur) -> carpilmis (premultiplied)
    alan ortalamasi ile kucultulur; alfa 4 kademeye yuvarlanir (keskin); renk ortak palete oturtulmaz
    (parlama gradyani bozulmasin).
  * kapsul: katı maske (esik), tufek icindeki koyu pikseller cam rengine boyanir.
  * balon: parlaklik alfasi (cam saydam), 4 kademe.

    python3 efekt.py
    python3 efekt.py --kontak DIZIN
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ortak  # noqa: E402

KOK = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
KAY = os.path.join(os.path.dirname(os.path.abspath(__file__)), "kaynak")
CIKTI = os.path.join(KOK, "assets/v542/efekt")

B = np.array(Image.open(os.path.join(KAY, "efektler.png")).convert("RGB")).astype(np.float64)

# ad: (satir y araligi, kare sayisi, anahtar, olcek, mod)
SATIR = [
    ((20, 190), 8, "patlama_k", 0.22, "parlak"),
    ((235, 400), 6, "isabet_k", 0.15, "parlak"),
    ((430, 630), 8, "kapsul", 0.17, "kati"),
    ((645, 860), 6, "balon", 0.20, "cam"),
    ((865, 1060), 6, "puf", 0.16, "parlak"),
]


def parlak_alfa(rgb, alt=10.0, ust=70.0):
    mx = rgb.max(2)
    return np.clip((mx - alt) / (ust - alt), 0.0, 1.0)


def ayir(rgb, a):
    """alfa ile carpilmis renkten duz renk."""
    out = np.zeros_like(rgb)
    ok = a > 1e-3
    out[ok] = np.clip(rgb[ok] / a[ok, None], 0, 255)
    return out


def kucult_pre(rgb, a, capa, olcek):
    """carpilmis alan ortalamasi: rgb (h,w,3), a (h,w) 0..1."""
    h, w = a.shape
    adim = 1.0 / olcek
    ax, ay = capa
    i0 = int(np.floor(-ax / adim))
    i1 = int(np.ceil((w - ax) / adim))
    j0 = int(np.floor(-ay / adim))
    j1 = int(np.ceil((h - ay) / adim))
    nx, ny = i1 - i0, j1 - j0
    wx = ortak.agirlik(nx, w, ax + i0 * adim, adim)
    wy = ortak.agirlik(ny, h, ay + j0 * adim, adim)
    ao = wy @ a @ wx.T
    # renk: alfa agirlikli ortalama (cok parlak cekirdek bastirilmaz)
    co = np.zeros((ny, nx, 3))
    for c in range(3):
        co[:, :, c] = (wy @ (rgb[:, :, c] * a) @ wx.T) / np.maximum(ao, 1e-6)
    return co, ao, (-i0, -j0)


def kademe(a, n=4):
    return np.round(np.clip(a, 0, 1) * n) / n


def kirp(k, capa):
    op = k[:, :, 3] > 0
    if not op.any():
        return k, capa
    ys = np.where(op.any(1))[0]
    xs = np.where(op.any(0))[0]
    return k[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1].copy(), (capa[0] - xs[0], capa[1] - ys[0])


def merkez(a, esik=0.5):
    ys, xs = np.nonzero(a > esik)
    if len(ys) == 0:
        return a.shape[1] / 2.0, a.shape[0] / 2.0
    return (xs.min() + xs.max()) / 2.0, (ys.min() + ys.max()) / 2.0


def cam_boya(rgb, m):
    """Kapsul: cam icindeki koyu piksellere (tufek) cam rengini bas."""
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    cam = (g > 150) & (b > 150) & (r < 150)
    cam = ndimage.binary_opening(cam, structure=np.ones((3, 3)))
    kap = ndimage.binary_closing(cam, structure=np.ones((31, 31)))
    kap = ndimage.binary_fill_holes(kap)
    ic = ndimage.binary_erosion(kap, iterations=3)
    # camin sag / sol kenar sinirlari: tufek camin disina tasmaz; yalniz koyu pikselleri boya
    koyu = ic & (rgb.max(2) < 135)
    # cam rengi: satir ortalamasi (dikey gradyan korunur)
    out = rgb.copy()
    for y in range(rgb.shape[0]):
        satir = cam[y]
        if satir.sum() < 4:
            continue
        ort = rgb[y][satir].mean(0)
        out[y][koyu[y]] = ort
    return out, cam


def kareler():
    h, w = B.shape[:2]
    out = {}
    for (y0, y1), n, anah, olcek, mod in SATIR:
        pw = w / float(n)
        ham = []
        for i in range(n):
            x0, x1 = int(round(i * pw)), int(round((i + 1) * pw))
            rgb = B[y0:y1, x0:x1].copy()
            ham.append((rgb, x0))
        out[anah] = (ham, olcek, mod)
    return out


def isle(anah, ham, olcek, mod):
    sonuc = []
    if mod == "kati":
        # sabit capa: camin merkezi (tum karelerde ayni): ilk karenin camindan
        cam_merkez = []
        for rgb, _ in ham:
            _, cam = cam_boya(rgb, None)
            ys, xs = np.nonzero(cam)
            cam_merkez.append(((xs.min() + xs.max()) / 2.0, (ys.min() + ys.max()) / 2.0))
        cm = np.median(np.array(cam_merkez), 0)
    for i, (rgb, x0) in enumerate(ham):
        if mod == "kati":
            rgb2, _ = cam_boya(rgb, None)
            m = ortak.maske_yap(rgb2, esik=26, min_alan=25)
            k, cp = ortak.kucult(rgb2, m, (cm[0], cm[1]), olcek, esik_alfa=0.4)
            sonuc.append((k, cp))
            continue
        if mod == "cam":
            a = parlak_alfa(rgb, 8.0, 150.0)
            a = np.where(rgb.max(2) < 8, 0.0, a)
        else:
            a = parlak_alfa(rgb, 10.0, 60.0)
        a = ndimage.binary_opening(a > 0.05, structure=np.ones((2, 2))) * a
        cx, cy = merkez(a, 0.5)
        pre = ayir(rgb, a)
        co, ao, cp = kucult_pre(pre, a, (cx, cy), olcek)
        eski = 3 if anah == "isabet_k" else 4
        ao = kademe(ao * (1.15 if mod == "parlak" else 1.0), eski)
        k = np.zeros(ao.shape + (4,), np.uint8)
        k[:, :, :3] = np.clip(co, 0, 255).astype(np.uint8)
        k[:, :, 3] = (ao * 255).astype(np.uint8)
        k[ao < 0.2] = 0
        if anah == "puf":    # komsu kareden sizan kucuk lekeler
            lab, nl = ndimage.label(k[:, :, 3] > 0, structure=np.ones((3, 3)))
            for j in range(1, nl + 1):
                if (lab == j).sum() < 7:
                    k[lab == j] = 0
        sonuc.append(kirp(k, cp))
    return sonuc


def uret():
    tum = {}
    for anah, (ham, olcek, mod) in kareler().items():
        s = isle(anah, ham, olcek, mod)
        for i, (k, cp) in enumerate(s):
            tum["%s_%d" % (anah, i)] = (k, cp)
            print(anah, i, k.shape[1], "x", k.shape[0], "capa", (int(cp[0]), int(cp[1])))
    return tum


def yaz():
    os.makedirs(CIKTI, exist_ok=True)
    tum = uret()
    capalar = {}
    for ad, (k, cp) in tum.items():
        Image.fromarray(k).save(os.path.join(CIKTI, ad + ".png"))
        capalar[ad] = [int(cp[0]), int(cp[1])]
    json.dump(capalar, open(os.path.join(CIKTI, "capalar.json"), "w"), indent=1, sort_keys=True)
    print("yazildi:", len(tum), "kare")
    return tum


def kontak(dizin):
    os.makedirs(dizin, exist_ok=True)
    tum = yaz()
    Z = 5
    bg = (58, 58, 64, 255)
    for (_, n, anah, _o, _m) in SATIR:
        ks = [tum["%s_%d" % (anah, i)] for i in range(n)]
        cw = (max(k.shape[1] for k, _ in ks) + 6) * Z
        ch = (max(k.shape[0] for k, _ in ks) + 6) * Z
        sh = Image.new("RGBA", (cw * n, ch), bg)
        for i, (k, cp) in enumerate(ks):
            g = Image.fromarray(k).resize((k.shape[1] * Z, k.shape[0] * Z), Image.NEAREST)
            sh.alpha_composite(g, (i * cw + 3 * Z, 3 * Z))
        sh.save(os.path.join(dizin, "kontak_efekt_%s.png" % anah))


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        kontak(sys.argv[2])
    else:
        yaz()
