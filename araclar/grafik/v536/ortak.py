"""v5.36: oyuncu animasyonu üretim araçları için ortak işlevler.

Kareler 64x64 ortak bir tuvale çapa noktasından (CX, CY) hizalanarak konur;
zemin çizgisi tuvalde CY + 18 = 54. satırdır (son opak satır 53).
RIFE (rife-ncnn-vulkan, rife-v4.6) ile ara kare: önce siluet (maske) ayrı
ara değerlenir ve 0,5'te eşiklenir (kenar bulanıklığı kalmaz), renkler ayrı
ara değerlenip kaynak paletine oturtulur.
"""
import json, os, subprocess, tempfile
import numpy as np
from PIL import Image
from scipy import ndimage

KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
RIFE = os.environ.get("RIFE", "/home/claude/rife/rife-ncnn-vulkan-20221029-ubuntu")
CX, CY, TW, TH = 24, 36, 64, 64
ZEMIN = CY + 18          # zemin çizgisi (ilk boş satır); ayak son opak satır = ZEMIN - 1
BEL = CY - 2             # gövde / bacak dikişi
S = 8                    # RIFE için büyütme
UST_DIR = os.path.join(KOK, "assets/v57/sprite")

_atlas = Image.open(os.path.join(KOK, "assets/sprites.png")).convert("RGBA")
_idx = json.load(open(os.path.join(KOK, "assets/sprites.json")))
_tmp = tempfile.mkdtemp()


def var_mi(anahtar):
    return anahtar in _idx


def gercek(anahtar):
    """Atlas karesi (v57 üst katmanı değil): (dizi, ox, oy)."""
    x, y, w, h, ox, oy = _idx[anahtar]
    return np.array(_atlas.crop((x, y, x + w, y + h))), ox, oy


def tuval(anahtar):
    a, ox, oy = gercek(anahtar)
    c = np.zeros((TH, TW, 4), np.uint8)
    c[CY - oy:CY - oy + a.shape[0], CX - ox:CX - ox + a.shape[1]] = a
    return c


def kaydet(anahtar, a, capalar):
    """a: tuval (TH,TW,4). Kırpıp assets/v57/sprite/<anahtar>.png yazar, çapayı capalar'a koyar."""
    ys, xs = np.nonzero(a[:, :, 3])
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    Image.fromarray(a[y0:y1, x0:x1]).save(os.path.join(UST_DIR, anahtar + ".png"))
    capalar[anahtar] = [int(CX - x0), int(CY - y0)]


def _rife(a, b, t, model="rife-v4.6"):
    yol = []
    for i, f in enumerate((a, b)):
        p = f"{_tmp}/g{i}.png"
        Image.fromarray(f.astype(np.uint8)).resize((TW * S, TH * S), Image.NEAREST).save(p)
        yol.append(p)
    o = f"{_tmp}/o.png"
    subprocess.run([f"{RIFE}/rife-ncnn-vulkan", "-0", yol[0], "-1", yol[1], "-o", o, "-s", str(t),
                    "-m", f"{RIFE}/{model}"], check=True, capture_output=True)
    return np.array(Image.open(o).convert("RGB")).astype(int)[S // 2::S, S // 2::S][:TH, :TW]


def paletten(kareler, satir0=0, satir1=TH):
    p = np.concatenate([k[satir0:satir1].reshape(-1, 4) for k in kareler])
    p = np.unique(p[p[:, 3] > 0][:, :3], axis=0).astype(int)
    return p


def ara(a, b, t, pal, satir0=0, satir1=TH, bg=(0, 0, 0)):
    """a, b: tuval kareleri. Yalnız [satir0, satir1) satırları ara değerlenir
    (dışı boş). Siluet maskeden, renk palete oturtularak."""
    ma = a[:, :, 3] > 0
    mb = b[:, :, 3] > 0
    for m in (ma, mb):
        m[:satir0] = False
        m[satir1:] = False
    ra = np.where(ma[:, :, None], a[:, :, :3], np.array(bg))
    rb = np.where(mb[:, :, None], b[:, :, :3], np.array(bg))
    sil = _rife(np.repeat((ma * 255)[:, :, None], 3, axis=2), np.repeat((mb * 255)[:, :, None], 3, axis=2), t)[:, :, 0] > 127
    renk = _rife(ra, rb, t)
    d = ((renk[:, :, None, :] - pal[None, None]) ** 2).sum(axis=3)
    c = pal[d.argmin(axis=2)]
    out = np.dstack([c, np.where(sil, 255, 0)]).astype(np.uint8)
    out[:satir0] = 0
    out[satir1:] = 0
    return out


def temizle(a, min_boyut=4):
    op = a[:, :, 3] > 0
    lab, n = ndimage.label(op, structure=np.ones((3, 3)))
    if n > 1:
        boy = ndimage.sum(op, lab, range(1, n + 1))
        for i, s in enumerate(boy, 1):
            if s < min_boyut:
                op[lab == i] = False
    a = a.copy()
    a[:, :, 3] = np.where(op, 255, 0)
    return a


def ayak_x(a, pencere=None):
    """Yere değen ayağın x'i (çapaya göre, px): en alttaki iki opak satırın orta noktası.
    Zemine değmiyorsa (son opak satır < ZEMIN - 1) None. pencere=(x0, x1): yalnız bu
    sütunlardaki pikseller (iki ayak da yerdeyse seçmek için)."""
    op = a[:, :, 3] > 0
    if pencere:
        op = op.copy()
        op[:, :pencere[0]] = False
        op[:, pencere[1] + 1:] = False
    ys = np.nonzero(op.any(axis=1))[0]
    if len(ys) == 0 or ys.max() < ZEMIN - 1:
        return None
    xs = np.nonzero(op[ys.max() - 1:ys.max() + 1].any(axis=0))[0]
    return (xs.min() + xs.max()) / 2.0 - CX


def kaydir(a, dx):
    return np.roll(a, dx, axis=1) if dx else a


def egrilt(bacak, dx, ust=BEL):
    """Bacak katmanını yatayda, kalçadan (0) ayağa (dx) doğru doğrusal artan
    kaydırır (ayak hedef x'e gelsin, kalça yerinde kalsın)."""
    out = np.zeros_like(bacak)
    ys = np.nonzero((bacak[:, :, 3] > 0).any(axis=1))[0]
    alt = ys.max()
    for y in range(ust, alt + 1):
        k = dx * (y - ust) / max(alt - ust, 1)
        out[y] = np.roll(bacak[y], int(round(k)), axis=0)
    return out
