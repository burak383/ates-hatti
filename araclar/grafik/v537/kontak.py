"""v5.37: ara karelerin kontak sayfası (y yu u | d da a; aşama 0, 2, 4; ateşsiz + ateşli).
    python3 kontak.py CIKTI.png"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from nisan_ara import yukle
from ortak import *

sat = []
for tur in ("zipla", "ziplaa"):
    for a in (0, 2, 4):
        sat.append(np.concatenate([yukle(f"pg_{tur}_{n}_{a}_0") for n in ["y", "yu", "u", "d", "da", "a"]], 1))
sh = np.concatenate(sat, 0)
bg = np.full(sh.shape, 60, np.uint8)
bg[:, :, 3] = 255
o = np.where(sh[:, :, 3:4] > 0, sh, bg)
Image.fromarray(o).resize((o.shape[1] * 2, o.shape[0] * 2), Image.NEAREST).save(sys.argv[1])
