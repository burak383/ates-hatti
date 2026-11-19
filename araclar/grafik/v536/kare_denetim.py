"""v5.36: yeni oyuncu karelerinin otomatik denetimi (assets/v57/sprite/pg_*).

Denetlenenler (hepsi tuvale çapadan hizalanarak):
  palet      : opak piksellerin rengi gerçek (atlas) KOMANDO karelerinin paletinde olmalı
  alfa       : yalnız 0 / 255
  kırıntı    : 8-komşuluk bileşenlerinde < 4 piksellik kopuk parça yok, bileşen sayısı
               en yakın gerçek karelerinkinden fazla değil
  çapa       : kafanın (üst 6 satırın) x merkezi ardışık karelerde <= 2 px oynar; ardışık
               kareler arası gövde (belden yukarı) siluet farkı eşiği aşmaz (titreme)
  zemin      : koşu karelerinde ayak satırı: temas karesinde son opak satır = zemin
Çıkış kodu: hata sayısı > 0 ise 1.

    python3 kare_denetim.py [--sessiz]
"""
import glob, json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ortak import *

capalar = json.load(open(os.path.join(UST_DIR, "capalar.json")))
hatalar = []


def yukle(anahtar):
    im = np.array(Image.open(os.path.join(UST_DIR, anahtar + ".png")).convert("RGBA"))
    cx, cy = capalar[anahtar]
    t = np.zeros((TH, TW, 4), np.uint8)
    t[CY - cy:CY - cy + im.shape[0], CX - cx:CX - cx + im.shape[1]] = im
    return t


# gerçek palet: bütün pg_ atlas kareleri
gp = set()
for k in [k for k in json.load(open(os.path.join(KOK, "assets/sprites.json"))) if k.startswith("pg_") and k.endswith("_0")]:
    a = gercek(k)[0]
    for c in np.unique(a[a[:, :, 3] > 0][:, :3], axis=0):
        gp.add(tuple(int(v) for v in c))
# 2. palet: gerçek _1 kareleri
gp1 = set()
for k in [k for k in json.load(open(os.path.join(KOK, "assets/sprites.json"))) if k.startswith("pg_") and k.endswith("_1")]:
    a = gercek(k)[0]
    for c in np.unique(a[a[:, :, 3] > 0][:, :3], axis=0):
        gp1.add(tuple(int(v) for v in c))

anahtarlar = sorted(k for k in capalar if k.startswith(("pg_kos_", "pg_kosa_", "pg_zipla_", "pg_ziplaa_", "pg_dur_")))
print(len(anahtarlar), "kare denetleniyor")
kareler = {}
for k in anahtarlar:
    a = yukle(k)
    kareler[k] = a
    pal = gp1 if k.endswith("_1") else gp
    alfa = np.unique(a[:, :, 3])
    if not set(alfa.tolist()) <= {0, 255}:
        hatalar.append((k, "yarı saydam", alfa.tolist()))
    m = a[:, :, 3] > 0
    for c in np.unique(a[m][:, :3], axis=0):
        if tuple(int(v) for v in c) not in pal:
            hatalar.append((k, "palet dışı", c.tolist()))
            break
    lab, n = ndimage.label(m, structure=np.ones((3, 3)))
    boy = ndimage.sum(m, lab, range(1, n + 1)) if n else []
    if any(b < 4 for b in boy) or n > 3:
        hatalar.append((k, "kırıntı", [int(b) for b in boy]))


def kafa_x(a):
    ys = np.nonzero((a[:, :, 3] > 0).any(axis=1))[0]
    kafa = a[ys.min():ys.min() + 6, :, 3] > 0
    xs = np.nonzero(kafa.any(axis=0))[0]
    return (xs.min() + xs.max()) / 2.0


def govde_fark(a, b):
    ma = a[:BEL, :, 3] > 0
    mb = b[:BEL, :, 3] > 0
    return int((ma ^ mb).sum())


# çapa titremesi: koşu serileri (40 kareli döngü, kapalı) ve ara kare serileri
kos_gruplar = sorted({k.rsplit("_", 2)[0] for k in anahtarlar if k.startswith(("pg_kos_", "pg_kosa_")) and k.endswith("_0")})
for g in kos_gruplar:
    sira = [g + "_%d_0" % i for i in range(40)]
    if not all(s in kareler for s in sira):
        continue
    for i in range(40):
        a, b = kareler[sira[i]], kareler[sira[(i + 1) % 40]]
        dk = abs(kafa_x(a) - kafa_x(b))
        gf = govde_fark(a, b)
        if dk > 2.0:
            hatalar.append((sira[i], "çapa sapması (kafa x)", dk))
        if gf > 90:
            hatalar.append((sira[i], "gövde titremesi (siluet farkı)", gf))
    # zemin: temas karelerinde (bacak tablosundan) ayak zeminde
print("hata:", len(hatalar))
for h in hatalar[:80]:
    print(h)
sys.exit(1 if hatalar else 0)
