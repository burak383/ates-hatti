"""v5.31: oyuncunun (KOMANDO, pg) koşu kareleri 8 -> 24.

Ara kareler RIFE (rife-ncnn-vulkan, model rife-v4.6) ile üretilir. Piksel
sanatında RIFE hızlı bacak hareketini eritir, bu yüzden "karma" yöntem:
belin üstü (gövde, kollar, silah) RIFE ara karesinden, belin altı (bacaklar)
en yakın gerçek kareden alınır; gövdenin inip kalkması bacaklara da uygulanır.
Sonuç kaynak paletine oturtulur, tek kalan pikseller atılır.

Kaynak: assets/sprites.png + sprites.json (pg_kos_<satır>_<i>_<palet>,
pg_kosa_...). Çıktı: assets/v57/sprite/<anahtar>.png ve capalar.json
(Sprites.ust katmanı atlası ezer). OyuncuGorunum 24 kareyi okur.

    python3 kosu_ara_kare.py [--rife DIZIN] [--onizle DIZIN]
"""
import argparse, json, os, subprocess, tempfile
import numpy as np
from PIL import Image
from scipy import ndimage

KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
SATIRLAR = ["n", "f", "u", "y", "d", "a"]
TURLER = ["kos", "kosa"]
K = 3                     # her iki gerçek kare arasına K-1 ara kare
S = 6                     # RIFE için büyütme
BG = np.array([255, 0, 255])

ap = argparse.ArgumentParser()
ap.add_argument("--rife", default="/home/claude/rife/rife-ncnn-vulkan-20221029-ubuntu")
ap.add_argument("--onizle", default="")
arg = ap.parse_args()

atlas = Image.open(os.path.join(KOK, "assets/sprites.png")).convert("RGBA")
idx = json.load(open(os.path.join(KOK, "assets/sprites.json")))
ust_dir = os.path.join(KOK, "assets/v57/sprite")
capa_yol = os.path.join(ust_dir, "capalar.json")
capalar = json.load(open(capa_yol))
tmp = tempfile.mkdtemp()


def kare(key):
    x, y, w, h, ox, oy = idx[key]
    return atlas.crop((x, y, x + w, y + h)), ox, oy


def tuvale(frames):
    sol = max(f[1] for f in frames); sag = max(f[0].width - f[1] for f in frames)
    yuk = max(f[2] for f in frames); alt = max(f[0].height - f[2] for f in frames)
    W, H = sol + sag, yuk + alt
    out = []
    for im, ox, oy in frames:
        c = Image.new("RGBA", (W, H), (0, 0, 0, 0)); c.paste(im, (sol - ox, yuk - oy)); out.append(np.array(c))
    return out, sol, yuk


def rife(a, b, t, W, H):
    yollar = []
    for i, f in enumerate((a, b)):
        bg = np.where(f[:, :, 3:4] > 0, f[:, :, :3], BG).astype(np.uint8)
        p = f"{tmp}/g{i}.png"
        Image.fromarray(bg).resize((W * S, H * S), Image.NEAREST).save(p); yollar.append(p)
    o = f"{tmp}/o.png"
    subprocess.run([f"{arg.rife}/rife-ncnn-vulkan", "-0", yollar[0], "-1", yollar[1], "-o", o,
                    "-s", str(t), "-m", f"{arg.rife}/rife-v4.6"], check=True, capture_output=True)
    return np.array(Image.open(o).convert("RGB")).astype(int)[S // 2::S, S // 2::S][:H, :W]


def palete(rgb, pal):
    dbg = np.abs(rgb - BG).sum(axis=2)
    d = ((rgb[:, :, None, :] - pal[None, None, :, :]) ** 2).sum(axis=3)
    out = np.dstack([pal[d.argmin(axis=2)], np.where(dbg < 160, 0, 255)]).astype(np.uint8)
    return out


def temizle(a):
    op = a[:, :, 3] > 0
    lab, n = ndimage.label(op, structure=np.ones((3, 3)))
    if n > 1:
        sizes = ndimage.sum(op, lab, range(1, n + 1))
        for i, s in enumerate(sizes, 1):
            if s < 6:
                op[lab == i] = False
    nb = ndimage.convolve(op.astype(int), np.ones((3, 3)), mode="constant") - op
    op[(nb <= 1) & op] = False
    a = a.copy(); a[:, :, 3] = np.where(op, 255, 0)
    return a


def ust_satir(a):
    return int(np.argmax(a[:, :, 3].any(axis=1)))


def kaydet(key, a, cx, cy):
    ys, xs = np.nonzero(a[:, :, 3])
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    Image.fromarray(a[y0:y1, x0:x1]).save(os.path.join(ust_dir, key + ".png"))
    capalar[key] = [int(cx - x0), int(cy - y0)]


onizle = []
for tur in TURLER:
    for sat in SATIRLAR:
        f0 = [kare(f"pg_{tur}_{sat}_{i}_0") for i in range(8)]
        f1 = [kare(f"pg_{tur}_{sat}_{i}_1") for i in range(8)]
        O0, cx, cy = tuvale(f0)
        O1, _, _ = tuvale(f1)
        H, W = O0[0].shape[:2]
        bel = cy - 2
        pal = np.unique(np.concatenate([o.reshape(-1, 4) for o in O0]), axis=0)
        pal = pal[pal[:, 3] > 0][:, :3].astype(int)
        # 1. oyuncu paleti: aynı pikseldeki renk eşlemesi
        es = {}
        for a, b in zip(O0, O1):
            m = a[:, :, 3] > 0
            for c0, c1 in zip(a[m][:, :3], b[m][:, :3]):
                es[tuple(c0)] = tuple(c1)
        seri = []
        for i in range(8):
            for j in range(K):
                if j == 0:
                    r = O0[i].copy()
                else:
                    a, b = O0[i], O0[(i + 1) % 8]
                    r = temizle(palete(rife(a, b, j / K, W, H), pal))
                    # iki gerçek karenin 2 px yakınında olmayan piksel kaçak lekedir
                    yakin = ndimage.binary_dilation((a[:, :, 3] > 0) | (b[:, :, 3] > 0), iterations=2)
                    r[~yakin, 3] = 0
                    kaynak = a if j * 2 < K else b
                    dy = ust_satir(r) - ust_satir(kaynak)
                    bac = np.roll(kaynak, dy, axis=0)
                    r[bel:] = bac[bel:]
                seri.append(r)
        for n, r in enumerate(seri):
            kaydet(f"pg_{tur}_{sat}_{n}_0", r, cx, cy)
            r1 = r.copy()
            m = r1[:, :, 3] > 0
            r1[m, :3] = [es.get(tuple(c), tuple(c)) for c in r1[m][:, :3]]
            kaydet(f"pg_{tur}_{sat}_{n}_1", r1, cx, cy)
        onizle.append(seri)
        print(tur, sat, "tamam")

json.dump(capalar, open(capa_yol, "w"), indent=1, sort_keys=True)
if arg.onizle:
    os.makedirs(arg.onizle, exist_ok=True)
    H, W = onizle[0][0].shape[:2]
    for g, seri in enumerate(onizle):
        s = Image.new("RGBA", (W * 24, H), (40, 44, 60, 255))
        for n, r in enumerate(seri):
            im = Image.fromarray(r); s.paste(im, (n * W, 0), im)
        s.resize((s.width * 3, s.height * 3), Image.NEAREST).save(os.path.join(arg.onizle, f"seri_{g:02d}.png"))
