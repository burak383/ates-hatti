"""v5.43: kullanicinin esya sayfasi + bitis sahnesi.

Kaynaklar (kaynak/):
  esyalar_kapsul.png  2172x724 siyah zemin; ayni satirda 6 grup x 4 kare (parilti dongusu):
                      kanatli silah kapsulu, saglik kutusu, ekstra can kaski, mavi kalkan kuresi,
                      bomba sandigi, altin kredi
  bitis_sahnesi.png   1672x941 (16:9) oyun bitis sahnesi

Eslesme (oyundaki nesne -> kare grubu):
  silah modulu / ucan kapsul (SilahKapsul)      -> kanatli kapsul   esya_kapsul_0..3
  ikmal sandigi, bekleme hali (ikmal_sandigi.gd) -> bomba sandigi    esya_sandik_0..3
  kalkan kutusu (silah_kutusu.gd, tur 5)         -> kalkan kuresi    esya_kalkan_0..3
  saglik kutusu -> esya_saglik_0..3, ekstra can kaski -> esya_kask_0..3, altin kredi ->
  esya_kredi_0..3 (v5.43: dusman olunce dusen esyalar, oyun/mekanik/dusen_esya.gd)

Islem: kenardan bagli koyu bolge = zemin (alfa 0, yalniz parilti yumusak alfa ile kalir; govde
ici koyu pikseller korunur), ALAN ORTALAMASI (BOX, onceden carpilmis) ile oyun boyutuna kucultulur;
ayni grubun 4 karesi ayni tuval + capa. Kapsulun camindaki tabanca silinir (silah simgesi oyunda
SilahIkon'dan camin icine cizilir).

Cikti: assets/v543/esya/<ad>_N.png + capalar.json ({anahtar: [ox, oy]}),
       assets/v543/bitis/bitis.png (426x240, alan ortalamasi)

    python3 esya_bitis.py
"""
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage

AD = os.path.dirname(os.path.abspath(__file__))
KOK = os.path.abspath(os.path.join(AD, "..", "..", ".."))
KAY = os.path.join(AD, "kaynak")
ESYA_DIR = os.path.join(KOK, "assets/v543/esya")
BITIS_DIR = os.path.join(KOK, "assets/v543/bitis")

# grup: kare merkezleri (kaynak x), capa satiri ay (kaynak y), tuval yarim genislik hw, ust/alt
# (kaynak px), olcek (oyun px / kaynak px). Capa: tuvalin yatay ortasi, `ay` satiri
# (kapsul / kure: cam-orta; sandik: taban).
GRUPLAR = {
    "esya_kapsul": dict(cx=[89, 207, 292, 391], ay=332, hw=70, ust=60, alt=60, ol=0.305),
    "esya_sandik": dict(cx=[1540, 1620, 1698, 1778], ay=372, hw=40, ust=118, alt=14, ol=0.34),
    "esya_kalkan": dict(cx=[1212, 1288, 1360, 1434], ay=332, hw=37, ust=52, alt=52, ol=0.32),
    # v5.43 dusen esyalar (anchor tuvalin orta noktasi): saglik kutusu, ekstra can kaski, altin kredi
    "esya_saglik": dict(cx=[524, 601, 683, 760], ay=332, hw=38, ust=56, alt=56, ol=0.32),
    "esya_kask": dict(cx=[872, 946, 1020, 1092], ay=332, hw=38, ust=56, alt=56, ol=0.32),
    "esya_kredi": dict(cx=[1887, 1962, 2040, 2115], ay=330, hw=38, ust=56, alt=56, ol=0.32),
}
# kapsul camlari (kaynak dikdortgen x0,y0,x1,y1); icindeki tabanca silinir
CAM = [(68, 321, 110, 345), (187, 320, 217, 344), (269, 320, 285, 343), None]


HELI = (238, 12, 330, 62)      # 426x240 resimde helikopter + pervane kutusu (x0, y0, x1, y1)


def zemin_alfa(rgb):
    m = rgb.max(2)
    koyu = m < 28
    lab, _ = ndimage.label(koyu)
    kenar = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    zemin = np.isin(lab, list(kenar))
    # zemindeki parilti: parlakliga bagli yumusak alfa; govde (kenara bagli olmayan) tam opak
    parilti = np.clip((m - 14) * 3.2, 0, 255)
    alfa = np.where(zemin, parilti, 255).astype(np.float32)
    # komsu karenin tuvale tasan parcalarini at: ortadaki bilesenle bagli olmayan her sey silinir
    lab, _ = ndimage.label(ndimage.binary_dilation(alfa > 60, iterations=4))
    w = alfa.shape[1]
    orta = set(np.unique(lab[:, w // 2 - 6:w // 2 + 6])) - {0}
    return np.where(np.isin(lab, list(orta)), alfa, 0).astype(np.float32)


def kucult(rgb, alfa, ol):
    h, w = alfa.shape
    nw, nh = max(1, round(w * ol)), max(1, round(h * ol))
    pre = rgb * (alfa[..., None] / 255.0)
    chans = [np.array(Image.fromarray(pre[..., c]).resize((nw, nh), Image.BOX)) for c in range(3)]
    al = np.array(Image.fromarray(alfa).resize((nw, nh), Image.BOX)) / 255.0
    rgb2 = np.dstack(chans) / np.maximum(al[..., None], 1e-3)
    al = np.where(al < 0.12, 0.0, al)
    out = np.dstack([rgb2.clip(0, 255), al * 255]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def esyalar():
    os.makedirs(ESYA_DIR, exist_ok=True)
    src = np.array(Image.open(os.path.join(KAY, "esyalar_kapsul.png")).convert("RGB")).astype(np.int32)
    for i, c in enumerate(CAM):
        if c is None:
            continue
        x0, y0, x1, y1 = c
        kutu = src[y0:y1, x0:x1]
        kutu[kutu.max(2) > 85] = (6, 22, 40)
    capalar = {}
    for ad, g in GRUPLAR.items():
        for i in range(4):
            cx, ay, hw = g["cx"][i], g["ay"], g["hw"]
            rgb = src[ay - g["ust"]:ay + g["alt"], cx - hw:cx + hw].astype(np.float32)
            im = kucult(rgb, zemin_alfa(rgb), g["ol"])
            im.save(os.path.join(ESYA_DIR, "%s_%d.png" % (ad, i)))
            capalar["%s_%d" % (ad, i)] = [round(im.width / 2), round(g["ust"] * g["ol"])]
        print(ad, im.size, capalar["%s_0" % ad])
    with open(os.path.join(ESYA_DIR, "capalar.json"), "w") as f:
        json.dump(capalar, f, indent=1)


def bitis():
    os.makedirs(BITIS_DIR, exist_ok=True)
    im = Image.open(os.path.join(KAY, "bitis_sahnesi.png")).convert("RGB")
    w, h = im.size
    cw = round(h * 426 / 240)
    x0 = (w - cw) // 2
    im.crop((x0, 0, x0 + cw, h)).resize((426, 240), Image.BOX).save(os.path.join(BITIS_DIR, "bitis.png"))
    # helikopter yama: 426x240 resmin HELI kutusu, kenarlari yumusak alfali; oyunda arka plan
    # uzerine ayni yere konup +-1 px sallanir (kenar 6 px'te solar, kayma gorunmez)
    arka = Image.open(os.path.join(BITIS_DIR, "bitis.png")).convert("RGB")
    x0, y0, x1, y1 = HELI
    yama = np.dstack([np.array(arka.crop(HELI)), np.full((y1 - y0, x1 - x0), 255, np.uint8)]).astype(np.float32)
    yy, xx = np.mgrid[0:y1 - y0, 0:x1 - x0]
    kenar = np.minimum.reduce([xx, yy, x1 - x0 - 1 - xx, y1 - y0 - 1 - yy])
    yama[..., 3] = np.clip((kenar + 1) / 6.0, 0, 1) * 255
    Image.fromarray(yama.astype(np.uint8), "RGBA").save(os.path.join(BITIS_DIR, "heli.png"))
    print("bitis 426x240 + heli", HELI)


if __name__ == "__main__":
    esyalar()
    bitis()
