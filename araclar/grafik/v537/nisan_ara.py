"""v5.37: havada nişan ara kareleri y-u ve d-a (KOMANDO, pg).

v5.36'da RIFE bu çiftlerde silahı eritiyordu; burada silah (gri katman + kenar çizgisi) ayrı
alınıp ara açıya DÖNDÜRÜLÜR (en yakın komşu, palet bozulmaz); gövde / bacak komşu kareden
(yu için u, da için d) kalır. Her zıplama aşaması (0-4) ve ateşli / ateşsiz set için.
P2 paleti gölgelendiriciyle (silah_boya.gdshader) boyandığından ayrı kare gerekmez.
Anahtar: pg_<zipla|ziplaa>_<yu|da>_<aşama>_0.

    python3 nisan_ara.py
"""
import json, math, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "v536"))
from ortak import *

GRI = [(100, 100, 100), (55, 55, 55), (163, 163, 163)]
capa_yol = os.path.join(UST_DIR, "capalar.json")
capalar = json.load(open(capa_yol))


def yukle(anahtar):
    im = np.array(Image.open(os.path.join(UST_DIR, anahtar + ".png")).convert("RGBA"))
    cx, cy = capalar[anahtar]
    t = np.zeros((TH, TW, 4), np.uint8)
    t[CY - cy:CY - cy + im.shape[0], CX - cx:CX - cx + im.shape[1]] = im
    return t


def silah_maske(a):
    """Gri pikseller + gri ile komşu siyah kenar pikselleri. Dönüş: (silah, yalnız gri)."""
    op = a[:, :, 3] > 0
    gri = np.zeros(op.shape, bool)
    for c in GRI:
        gri |= (a[:, :, :3] == np.array(c)).all(axis=2)
    gri &= op
    # kemer / dizlik gibi gri gövde parçaları silaha dahil olmasın: yalnız en büyük bağlı gri küme
    lab, n = ndimage.label(ndimage.binary_dilation(gri, structure=np.ones((3, 3))), structure=np.ones((3, 3)))
    if n > 1:
        boy = ndimage.sum(gri, lab, range(1, n + 1))
        gri &= lab == (1 + int(np.argmax(boy)))
    siyah = op & (a[:, :, :3] == 0).all(axis=2)
    kenar = siyah & ndimage.binary_dilation(gri, structure=np.ones((3, 3)))
    return gri | kenar, gri


GOVDE = np.array([CX + 2.0, CY + 4.0])


def eksen(gri, asagi):
    """Silah ekseni: (merkez, birim yön kabzadan namluya, min t, max t)."""
    ys, xs = np.nonzero(gri)
    p = np.stack([xs, ys], 1).astype(float)
    m = p.mean(axis=0)
    _, _, vt = np.linalg.svd(p - m, full_matrices=False)
    d = vt[0]
    t = (p - m) @ d
    lo, hi = t.min(), t.max()
    # namlu yönü: y/u yukarı (dy < 0), d/a aşağı (dy > 0)
    if d[1] * asagi < 0:
        d, lo, hi = -d, -hi, -lo
    return m, d, lo, hi


def don(a, maske, pivot, aci, kayma):
    """a'nın maske pikselleri pivot etrafında aci (rad; ekranda y aşağı, + saat yönü) döner,
    sonra kayma kadar kayar. En yakın komşu, ters eşleme (delik yok)."""
    H, W = maske.shape
    yy, xx = np.mgrid[0:H, 0:W]
    px = xx - kayma[0] - pivot[0]
    py = yy - kayma[1] - pivot[1]
    c, s = math.cos(aci), math.sin(aci)
    sx = np.rint(c * px + s * py + pivot[0]).astype(int)
    sy = np.rint(-s * px + c * py + pivot[1]).astype(int)
    ok = (sx >= 0) & (sx < W) & (sy >= 0) & (sy < H)
    sx = np.clip(sx, 0, W - 1)
    sy = np.clip(sy, 0, H - 1)
    mk = ok & maske[sy, sx]
    return a[sy, sx], mk


def ara_kare(A, B, asagi, ac_ort=0.5):
    """A: taban kare (gövde / bacak buradan), B: silahı hedef olan komşu. Silah A'nınkinden
    B'ninkine açının ac_ort'u kadar döner (arka ucu da aynı oranda kayar)."""
    sil, griA = silah_maske(A)
    _, griB = silah_maske(B)
    cA, dA, loA, hiA = eksen(griA, asagi)
    cB, dB, loB, hiB = eksen(griB, asagi)
    arkaA, arkaB = cA + dA * loA, cB + dB * loB
    aA, aB = math.atan2(dA[1], dA[0]), math.atan2(dB[1], dB[0])
    fark = (aB - aA + math.pi) % (2 * math.pi) - math.pi
    aci = fark * ac_ort
    kayma = (arkaB - arkaA) * ac_ort
    out = A.copy()
    op = A[:, :, 3] > 0
    gvd = op & ~sil
    siyahA = (A[:, :, :3] == 0).all(axis=2)
    idx = ndimage.distance_transform_edt(~(gvd & ~siyahA), return_indices=True)[1]
    dolu = np.zeros(op.shape, bool)
    # boşalan piksel gövdenin içindeyse (sol-sağ <= 5 px ya da üst-alt <= 3 px gövde var) doldur
    for y in range(TH):
        xs = np.nonzero(gvd[y])[0]
        for x in np.nonzero(sil[y])[0]:
            s = xs[xs < x]
            r = xs[xs > x]
            if len(s) and len(r) and x - s.max() <= 5 and r.min() - x <= 5:
                dolu[y, x] = True
    for x in range(TW):
        ys = np.nonzero(gvd[:, x])[0]
        for y in np.nonzero(sil[:, x])[0]:
            s = ys[ys < y]
            r = ys[ys > y]
            if len(s) and len(r) and y - s.max() <= 3 and r.min() - y <= 3:
                dolu[y, x] = True
    out[sil] = 0
    for y, x in zip(*np.nonzero(dolu)):
        out[y, x] = A[idx[0][y, x], idx[1][y, x]]
    renk, mk = don(A, sil, arkaA, aci, kayma)
    out[mk, :3] = renk[mk][:, :3]
    out[mk, 3] = 255
    # eller / kollar kabzada silahın üstünde kalsın
    yakin = ndimage.binary_dilation(sil, structure=np.ones((3, 3)))
    yy, xx = np.mgrid[0:TH, 0:TW]
    kabze = ((xx - arkaA[0]) ** 2 + (yy - arkaA[1]) ** 2) <= 10 ** 2
    el = gvd & ~siyahA & yakin & kabze
    out[el] = A[el]
    return out, aci


def kil_temizle(a):
    """Tek piksellik çıkıntıları (4-komşusu < 2 opak) iki tur siler."""
    a = a.copy()
    for _ in range(2):
        op = (a[:, :, 3] > 0).astype(int)
        k = np.zeros_like(op)
        k[1:] += op[:-1]
        k[:-1] += op[1:]
        k[:, 1:] += op[:, :-1]
        k[:, :-1] += op[:, 1:]
        a[(op == 1) & (k < 2)] = 0
    return a


if __name__ == "__main__":
    for tur in ("zipla", "ziplaa"):
        for asama in range(5):
            for ad, taban, hedef in (("yu", "u", "y"), ("da", "d", "a")):
                A = yukle(f"pg_{tur}_{taban}_{asama}_0")
                B = yukle(f"pg_{tur}_{hedef}_{asama}_0")
                r, aci = ara_kare(A, B, 1 if ad == "da" else -1)
                kaydet(f"pg_{tur}_{ad}_{asama}_0", temizle(kil_temizle(r), 4), capalar)
        print(tur, "tamam", flush=True)
    json.dump(capalar, open(capa_yol, "w"), indent=1, sort_keys=True)
