"""v5.45: kullanicinin cizdigi karargah ekranindan hikaye paneli + portreler uretir.
Kaynak: araclar/grafik/v545/kaynak/albay_aksoy_karargah.png (1672x941). Alan ortalamali (BOX) kucultme."""
from PIL import Image, ImageDraw
import os
R = os.path.dirname(os.path.abspath(__file__))
K = os.path.join(R, "..", "..", "..")
src = Image.open(os.path.join(R, "kaynak", "albay_aksoy_karargah.png")).convert("RGB")
O = os.path.join(K, "assets", "hikaye")

# 1) panel 406x144 (ust yari)
box = (32, 24, 1640, 594)
src.crop(box).resize((406, 144), Image.BOX).save(os.path.join(O, "k_karargah.png"))
# EN: gomulu yazili sag paneli koyu kutuyla ort
en = src.copy()
d = ImageDraw.Draw(en)
d.rectangle((1176, 96, 1608, 346), fill=(10, 14, 26), outline=(30, 60, 100), width=4)
en.crop(box).resize((406, 144), Image.BOX).save(os.path.join(O, "k_karargah_en.png"))

# 2) hikaye portresi 72x72 (sol alt kucuk portre)
src.crop((52, 630, 332, 910)).resize((72, 72), Image.BOX).save(os.path.join(O, "portre_aksoy.png"))
# 3) telsiz portresi 18x16
src.crop((52, 646, 332, 895)).resize((18, 16), Image.BOX).save(os.path.join(O, "portre_aksoy_telsiz.png"))
