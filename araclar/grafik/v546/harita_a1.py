"""v5.46: 1. perde taktik haritası. Kullanıcının yazısız çizimi (v545/kaynak/taktik_harita_temiz.png) oyun
çözünürlüğüne (426x240) alan ortalamasıyla indirilir -> assets/hikaye/harita_a1.png.
Bölüm koordinatları game/sahne/harita_ekrani.gd YER1 tablosunda (görüntü pikseli * 426/1673)."""
from PIL import Image
import os
d = os.path.dirname(os.path.abspath(__file__))
k = os.path.join(d, "..", "v545", "kaynak", "taktik_harita_temiz.png")
h = os.path.join(d, "..", "..", "..", "assets", "hikaye", "harita_a1.png")
im = Image.open(k).convert("RGB")
im.resize((426, 240), Image.BOX).save(h)
im.resize((1278, 720), Image.BOX).save(h.replace("harita_a1.png", "harita_a1_hd.png"))  # v5.46: geçişte yakın çekim için 3x
