"""v5.45: oyun ici (ATES_OYUNCU_IZ) kaydindan ayak kaymasi olcumu.

    ATES_OYUNCU_IZ=IZ.csv godot --headless --fixed-fps 60 --path . -- --bolum 1 --sessiz --god --dusmansiz \\
        --input GIRDI.txt --frames 700
    python3 ayak_oyun.py IZ.csv [IZ2.csv ...]

IZ.csv: frame,px,kare,sola,sprite_x,yerde,durum,... (OyuncuGorunum yazar). Her karede cizilen karenin zemine degen
ayaklarinin dunya x'i = px + sprite_x + (+/-) yerel x (sola bakarken ayna). Ardisik karelerde en yakin ayak (<= 5 px) bir
temastir; kayma = temas boyunca dunya x'inin (maks - min)'i. Yalniz yerde kosu (pg_kos*) kareleri, >= 60 karelik parcalar.
"""
import csv
import json
import os
import sys

import numpy as np
from PIL import Image

AD = os.path.dirname(os.path.abspath(__file__))
KOK = os.path.abspath(os.path.join(AD, "..", "..", ".."))
D = os.path.join(KOK, "assets/v545/oyuncu")
HARITA = json.load(open(os.path.join(D, "harita.json")))
CAPA = json.load(open(os.path.join(D, "capalar.json")))
onbellek = {}


def ayaklar(anahtar):
    if anahtar in onbellek:
        return onbellek[anahtar]
    ham = HARITA.get(anahtar)
    if ham is None:
        onbellek[anahtar] = []
        return []
    a = np.array(Image.open(os.path.join(D, ham + ".png")).convert("RGBA"))
    cp = CAPA[ham]
    op = a[:, :, 3] > 0
    b = np.where(op.any(1))[0].max()
    sub = op[max(0, b - 7):b + 1]
    xs = np.nonzero(sub.any(0))[0]
    kum, bas, onc = [], xs[0], xs[0]
    for x in xs[1:]:
        if x - onc > 2:
            kum.append((bas, onc))
            bas = x
        onc = x
    kum.append((bas, onc))
    out = []
    for c0, c1 in kum:
        ys = np.nonzero(op[:, c0:c1 + 1].any(1))[0].max()
        if int(ys + 1 - cp[1] - 18) >= -1:
            out.append((c0 + c1) / 2.0 + 0.5 - cp[0])
    onbellek[anahtar] = out
    return out


def kayma(dizi, esik=5):
    aktif, bit = [], []
    for ws in dizi:
        yeni = []
        for w in ws:
            e = None
            for t in aktif:
                if abs(w - t[0]) <= esik and (e is None or abs(w - t[0]) < abs(w - e[0])):
                    e = t
            if e is not None:
                e[0] = w
                e[1] = min(e[1], w)
                e[2] = max(e[2], w)
                e[3] += 1
                yeni.append(e)
            else:
                yeni.append([w, w, w, 1])
        for t in aktif:
            if t not in yeni:
                bit.append(t)
        aktif = yeni
    bit += aktif
    return [(t[2] - t[1], t[3]) for t in bit if t[3] >= 3]


for yol in sys.argv[1:]:
    satirlar = list(csv.DictReader(open(yol)))
    dizi, parca, hepsi = [], [], []
    onceki = None
    for r in satirlar + [None]:
        gecerli = r is not None and r["kare"].startswith(("pg_kos_", "pg_kosa_")) and r["durum"] == "oyun" and r["yerde"] == "1"
        if gecerli and onceki is not None and r["sola"] != onceki:
            gecerli = False
        if gecerli:
            s = -1.0 if r["sola"] == "1" else 1.0
            parca.append([float(r["px"]) + float(r["sprite_x"]) + s * x for x in ayaklar(r["kare"])])
            onceki = r["sola"]
        else:
            if len(parca) > 60:
                hepsi += kayma(parca[10:-10])[1:-1]
            parca = []
            onceki = r["sola"] if r is not None else None
    if not hepsi:
        print(os.path.basename(yol), "olculecek kosu yok")
        continue
    k = [x for x, _ in hepsi]
    print("%s temas %d, maks kayma %.1f px, ort %.2f px (kare ornegi: %s)" % (
        os.path.basename(yol), len(k), max(k), sum(k) / len(k), satirlar[len(satirlar) // 2]["kare"]))
