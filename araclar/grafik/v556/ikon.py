"""v5.56: oyun simgesi = kullanicinin alternatif 2'si (oyun_ikon_alt2.png).
Uretir: icon.png (256), icon.ico (16-256, boyut basina keskinlestirme), assets/ios_ikon/ikon_N.png
ve onizleme. Calistir: python3 araclar/grafik/v556/ikon.py [onizleme.png]"""
import sys, glob, os, re
from PIL import Image, ImageFilter
K = os.path.join(os.path.dirname(__file__), "..", "v552", "kaynak", "oyun_ikon_alt2.png")
R = os.path.join(os.path.dirname(__file__), "..", "..", "..")
src = Image.open(K).convert("RGB")

def boyut(n):
    # iki asamali: once 2n'e kutu/lanczos, sonra n'e; kucuklerde unsharp
    im = src.resize((n, n), Image.LANCZOS)
    if n <= 32:
        im = im.filter(ImageFilter.UnsharpMask(radius=0.8, percent=140, threshold=1))
    elif n <= 64:
        im = im.filter(ImageFilter.UnsharpMask(radius=1.0, percent=90, threshold=1))
    elif n <= 128:
        im = im.filter(ImageFilter.UnsharpMask(radius=1.2, percent=50, threshold=2))
    return im.convert("RGBA")

ico = {n: boyut(n) for n in (16, 24, 32, 48, 64, 128, 256)}
ico[256].save(os.path.join(R, "icon.png"))
ico[256].save(os.path.join(R, "icon.ico"), format="ICO", sizes=[(n, n) for n in ico],
              append_images=[ico[n] for n in ico if n != 256])
for f in glob.glob(os.path.join(R, "assets/ios_ikon/ikon_*.png")):
    n = int(re.search(r"ikon_(\d+)", f).group(1))
    boyut(n).convert("RGB").save(f)
if len(sys.argv) > 1:
    W = 256 + 24 + 128 + 48 + 64 + 40 + 40 + 60
    sh = Image.new("RGB", (W, 290), (40, 40, 48)); x = 10
    for n in (256, 128, 64, 48, 32, 24, 16):
        sh.paste(ico[n].convert("RGB"), (x, 10)); x += n + 10
    sh.save(sys.argv[1])
