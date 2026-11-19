"""v5.36: koşuda ayak kayması ölçümü (önce / sonra), her nişan satırı için.

Oyuncu 60 px/s (1 px / fizik karesi) ilerler. Her fizik karesinde gösterilen kareden
yere değen ayağın (en alt opak satırların orta noktası) çapaya göre x'i ölçülür;
dünya x'i = ilerleme + yerel x. Ardışık karelerde zemine değen ve dünya x'i <= 5 px
oynayan ayak bir "temas"tır; kayma = temas boyunca dünya x'inin (maks - min)'i.

  önce : git HEAD (9fbc8ba) karelerindeki 24 kareli koşu, kare = (_kos*3/5) % 24
  sonra: çalışma dizinindeki 40 kare + KosFaz tablosu (oyun/oyuncu/kos_faz.gd)

    AYAK_COMMIT=9fbc8ba python3 ayak_olc.py
"""
import io, json, os, re, subprocess, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ortak import *

commit = os.environ.get("AYAK_COMMIT", "9fbc8ba")     # "önce" sürümü
GRUPLAR = [("kos", "n"), ("kos", "u"), ("kos", "d"), ("kosa", "f"), ("kosa", "u"), ("kosa", "d")]


def git_dosya(yol):
    return subprocess.run(["git", "show", f"{commit}:{yol}"], cwd=KOK, capture_output=True, check=True).stdout


def yukle_eski(anahtar, capalar):
    im = np.array(Image.open(io.BytesIO(git_dosya(f"assets/v57/sprite/{anahtar}.png"))).convert("RGBA"))
    cx, cy = capalar[anahtar]
    t = np.zeros((TH, TW, 4), np.uint8)
    t[CY - cy:CY - cy + im.shape[0], CX - cx:CX - cx + im.shape[1]] = im
    return t


def yukle_yeni(anahtar, capalar):
    im = np.array(Image.open(os.path.join(UST_DIR, anahtar + ".png")).convert("RGBA"))
    cx, cy = capalar[anahtar]
    t = np.zeros((TH, TW, 4), np.uint8)
    t[CY - cy:CY - cy + im.shape[0], CX - cx:CX - cx + im.shape[1]] = im
    return t


def foot(a):
    """Tüm zemine değen ayaklar (en alt iki satırdaki ayrı kümeler) -> x listesi."""
    op = a[:, :, 3] > 0
    ys = np.nonzero(op.any(axis=1))[0]
    if len(ys) == 0 or ys.max() < ZEMIN - 1:
        return []
    cols = op[ys.max() - 1:ys.max() + 1].any(axis=0)
    xs = np.nonzero(cols)[0]
    # ayrı kümeler (aralarında >= 3 boş sütun)
    out, bas, onc = [], xs[0], xs[0]
    for x in xs[1:]:
        if x - onc > 3:
            out.append((bas + onc) / 2.0 - CX)
            bas = x
        onc = x
    out.append((bas + onc) / 2.0 - CX)
    return out


def kayma(ayaklar):
    """ayaklar[i] = i. fizik karesindeki dünya x listesi. Temas: ardışık karelerde en yakın ayak <= 5 px."""
    temaslar = []
    aktif = []       # [son x, min, max, uzunluk]
    for ws in ayaklar:
        yeni = []
        for w in ws:
            eslesen = None
            for t in aktif:
                if abs(w - t[0]) <= 5 and (eslesen is None or abs(w - t[0]) < abs(w - eslesen[0])):
                    eslesen = t
            if eslesen is not None:
                eslesen[0] = w
                eslesen[1] = min(eslesen[1], w)
                eslesen[2] = max(eslesen[2], w)
                eslesen[3] += 1
                yeni.append(eslesen)
            else:
                yeni.append([w, w, w, 1])
        for t in aktif:
            if t not in yeni:
                temaslar.append(t)
        aktif = yeni
    temaslar += aktif
    return [(t[2] - t[1], t[3]) for t in temaslar if t[3] >= 5]


def rapor(ad, kareler, esle, n):
    ayaklar = []
    for adim in range(n):
        ayaklar.append([adim + x for x in foot(kareler[esle(adim)])])
    s = kayma(ayaklar)
    # ilk ve son temas kesik olabilir: baştan 1 döngü at
    s = s[1:-1] if len(s) > 3 else s
    return max(k for k, _ in s), sum(k for k, _ in s) / len(s), len(s)


if __name__ == "__main__":
    capa_eski = json.loads(git_dosya("assets/v57/sprite/capalar.json"))
    capa_yeni = json.load(open(os.path.join(UST_DIR, "capalar.json")))
    dongu = json.load(open(os.path.join(os.environ.get("BACAK", ""), "dongu.json")))["dongu"] if os.environ.get("BACAK") else None
    if dongu is None:
        gd = open(os.path.join(KOK, "oyun/oyuncu/kos_faz.gd")).read()
        dongu = [int(v) for v in re.search(r"const IDX := \[([^\]]*)\]", gd).group(1).split(",")]
    print("satır      | önce: maks / ort kayma (px)  | sonra: maks / ort kayma (px)")
    for tur, sat in GRUPLAR:
        eski = [yukle_eski(f"pg_{tur}_{sat}_{i}_0", capa_eski) for i in range(24)]
        yeni = [yukle_yeni(f"pg_{tur}_{sat}_{i}_0", capa_yeni) for i in range(40)]
        e = rapor("eski", eski, lambda a: (a * 3 // 5) % 24, 240)
        y = rapor("yeni", yeni, lambda a: dongu[a % len(dongu)], 52 * 5)
        print(f"{tur:5s} {sat}    | {e[0]:5.1f} / {e[1]:5.1f} ({e[2]} temas)   | {y[0]:5.1f} / {y[1]:5.1f} ({y[2]} temas)")
