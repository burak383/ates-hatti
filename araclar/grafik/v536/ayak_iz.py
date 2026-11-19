"""v5.36: oyun içi (--trace) kaydından ayak kayması ölçümü.

    ATES_OYUNCU_IZ=IZ.csv godot --headless --fixed-fps 60 --path . -- --bolum 1 --sessiz --god \\
        --dusmansiz --input GIRDI.txt --frames 400
    python3 ayak_iz.py IZ.csv [IZ2.csv ...]

IZ.csv sütunları: frame,px,kare,sola,sprite_x,yerde,durum (OyuncuGorunum yazar). Her karede oyuncunun dünya x'i (px) ve
çizilen kare (anahtar) bellidir; yere değen ayağın dünya x'i = px + sprite_x + (+/-)yerel x
(sola bakarken ayna). Koşu karelerinde (pg_kos*) temas başına kayma (maks - min) yazılır.
"""
import csv, json, os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ortak import *
from ayak_olc import foot, kayma, yukle_yeni, yukle_eski, git_dosya

ESKI = os.environ.get("AYAK_ESKI")      # git sürümü: o sürümün kareleriyle ölç (ayak_olc.commit)
capa = json.loads(git_dosya("assets/v57/sprite/capalar.json")) if ESKI else json.load(open(os.path.join(UST_DIR, "capalar.json")))
onbellek = {}


def ayaklar(anahtar):
    if anahtar not in onbellek:
        onbellek[anahtar] = foot((yukle_eski if ESKI else yukle_yeni)(anahtar, capa)) if anahtar in capa else []
    return onbellek[anahtar]


for yol in sys.argv[1:]:
    satirlar = list(csv.DictReader(open(yol)))
    dizi = []
    onceki_sola = None
    for r in satirlar:
        if onceki_sola is not None and r["sola"] != onceki_sola:
            dizi.append(None)    # yön değişti: parça biter
        onceki_sola = r["sola"]
        a = r["kare"]
        if not a.startswith(("pg_kos_", "pg_kosa_")) or r["durum"] != "oyun" or r["yerde"] != "1":
            dizi.append(None)    # koşu dışı kare: parça biter
            continue
        s = -1.0 if r["sola"] == "1" else 1.0
        dizi.append([float(r["px"]) + float(r["sprite_x"]) + s * x for x in ayaklar(a)])
    # koşu dışı karelerle bölünmüş parçalar ayrı ayrı ölçülür
    parca, hepsi = [], []
    for d in dizi + [None]:
        if d is not None:
            parca.append(d)
        elif parca:
            if len(parca) > 60:
                hepsi += kayma(parca[10:-10])
                if os.environ.get("AYRINTI"):
                    print("  temaslar:", [(round(a, 1), b) for a, b in kayma(parca[10:-10])])
            parca = []
    if not hepsi:
        print(os.path.basename(yol), "ölçülecek koşu yok")
        continue
    k = [x for x, _ in hepsi]
    print(f"{os.path.basename(yol):12s} temas {len(k):3d}  maks kayma {max(k):.1f} px  ort {sum(k) / len(k):.2f} px  (karesi: {satirlar[len(satirlar) // 2]['kare']})")
