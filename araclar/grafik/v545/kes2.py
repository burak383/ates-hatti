"""v5.52: capraz_yukari.png (ayakta 4 + capraz yukari kosu 8) ve kosu_sabit_ayak.png (duz kosu 8) hucrelerini keser.
Siyah zemin, yazisiz. kes.py hucre bicimi: (rgb float, maske, (x0, y0)). Sonuc: {"cz": 4, "ck": 8, "ks": 8}."""
import os
import sys

import numpy as np  # noqa: F401

from scipy import ndimage

ESIK = 8        # zemin saf siyah (<= 1): koyu vizör / cizgi pikselleri maskede kalsin
AD = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AD)
import kes  # noqa: E402
from kes import _hucreler, _maske, hizala_temizle  # noqa: E402


def _satir(a, bant, n, bol=False):
    out = []
    # bol: kare genisligi = en dar kumenin genisligi; daha genis kumeler esit bolunur (kesim: sutun profilinin en az yeri)
    hs = _hucreler(a, bant, esik=ESIK, min_alan=3000, bosluk=14, bol=False)
    if bol:
        hs = _hucreler_bol(a, bant)
    for rgb, mk, org in hs:
        m = _maske(rgb, mk, min_alan=60, esik=ESIK)
        m = ndimage.binary_fill_holes(m)
        out.append((rgb, hizala_temizle(rgb, m), org))
    assert len(out) == n, (bant, len(out), n)
    return out


def _hucreler_bol(a, bant):
    import numpy as np
    y0, y1, x0, x1 = bant
    sub = a[y0:y1, x0:x1]
    m = sub.max(2) > ESIK
    m = ndimage.binary_opening(m, structure=np.ones((2, 2)))
    kum = kes._kumeler(m, 14)
    gen = min(c1 - c0 + 1 for c0, c1 in kum)
    prof = m.sum(0)
    kes_x = []
    for c0, c1 in kum:
        n = int(round((c1 - c0 + 1) / gen))
        pts = [c0 - 1]
        for q in range(1, n):
            tah = c0 + (c1 - c0 + 1) * q / n
            lo, hi = int(tah - gen * 0.2), int(tah + gen * 0.2)
            pts.append(lo + int(np.argmin(prof[lo:hi])))
        pts.append(c1)
        kes_x += [(pts[i] + 1, pts[i + 1]) for i in range(n)]
    out = []
    for c0, c1 in kes_x:
        mm = m[:, c0:c1 + 1]
        ys = np.nonzero(mm.any(1))[0]
        pad = 3
        ya, yb = max(0, ys.min() - pad), min(sub.shape[0], ys.max() + pad + 1)
        xa, xb = max(0, c0 - pad), min(sub.shape[1], c1 + pad + 1)
        rgb = sub[ya:yb, xa:xb].copy()
        mk = np.zeros(rgb.shape[:2], bool)
        mk[:, :] = m[ya:yb, xa:xb]
        mk[:, :max(0, c0 - xa)] = False
        mk[:, c1 - xa + 1:] = False
        out.append((rgb, mk, (x0 + xa, y0 + ya)))
    return out


def kareler():
    a = kes._yuk("capraz_yukari.png")
    s = kes._yuk("kosu_sabit_ayak.png")
    return {"cz": _satir(a, (100, 520, 0, a.shape[1]), 4),
            "ck": _satir(a, (600, 940, 0, a.shape[1]), 8, True),
            "ks": _satir(s, (100, 560, 0, s.shape[1]), 8, True)}


if __name__ == "__main__":
    k = kareler()
    for ad, hs in k.items():
        print(ad, len(hs), [c[0].shape[:2] for c in hs])
