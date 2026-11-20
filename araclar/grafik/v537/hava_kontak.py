"""v5.37: havada nişan girdi testinin ekran görüntülerinden oyuncu kırpımlı kontak sayfası.
    python3 hava_kontak.py GORUNTU_DIZINI CIKTI.png ILK_KARE SON_KARE
Kırpım oyuncunun ekran konumuna göre sabit bir pencere; her kare 2x büyütülür."""
import glob, os, sys
from PIL import Image, ImageDraw

d, cikti, k0, k1 = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
dosyalar = sorted(glob.glob(os.path.join(d, "*.png")))
kareler = []
for f in dosyalar:
    n = int(os.path.basename(f).split("_")[-1].split(".")[0])
    if k0 <= n <= k1:
        kareler.append((n, f))
kolon = 7
W, H = 380, 560
sat = (len(kareler) + kolon - 1) // kolon
sayfa = Image.new("RGB", (kolon * W * 2 // 3, sat * H * 2 // 3), (40, 40, 40))
for i, (n, f) in enumerate(kareler):
    im = Image.open(f).convert("RGB").crop((300, 0, 300 + W, H)).resize((W * 2 // 3, H * 2 // 3), Image.NEAREST)
    ImageDraw.Draw(im).text((4, 4), str(n), fill=(255, 255, 0))
    sayfa.paste(im, ((i % kolon) * W * 2 // 3, (i // kolon) * H * 2 // 3))
sayfa.save(cikti)
print(len(kareler), "kare", sayfa.size)
