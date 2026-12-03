"""v5.54: kullanicinin HUD kit sayfasi (kaynak/hud_kiti.png, 1536x1024, siyah zemin, yazisiz) oyuna kazinir:
assets/v554/hud/*.png + meta.json (gosterge.gd ve dokunmatik.gd okur).

Parcalar (kaynak px kutulari elle):
  kalp_dolu / kalp_yari / kalp_bos   3 kalp                       -> Gosterge can kalpleri (yari: kaybolan kalp)
  cerceve_kare                       kare metal cerceve (ici bos)  -> portre ve silah rozeti (9 dilim)
  panel_skor                         genis cam panel               -> skor / 1UP paneli (3 dilim)
  cubuk_isi + isi_gradyan            kucuk cubuk cercevesi + mavi-mor-kirmizi gradyan -> asiri isi cubugu (3 dilim)
  cubuk_ince                         ust genis cerceve             -> cok parcali patron cubuklari (3 dilim)
  cubuk_patron + patron_dolgu        buyuk kirmizi patron cubugu: dolgu cerceveden ayrilir (cercevenin icindeki
                                     kirmizi silinir); patron_dolgu kirmizi serit, patron_dolgu_gri renklendirilebilir
  dugme_koyu / dugme_turuncu         yuvarlak dokunmatik dugme (normal / basili)
  ok_yukari / ok_asagi / ok_sol / ok_sag  yon oklari (joystick tabaninda ipucu)
KULLANILMAYAN: 4 kareli altin para (HUD'da para yok); ust genis cercevenin altindaki yesil-kirmizi gradyan (patron
cubugu kirmizi -> turuncu -> sari duzenini koruyor; yesil-kirmizi "dolu = iyi" anlamini tersine cevirirdi).

Yontem (efekt.py / taret.py ile ayni): siyah anahtar (maks kanal > ESIK; siyah zemin = alfa 0, cerceve ici bos kalir),
alan ortalamali kucultme (5x5 faz ile en keskin izgara), tum cerceve / kalp parcalari icin ORTAK palet (medyan kesme,
48 renk); gradyan, dolgu ve dugmeler yumusak (palet yok). Yeni yanip sonme yok.

    python3 hud.py                 # PNG'leri + meta.json'u yazar
    python3 hud.py --kontak DOSYA  # buyutulmus kontak sayfasi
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
KAYNAK = os.path.join(AD, "kaynak", "hud_kiti.png")
CIKTI = os.path.join(KOK, "assets/v554/hud")
ESIK = 18
PALET_N = 48

# ad: ((x0, y0, x1, y1) kaynak kutusu, olcek = oyun px / kaynak px)
CERCEVELER = {
    "kalp_dolu": ((56, 66, 214, 206), 0.085),
    "kalp_yari": ((228, 66, 390, 206), 0.085),
    "kalp_bos": ((402, 66, 560, 206), 0.085),
    "cerceve_kare": ((40, 704, 280, 934), 0.115),
    "panel_skor": ((696, 290, 1412, 476), 0.135),
    "cubuk_isi": ((84, 304, 556, 402), 0.10),
    "cubuk_ince": ((610, 45, 1495, 190), 0.075),
    "cubuk_patron": ((50, 496, 1490, 656), 0.125),
}
DUGMELER = {"dugme_koyu": ((700, 692, 944, 934), 0.5), "dugme_turuncu": ((952, 692, 1196, 934), 0.5)}
OKLAR = {"ok_sol": ((1224, 764, 1300, 868), 0.4), "ok_sag": ((1406, 764, 1486, 868), 0.4),
         "ok_yukari": ((1296, 694, 1412, 772), 0.4), "ok_asagi": ((1296, 856, 1412, 940), 0.4)}
DOLGU = (205, 563, 1335, 604)          # patron cubugunun kirmizi dolgusu (kaynak px)
ISI_GRAD = (128, 418, 512, 452)


def yukle():
    return np.array(Image.open(KAYNAK).convert("RGB")).astype(np.float64)


def maske(rgb):
    m = rgb.max(2) > ESIK
    lab, n = ndimage.label(m, structure=np.ones((3, 3)))
    for i in range(1, n + 1):
        if (lab == i).sum() < 6:
            m[lab == i] = False
    return m


def dolgu_sil(a):
    """patron cercevesi: kirmizi dolgu ve kenarindaki koyu kirmizi golge silinir (siyah = alfa 0)."""
    x0, y0, x1, y1 = DOLGU
    blk = a[y0 - 6:y1 + 6, x0 - 6:x1 + 6]
    r, g, b = blk[:, :, 0], blk[:, :, 1], blk[:, :, 2]
    k = (r > 34) & (r > g * 1.7) & (r > b * 1.7)
    k = ndimage.binary_dilation(k, iterations=1)
    blk[k] = 0


def yumusak(a, kutu, olcek):
    x0, y0, x1, y1 = kutu
    rgb = a[y0:y1, x0:x1]
    al = np.clip((rgb.max(2) - 10) / 40.0, 0, 1)
    n_w, n_h = int(round((x1 - x0) * olcek)), int(round((y1 - y0) * olcek))
    pre = np.dstack([rgb * al[:, :, None], al * 255.0])
    kan = [np.array(Image.fromarray(pre[:, :, c].astype(np.float32), "F").resize((n_w, n_h), Image.BOX)) for c in range(4)]
    alf = np.clip(kan[3], 0, 255) / 255.0
    q = np.zeros((n_h, n_w, 4), np.uint8)
    for c in range(3):
        q[:, :, c] = np.clip(np.where(alf > 0.02, kan[c] / np.maximum(alf, 1e-3), 0), 0, 255)
    q[:, :, 3] = np.clip(kan[3], 0, 255)
    q, _ = kirp(q, (0, 0))
    return q


def serit(a, kutu, w, h):
    x0, y0, x1, y1 = kutu
    reg = a[y0:y1, x0:x1]
    kan = [np.array(Image.fromarray(reg[:, :, c].astype(np.float32), "F").resize((w, h), Image.BOX)) for c in range(3)]
    q = np.dstack(kan + [np.full((h, w), 255.0)])
    return np.clip(q, 0, 255).astype(np.uint8)


def isle():
    a = yukle()
    dolgu_sil(a.copy())            # (ayni islem asagida cerceve kopyasinda yapilir)
    cikti, meta, ham = {}, {}, {}
    for ad, (kutu, olcek) in CERCEVELER.items():
        x0, y0, x1, y1 = kutu
        src = a
        if ad == "cubuk_patron":
            src = a.copy()
            dolgu_sil(src)
        rgb = src[y0:y1, x0:x1]
        k, cp = kucult_en_keskin(rgb, maske(rgb), (0.0, 0.0), olcek)
        k, cp = kirp(k, cp)
        ham[ad] = k
    pal = ortak.palet_yap(list(ham.values()), PALET_N)
    for ad, k in ham.items():
        cikti[ad] = ortak.palete_oturt(k.copy(), pal)
    for tab in (DUGMELER, OKLAR):
        for ad, (kutu, olcek) in tab.items():
            cikti[ad] = yumusak(a, kutu, olcek)
    cikti["isi_gradyan"] = serit(a, ISI_GRAD, 38, 5)
    dg = serit(a, DOLGU, 139, 5)
    cikti["patron_dolgu"] = dg
    ly = dg[:, :, :3].astype(np.float64) @ np.array([0.30, 0.59, 0.11])
    ly = ly / ly.max()
    g2 = dg.copy()
    for c in range(3):
        g2[:, :, c] = np.clip(ly * 255.0, 0, 255).astype(np.uint8)
    cikti["patron_dolgu_gri"] = g2
    for ad, q in cikti.items():
        meta[ad] = [q.shape[1], q.shape[0]]
    return cikti, meta


def yaz():
    os.makedirs(CIKTI, exist_ok=True)
    cikti, meta = isle()
    for ad, q in cikti.items():
        Image.fromarray(q).save(os.path.join(CIKTI, ad + ".png"))
        print(ad, q.shape[1], "x", q.shape[0])
    # dilim kenar bosluklari (cikis px; sol, ust, sag, alt), kontak sayfasindan olculdu
    meta["dilim"] = DILIM
    # ic (bos / saydam) alan: [x0, y0, x1, y1] cikis px; ortadaki satir ve sutundaki en uzun saydam kosu
    meta["ic"] = {ad: ic_bul(cikti[ad]) for ad in ("cerceve_kare", "cubuk_isi", "cubuk_ince", "cubuk_patron", "panel_skor")}
    json.dump(meta, open(os.path.join(CIKTI, "meta.json"), "w"), indent=1, sort_keys=True)


DILIM = {"cerceve_kare": [7, 7, 7, 7], "cubuk_isi": [6, 0, 6, 0], "cubuk_ince": [7, 0, 7, 0], "panel_skor": [8, 0, 8, 0]}


def kosu(v):
    """bool dizide en uzun True kosusu (bas, son+1)."""
    en, b = (0, 0), None
    for i, x in enumerate(list(v) + [False]):
        if x and b is None:
            b = i
        elif not x and b is not None:
            if i - b > en[1] - en[0]:
                en = (b, i)
            b = None
    return en


def ic_bul(q):
    sa = q[:, :, 3] == 0
    h, w = sa.shape
    x0, x1 = kosu(sa[h // 2])
    y0, y1 = kosu(sa[:, w // 2]) if sa[:, w // 2].any() else (0, h)
    return [int(x0), int(y0), int(x1), int(y1)]


def kontak(dosya):
    cikti, _ = isle()
    Z = 4
    W = 1500
    sh = Image.new("RGBA", (W, 900), (58, 58, 64, 255))
    x, y, hh = 4, 4, 0
    for ad, q in cikti.items():
        g = Image.fromarray(q).resize((q.shape[1] * Z, q.shape[0] * Z), Image.NEAREST)
        if x + g.width > W:
            x, y, hh = 4, y + hh + 8, 0
        sh.alpha_composite(g, (x, y))
        x += g.width + 8
        hh = max(hh, g.height)
    sh.save(dosya)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--kontak":
        kontak(sys.argv[2])
    else:
        yaz()
