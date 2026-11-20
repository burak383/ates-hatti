"""v5.39: lazer tareti katmanlarını atlastan keser (tasarım DEĞİŞMEZ, yalnız ayrılır).

Atlas karesi lazer_N (53x46, çapa 22,45) iki katmana bölünür:
  kafa_N : yuvarlak gövde + namlu (satır 0..25), tarete oyunda sapın tepesi
           etrafında (22,26) döner / geri teper / ölünce parçalanır.
  taban  : sap + geniş taban (satır 26..45), sabit kalır.
Çıktı: assets/lazer539/kafa_0..4.png, taban.png. Çalıştır: python3 araclar/grafik/lazer_taret_v539.py
"""
from PIL import Image
import os

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
ATLAS = os.path.join(KOK, "assets", "sprites.png")
CIKTI = os.path.join(KOK, "assets", "lazer539")
KARELER = [(860, 649, 53, 46), (914, 649, 56, 46), (971, 649, 53, 46), (0, 699, 53, 46), (54, 699, 53, 46)]
BOLME = 26    # bu satırdan aşağısı sabit taban

os.makedirs(CIKTI, exist_ok=True)
im = Image.open(ATLAS).convert("RGBA")
for i, (x, y, w, h) in enumerate(KARELER):
    c = im.crop((x, y, x + w, y + h))
    c.crop((0, 0, w, BOLME)).save(os.path.join(CIKTI, "kafa_%d.png" % i))
    if i == 0:
        c.crop((0, BOLME, w, h)).save(os.path.join(CIKTI, "taban.png"))
print("tamam")
