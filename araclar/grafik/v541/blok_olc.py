"""v5.41: v2 sayfalarindaki piksel blok olcegini bulur (kenar konumlarinin periyodu)."""
import sys
import numpy as np
from PIL import Image

K = "/home/claude/ates_hatti/.claude/worktrees/agent-ae43afce70aca77eb/araclar/grafik/v540/kaynak/alternatif/"


def donem(a, ekseni):
    g = a.astype(float).sum(2)
    m = a.max(2) > 14
    d = np.abs(np.diff(g, axis=ekseni))
    ok = m[:, 1:] & m[:, :-1] if ekseni == 1 else m[1:] & m[:-1]
    d = d * ok
    prof = d.sum(0 if ekseni == 1 else 1)          # kenar konumlarina gore agirlik
    pos = np.arange(len(prof)) + 1.0
    best = (0, 0)
    for p in np.arange(3.5, 9.0, 0.02):
        z = (prof * np.exp(2j * np.pi * pos / p)).sum()
        s = abs(z) / max(prof.sum(), 1)
        if s > best[0]:
            best = (s, p)
    return best


for n in ["oncu07", "kizil_muhafiz"]:
    a = np.array(Image.open(K + n + "_sayfa_v2.png").convert("RGB"))
    print(n, "x", donem(a, 1), "y", donem(a, 0))
    # hucre bazinda
    for r in range(4):
        for c in range(4):
            h = a[r * 271:(r + 1) * 271, c * 362:(c + 1) * 362]
            print(" ", r, c, "%.2f/%.2f" % (donem(h, 1)[1], donem(h, 0)[1]), end="")
        print()
