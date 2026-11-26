"""v5.46: kullanicinin cip hikaye panelinden k_cip / k_cip_en uretir (406x144, BOX)."""
from PIL import Image, ImageDraw
import os
R = os.path.dirname(os.path.abspath(__file__)); K = os.path.join(R, "..", "..", "..")
src = Image.open(os.path.join(R, "..", "v545", "kaynak", "hikaye_cip.png")).convert("RGB")
O = os.path.join(K, "assets", "hikaye")
box = (32, 24, 1640, 594)
src.crop(box).resize((406, 144), Image.BOX).save(os.path.join(O, "k_cip.png"))
en = src.copy(); d = ImageDraw.Draw(en)
d.rectangle((826, 458, 1488, 534), fill=(6, 24, 32), outline=(40, 170, 190), width=4)  # gomulu TR yazi ortulur
en.crop(box).resize((406, 144), Image.BOX).save(os.path.join(O, "k_cip_en.png"))
