"""v5.46: kullanicinin 3:1 hikaye panellerini 406x144'e indirir (orta kirpim, BOX).
Kullanim: python3 -I hikaye_panel.py <kaynak_png> <resim_adi>   -> assets/hikaye/k_<resim_adi>.png"""
from PIL import Image
import os, sys
R = os.path.dirname(os.path.abspath(__file__)); K = os.path.join(R, "..", "..", "..")
im = Image.open(sys.argv[1]).convert("RGB"); w, h = im.size
cw = round(h * 406 / 144)
if cw <= w:
    x = (w - cw) // 2; im = im.crop((x, 0, x + cw, h))
else:
    ch = round(w * 144 / 406); y = (h - ch) // 2; im = im.crop((0, y, w, y + ch))
im.resize((406, 144), Image.BOX).save(os.path.join(K, "assets", "hikaye", "k_%s.png" % sys.argv[2]))
