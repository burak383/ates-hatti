"""Oyun simgesi: nano1262/simge.jpg -> icon.png, icon.ico, assets/ios_ikon, android_ikon.
Android uyarlanır simgede ortadaki 288 piksel görünür: resim 304'e küçülür, çevresi kenarların bulanık uzantısıyla dolar."""
import glob, os, re
import cv2
from PIL import Image, ImageFilter
B = os.path.dirname(os.path.abspath(__file__))
R = os.path.join(B, "..", "..", "..")
SRC = Image.open(os.path.join(B, "nano1262", "simge.jpg")).convert("RGB")


def boy(n):
    im = SRC.resize((n, n), Image.LANCZOS)
    keskin = 110 if n <= 32 else 70 if n <= 64 else 35 if n <= 128 else 0
    return im.filter(ImageFilter.UnsharpMask(0.8, keskin, 1)) if keskin else im


boy(256).convert("RGBA").save(os.path.join(R, "icon.png"))
ico = [boy(n).convert("RGBA") for n in (16, 24, 32, 48, 64, 128, 256)]
ico[-1].save(os.path.join(R, "icon.ico"), sizes=[i.size for i in ico], append_images=ico[:-1])
for f in glob.glob(os.path.join(R, "assets/ios_ikon/ikon_*.png")):
    boy(int(re.search(r"(\d+)\.png", f)[1])).save(f)
A = os.path.join(R, "android_ikon")
boy(192).save(os.path.join(A, "ikon_192.png"))
ic, k = 304, 64
boy(ic).save("/tmp/_s.png")
g = cv2.copyMakeBorder(cv2.imread("/tmp/_s.png"), k, k, k, k, cv2.BORDER_REPLICATE)
b = cv2.GaussianBlur(g, (0, 0), 9)
b[k:-k, k:-k] = g[k:-k, k:-k]
cv2.imwrite(os.path.join(A, "ikon_arka_432.png"), b)
