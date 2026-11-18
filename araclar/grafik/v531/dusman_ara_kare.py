"""v5.32: düşman koşu / uçma / pike döngüleri 3 katına (ara kareyle).

Yöntem oyuncunun koşusundakiyle aynı (kosu_ara_kare.py): iki gerçek kare
magenta zemine konup 6x büyütülür, RIFE (rife-ncnn-vulkan, model rife-v4.6)
ara kareyi üretir, geri küçültülüp kaynak paletine oturtulur, lekeler
temizlenir, iki gerçek karenin 2 px yakınında olmayan pikseller atılır.

  karma : yürüyen düşman (kos). Belin üstü RIFE ara karesinden, belin altı en
          yakın gerçek kareden (gövdenin inip kalkması bacaklara da uygulanır).
  tam   : uçanlar (uc, pike). Bütün gövde RIFE ara karesi.

Aynı çizimin yeniden renklendirilmiş setleri (c k m o t u x z kos; c k m t z
uc/pike) için ara kareler yalnız referans sette üretilir, diğer setlere gerçek
karelerden çıkarılan renk eşlemesiyle aktarılır.

Kaynak: assets/sprites.png + sprites.json (<set>_kos_<i>, <set>_uc_<i>,
<set>_pike_<i>). Çıktı: assets/v57/sprite/<anahtar>.png + capalar.json
(Sprites.ust katmanı atlası ezer); yeni anahtarlar <set>_<tur>_0 ... 3n-1.

    python3 dusman_ara_kare.py [--grup kos|n|uc|pike|hepsi] [--onizle DIZIN]
"""
import argparse, collections, json, os, subprocess, tempfile
import numpy as np
from PIL import Image
from scipy import ndimage

KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
K = 3
S = 6
BG = np.array([255, 0, 255])

# NOT: c k m t z (kırık dönüş kareleri) ve u (dönen gemi) uc/pike dizileri RIFE ile
# bozuk çıktığı için gruplarda yok; onlar 8 kare kalır.
# (başlık, referans set, setler, tür, kare sayısı, mod, bel satırı (çapaya göre))
GRUPLAR = [
    ("kos", "c", "ckmotuxz", "kos", 11, "karma", 0),
    ("n", "n", "n", "kos", 10, "karma", 0),
    ("uc_o", "o", "o", "uc", 8, "tam", 0),
    ("uc_x", "x", "x", "uc", 8, "tam", 0),
    ("pike_o", "o", "o", "pike", 8, "tam", 0),
    ("pike_x", "x", "x", "pike", 8, "tam", 0),
]

ap = argparse.ArgumentParser()
ap.add_argument("--rife", default="/home/claude/rife/rife-ncnn-vulkan-20221029-ubuntu")
ap.add_argument("--grup", default="hepsi")
ap.add_argument("--onizle", default="")
ap.add_argument("--bel", type=int, default=None, help="bel satırını geçersiz kıl (çapaya göre)")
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


def palete(rgb, pal, a=None, b=None):
    """En yakın palet rengi. a/b verilirse bir renk yalnız o rengin iki gerçek
    karede 2 px çevresinde bulunduğu pikselde seçilebilir (mor/yeşil saçak olmasın)."""
    dbg = np.abs(rgb - BG).sum(axis=2)
    d = ((rgb[:, :, None, :] - pal[None, None, :, :]) ** 2).astype(float).sum(axis=3)
    if a is not None:
        for k, c in enumerate(pal):
            var = ((a[:, :, :3] == c).all(axis=2) & (a[:, :, 3] > 0)) | ((b[:, :, :3] == c).all(axis=2) & (b[:, :, 3] > 0))
            d[:, :, k] += np.where(ndimage.binary_dilation(var, iterations=2), 0, 1e6)
    return np.dstack([pal[d.argmin(axis=2)], np.where(dbg < 160, 0, 255)]).astype(np.uint8)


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


def renk_esle(ref, hedef):
    """Referans karelerden hedef set karelerine renk -> renk sözlüğü (en sık eşleşme)."""
    sayac = collections.defaultdict(collections.Counter)
    for a, b in zip(ref, hedef):
        m = (a[:, :, 3] > 0) & (b[:, :, 3] > 0)
        for c0, c1 in zip(a[m][:, :3], b[m][:, :3]):
            sayac[tuple(c0)][tuple(c1)] += 1
    return {k: v.most_common(1)[0][0] for k, v in sayac.items()}


def aktar(r, es):
    r1 = r.copy()
    m = r1[:, :, 3] > 0
    anahtarlar = np.array(list(es.keys()))
    for p in np.argwhere(m):
        c = tuple(r1[p[0], p[1], :3])
        if c not in es:
            c = tuple(anahtarlar[((anahtarlar - np.array(c)) ** 2).sum(axis=1).argmin()])
        r1[p[0], p[1], :3] = es[c]
    return r1


onizle = []
for baslik, ref, setler, tur, N, mod, bel_ofs in GRUPLAR:
    if arg.grup not in ("hepsi", baslik):
        continue
    if arg.bel is not None:
        bel_ofs = arg.bel
    f0 = [kare(f"{ref}_{tur}_{i}") for i in range(N)]
    O0, cx, cy = tuvale(f0)
    H, W = O0[0].shape[:2]
    bel = cy + bel_ofs
    pal = np.unique(np.concatenate([o.reshape(-1, 4) for o in O0]), axis=0)
    pal = pal[pal[:, 3] > 0][:, :3].astype(int)
    seri = []
    for i in range(N):
        for j in range(K):
            if j == 0:
                r = O0[i].copy()
            else:
                a, b = O0[i], O0[(i + 1) % N]
                r = temizle(palete(rife(a, b, j / K, W, H), pal, a, b))
                yakin = ndimage.binary_dilation((a[:, :, 3] > 0) | (b[:, :, 3] > 0), iterations=2)
                r[~yakin, 3] = 0
                if mod == "karma":
                    kaynak = a if j * 2 < K else b
                    dy = ust_satir(r) - ust_satir(kaynak)
                    bac = np.roll(kaynak, dy, axis=0)
                    r[bel:] = bac[bel:]
            seri.append(r)
    for s in setler:
        if s == ref:
            es = None
        else:
            fs, _, _ = tuvale([kare(f"{s}_{tur}_{i}") for i in range(N)])
            es = renk_esle(O0, fs)
            ger = [kare(f"{s}_{tur}_{i}") for i in range(N)]
            O_s, _, _ = tuvale(ger)
        for n, r in enumerate(seri):
            if es is None:
                kaydet(f"{s}_{tur}_{n}", r, cx, cy)
            else:
                kaydet(f"{s}_{tur}_{n}", O_s[n // K] if n % K == 0 else aktar(r, es), cx, cy)
        print(baslik, s, "tamam", len(seri), "kare", flush=True)
    onizle.append((baslik, seri))
    json.dump(capalar, open(capa_yol, "w"), indent=1, sort_keys=True)

if arg.onizle:
    os.makedirs(arg.onizle, exist_ok=True)
    for baslik, seri in onizle:
        H, W = seri[0].shape[:2]
        sut = 11
        sat = (len(seri) + sut - 1) // sut
        s = Image.new("RGBA", (W * sut, H * sat), (40, 44, 60, 255))
        for n, r in enumerate(seri):
            im = Image.fromarray(r); s.paste(im, ((n % sut) * W, (n // sut) * H), im)
        s.resize((s.width * 3, s.height * 3), Image.NEAREST).save(os.path.join(arg.onizle, f"tablo_{baslik}.png"))
