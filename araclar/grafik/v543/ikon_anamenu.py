"""v5.42: kullanicinin silah simgeleri + ana menu gorselleri.

Kaynaklar (kaynak/):
  silah_ikon_anamenu_hd.png  2172x724: ust bant (y<170) 9 bilim kurgu silah simgesi, alt bant
                             (y>=172) asker + kale ana menu gorseli
  silah_ikon_gercekci.png    2172x724: gercekci simgeler (tabanca, pompali, taarruz tufegi,
                             keskin nisanci, RPG, el bombasi, bicak)
  kizil_ay_arkaplan.png      1672x941: kizil ay ve kale, karaktersiz 16:9 arka plan

Cikti:
  assets/v543/silah/<simge>.png (HUD 32x16 kutu), <simge>_s.png (magaza 24x10 kutu)
                                 siyah zemin -> saydam (kenardan tasan siyah bolge alfa 0, silahin
                                 ici koyu pikseller korunur), ALAN ORTALAMASI ile kucultulur,
                                 alfa 0/255'e yuvarlanir (nearest ile keskin durur)
  assets/v543/menu/ay.png        426x240 (oyun cozunurlugu), ana menu arka plani
  assets/v543/menu/giris.png     944x240: asker + kale seridi, yuksekligi oyun yuksekligine
                                 sigdirilmis; baslik ekraninda yavasca kaydirilir

Eslesme (SilahIkon.SILAH anahtari -> kaynak):
  normal   -> gercekci 3 (taarruz tufegi)      yayilim -> gercekci 2 (pompali)
  roket    -> gercekci 5 (RPG)                 hizli   -> bilim kurgu 2 (turuncu kasnakli)
  gudumlu  -> bilim kurgu 4 (yesil)            alev    -> bilim kurgu 5 (sari alev atar)
  lazer    -> bilim kurgu 8 (mavi)
  Eslesmeyenler (kullanilmadi): bilim kurgu 7 (mor enerji), 9 (pembe agir); gercekci 1 tabanca,
  4 keskin nisanci, 6 el bombasi (oyuncuda bomba yok), 7 bicak. simsek / sekme eski desenle kalir.

    python3 ikon_anamenu.py
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage

AD = os.path.dirname(os.path.abspath(__file__))
KOK = os.path.abspath(os.path.join(AD, "..", "..", ".."))
KAY = os.path.join(AD, "kaynak")
SILAH_DIR = os.path.join(KOK, "assets/v543/silah")
MENU_DIR = os.path.join(KOK, "assets/v543/menu")

# simge: (kaynak dosya, sira 1..9)
ESLESME = {
    "normal": ("silah_ikon_gercekci.png", 3),
    "yayilim": ("silah_ikon_gercekci.png", 2),
    "roket": ("silah_ikon_gercekci.png", 5),
    "hizli": ("silah_ikon_anamenu_hd.png", 2),
    "gudumlu": ("silah_ikon_anamenu_hd.png", 4),
    "alev": ("silah_ikon_anamenu_hd.png", 5),
    "lazer": ("silah_ikon_anamenu_hd.png", 8),
}
KUTU = (32, 16)       # HUD: en cok genislik, yukseklik (oyun pikseli); en-boy orani korunur
KUTU_S = (24, 10)     # magaza listesi satiri (satir adimi 11,5 px)
BAND_Y = 170          # simge bandi siyah, alt bant 172'de baslar


def bantlar(im, esik=40):
    m = im.max(2) > esik
    cols = m.any(0)
    out, s = [], None
    for x, c in enumerate(cols):
        if c and s is None:
            s = x
        if not c and s is not None:
            out.append([s, x])
            s = None
    if s is not None:
        out.append([s, len(cols)])
    mg = []
    for r in out:
        if mg and r[0] - mg[-1][1] < 14:
            mg[-1][1] = r[1]
        else:
            mg.append(r)
    return mg


def kes(im, sira, ust_bant):
    """`sira`. simgeyi (1 tabanli) kirpar; (RGB, alfa) doner."""
    band = im[:BAND_Y] if ust_bant else im
    a, b = bantlar(band)[sira - 1]
    c = band[:, a:b]
    ys = np.where((c.max(2) > 40).any(1))[0]
    c = c[ys.min():ys.max() + 1]
    # kenardan bagli koyu bolge = zemin
    koyu = c.max(2) < 28
    lab, _ = ndimage.label(koyu)
    kenar = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    zemin = np.isin(lab, list(kenar))
    alfa = np.where(zemin, 0, 255).astype(np.uint8)
    return c.astype(np.uint8), alfa


def kucult(rgb, alfa, kutu):
    h, w = alfa.shape
    k = min(kutu[0] / w, kutu[1] / h)
    nw, nh = max(1, round(w * k)), max(1, round(h * k))
    # onceden carpilmis alfa ile alan ortalamasi (BOX): kenar rengi siyaha kaymaz
    pre = Image.fromarray((rgb.astype(np.float32) * (alfa[..., None] / 255.0)).astype(np.uint8))
    pre = np.array(pre.resize((nw, nh), Image.BOX)).astype(np.float32)
    al = np.array(Image.fromarray(alfa).resize((nw, nh), Image.BOX)).astype(np.float32) / 255.0
    keep = al > 0.4
    rgb2 = np.where(keep[..., None], pre / np.maximum(al[..., None], 1e-3), 0).clip(0, 255)
    out = np.dstack([rgb2, keep * 255]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def simgeler():
    os.makedirs(SILAH_DIR, exist_ok=True)
    onbellek = {}
    for ad, (dosya, sira) in ESLESME.items():
        if dosya not in onbellek:
            onbellek[dosya] = np.array(Image.open(os.path.join(KAY, dosya)).convert("RGB")).astype(int)
        rgb, alfa = kes(onbellek[dosya], sira, "anamenu" in dosya)
        im = kucult(rgb, alfa, KUTU)
        im.save(os.path.join(SILAH_DIR, ad + ".png"))
        kucult(rgb, alfa, KUTU_S).save(os.path.join(SILAH_DIR, ad + "_s.png"))
        print(ad, im.size)


def menu():
    os.makedirs(MENU_DIR, exist_ok=True)
    ay = Image.open(os.path.join(KAY, "kizil_ay_arkaplan.png")).convert("RGB")
    w, h = ay.size
    cw = round(h * 426 / 240)           # 16:9'a yakin kirp (en fazla birkac piksel)
    x0 = (w - cw) // 2
    ay.crop((x0, 0, x0 + cw, h)).resize((426, 240), Image.BOX).save(os.path.join(MENU_DIR, "ay.png"))
    hd = Image.open(os.path.join(KAY, "silah_ikon_anamenu_hd.png")).convert("RGB")
    alt = hd.crop((0, 172, hd.width, hd.height))
    nw = round(alt.width * 240 / alt.height)
    alt.resize((nw, 240), Image.BOX).save(os.path.join(MENU_DIR, "giris.png"))
    print("menu", nw)


if __name__ == "__main__":
    simgeler()
    menu()
