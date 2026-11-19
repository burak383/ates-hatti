"""v5.36: --shots karelerinden oyuncu çevresi kontak sayfası ve GIF.

    python3 kontak_sayfasi.py SHOTS_DIZINI IZ.csv CIKTI.png KARE0 KARE1 [ADIM] [--gif CIKTI.gif] [--sutun N]

IZ.csv: ya ATES_OYUNCU_IZ kaydı (frame,px,kare,sola,sprite_x,yerde,durum,py,camx,camy) ya da
eski --trace kaydı (frame,px,py,camx,camy,yuzey,yerde,durum). Kareler oyuncunun çevresinden
kırpılır (4x, en yakın komşu); zeminde her 8 dünya pikselinde bir işaret çizilir: yere basan
ayak aynı işarette kalıyorsa kaymıyordur. Alt yazı: kare no (ve varsa çizilen kare anahtarı).
"""
import csv, os, sys
from PIL import Image, ImageDraw

args = [a for a in sys.argv[1:]]
gif = None
sutun = 13
if "--gif" in args:
    i = args.index("--gif")
    gif = args[i + 1]
    del args[i:i + 2]
if "--sutun" in args:
    i = args.index("--sutun")
    sutun = int(args[i + 1])
    del args[i:i + 2]
shots, izyol, cikti, k0, k1 = args[0], args[1], args[2], int(args[3]), int(args[4])
adim = int(args[5]) if len(args) > 5 else 1
satirlar = {int(r["frame"]): r for r in csv.DictReader(open(izyol))}
OL = 2            # pencere 852x480 = 2x
KES = 56          # oyun pikseli: oyuncu çevresinden kırpılan kare
Z = 3             # ek büyütme (toplam 6x)
fonts = None


def kare_gor(f):
    r = satirlar.get(f)
    yol = os.path.join(shots, "b01_f_%05d.png" % f)
    if r is None or not os.path.exists(yol):
        return None
    px, py = float(r["px"]), float(r["py"])
    cx, cy = float(r["camx"]), float(r["camy"])
    sx, sy = (px - cx) * OL, (py - cy) * OL
    im = Image.open(yol).convert("RGB")
    box = (int(sx - KES * OL / 2), int(sy - (KES - 14) * OL), int(sx + KES * OL / 2), int(sy + 14 * OL))
    t = im.crop(box).resize((KES * Z, KES * Z), Image.NEAREST)
    d = ImageDraw.Draw(t)
    # zemin işaretleri: dünya x'i 8'in katı olan noktalar
    x0 = px - KES / 2
    k = int(x0 // 8 + 1) * 8
    while k < px + KES / 2:
        xx = (k - x0) * Z
        d.rectangle([xx, (KES - 14) * Z + 2, xx + 1, (KES - 14) * Z + 7], fill=(255, 255, 0))
        k += 8
    d.text((2, 2), str(f) + (" " + r["kare"].replace("pg_", "") if "kare" in r and r.get("kare") else ""), fill=(255, 255, 255))
    return t


tiles = []
for f in range(k0, k1 + 1, adim):
    t = kare_gor(f)
    if t is not None:
        tiles.append(t)
if not tiles:
    sys.exit("kare yok")
w, h = tiles[0].size
sat = (len(tiles) + sutun - 1) // sutun
sheet = Image.new("RGB", (w * min(sutun, len(tiles)), h * sat), (30, 30, 40))
for n, t in enumerate(tiles):
    sheet.paste(t, ((n % sutun) * w, (n // sutun) * h))
sheet.save(cikti)
print(cikti, len(tiles), "kare", sheet.size)
if gif:
    kare = []
    for f in range(k0, k1 + 1):
        t = kare_gor(f)
        if t is not None:
            kare.append(t)
    kare[0].save(gif, save_all=True, append_images=kare[1:], duration=20, loop=0)
    print(gif, len(kare), "kare")
