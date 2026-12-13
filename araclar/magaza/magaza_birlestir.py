#!/usr/bin/env python3
"""v5.61: mağaza görüntüleri son işlem (yalnız görüntü: oyun yeniden çizilmez).

  magaza_birlestir.py HAM_KLASOR CIKIS_KLASOR [--bant siyah|bulanik]

HAM_KLASOR/<biçim>/NN.png (oyunun gerçek pencere çözünürlüğünde çizdiği kareler) ->
CIKIS_KLASOR/<biçim>/NN.png. 16:9 olmayan biçimlerde oyun resmi ortada kalır (oyun gerçekte
de böyle gösterir); varsayılan "bulanik": üst/alt ya da yan bantlar aynı karenin
koyulaştırılmış, bulanıklaştırılmış kopyasıyla doldurulur, oyun resmine dokunulmaz.
Ayrıca CIKIS_KLASOR/../magaza_ozet.jpg iletişim kâğıdı (her biçimden her an) yazar.
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

OYUN = (426, 240)


def resim_dikdortgeni(w, h):
    """Ekran.gd _yerlestir ile aynı: 16:9 resim, sığan en büyük ölçek, ortada."""
    k = min(w / OYUN[0], h / OYUN[1])
    if abs(k - round(k)) < 0.01:
        k = round(k)
    pw, ph = round(OYUN[0] * k), round(OYUN[1] * k)
    return (w - pw) // 2, (h - ph) // 2, pw, ph


def bant_doldur(im, mod):
    w, h = im.size
    x, y, pw, ph = resim_dikdortgeni(w, h)
    if (pw >= w - 2 and ph >= h - 2) or mod == "siyah":
        return im
    orta = im.crop((x, y, x + pw, y + ph))
    s = max(w / pw, h / ph)
    big = orta.resize((round(pw * s), round(ph * s)), Image.BICUBIC)
    l, t = (big.width - w) // 2, (big.height - h) // 2
    zemin = big.crop((l, t, l + w, t + h)).filter(ImageFilter.GaussianBlur(max(w, h) * 0.012))
    zemin = ImageEnhance.Brightness(zemin).enhance(0.42)
    zemin.paste(orta, (x, y))
    return zemin


def main():
    a = [v for v in sys.argv[1:] if not v.startswith("--")]
    mod = "bulanik"
    if "--bant" in sys.argv:
        mod = sys.argv[sys.argv.index("--bant") + 1]
        a = [v for v in a if v != mod]
    ham, cikis = a[0], a[1]
    bicimler = sorted(d for d in os.listdir(ham) if os.path.isdir(os.path.join(ham, d)))
    tablo = {}
    for b in bicimler:
        os.makedirs(os.path.join(cikis, b), exist_ok=True)
        for f in sorted(os.listdir(os.path.join(ham, b))):
            if not f.endswith(".png"):
                continue
            im = Image.open(os.path.join(ham, b, f)).convert("RGB")
            im = bant_doldur(im, mod)
            im.save(os.path.join(cikis, b, f), optimize=True)
            tablo.setdefault(b, []).append(os.path.join(cikis, b, f))
    # iletişim kâğıdı: satır = biçim, sütun = an (kısmi çalıştırmada klasörün tamamından)
    bicimler = sorted(d for d in os.listdir(cikis) if os.path.isdir(os.path.join(cikis, d)))
    for b in bicimler:
        tablo[b] = sorted(os.path.join(cikis, b, f) for f in os.listdir(os.path.join(cikis, b)) if f.endswith(".png"))
    sat_h = 190
    sutun = max(len(v) for v in tablo.values())
    thumbs = []
    for b in bicimler:
        satir = []
        for p in tablo.get(b, []):
            im = Image.open(p)
            satir.append(im.resize((round(im.width * sat_h / im.height), sat_h), Image.LANCZOS))
        thumbs.append(satir)
    genis = [sum(t.width + 6 for t in s) for s in thumbs]
    W, H = max(genis) + 6, (sat_h + 28) * len(bicimler) + 6
    sheet = Image.new("RGB", (W, H), (18, 18, 22))
    d = ImageDraw.Draw(sheet)
    y = 6
    for b, satir in zip(bicimler, thumbs):
        d.text((8, y + 2), b, fill=(230, 230, 230))
        x = 6
        for t in satir:
            sheet.paste(t, (x, y + 18))
            x += t.width + 6
        y += sat_h + 28
    ozet = os.path.join(os.path.dirname(os.path.abspath(cikis)), "magaza_ozet.jpg")
    sheet.save(ozet, quality=88)
    print("ozet:", ozet, sheet.size)


main()
