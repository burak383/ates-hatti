"""v5.46: kullanicinin karakol panelinden k_karakol_safak.png (406x144, orta kirpim, BOX)."""
from PIL import Image
import os
R = os.path.dirname(os.path.abspath(__file__)); K = os.path.join(R, "..", "..", "..")
im = Image.open(os.path.join(R, "..", "v545", "kaynak", "hikaye_karakol.png")).convert("RGB"); w, h = im.size
cw = round(h * 406 / 144); x = (w - cw) // 2
im.crop((x, 0, x + cw, h)).resize((406, 144), Image.BOX).save(os.path.join(K, "assets", "hikaye", "k_karakol_safak.png"))
