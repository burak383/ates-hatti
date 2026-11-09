"""Kaf Kapısı'nın sağ sütununa iki küçük taret çizer (SD çiziminde yoktu)."""
from PIL import Image, ImageDraw

DIS = (12, 10, 18, 255)


def taret(d, x, y):
    # gövde (yuvarlak köşeli taş-metal yuva)
    d.rounded_rectangle((x - 1, y - 1, x + 21, y + 17), 4, fill=DIS)
    d.rounded_rectangle((x, y, x + 20, y + 16), 4, fill=(84, 86, 98, 255))
    d.rounded_rectangle((x + 1, y + 1, x + 19, y + 7), 3, fill=(120, 124, 136, 255))
    d.line((x + 2, y + 15, x + 18, y + 15), fill=(54, 52, 64, 255))
    # namlu
    d.rectangle((x + 19, y + 5, x + 34, y + 11), fill=DIS)
    d.rectangle((x + 20, y + 6, x + 33, y + 10), fill=(70, 72, 82, 255))
    d.line((x + 20, y + 7, x + 33, y + 7), fill=(150, 154, 166, 255))
    d.rectangle((x + 31, y + 5, x + 34, y + 11), fill=(40, 38, 48, 255))
    # kızıl göz
    d.ellipse((x + 5, y + 4, x + 13, y + 12), fill=DIS)
    d.ellipse((x + 6, y + 5, x + 12, y + 11), fill=(220, 40, 30, 255))
    d.ellipse((x + 7, y + 6, x + 10, y + 9), fill=(255, 200, 150, 255))


def yap(giris, cikis, konumlar, ek=12):
    a = Image.open(giris).convert('RGBA')
    b = Image.new('RGBA', (a.width + ek, a.height), (0, 0, 0, 0))
    b.alpha_composite(a, (0, 0))
    d = ImageDraw.Draw(b)
    for x, y in konumlar:
        taret(d, x, y)
    b.save(cikis)
    return b.size


if __name__ == '__main__':
    import sys
    print(yap(sys.argv[1], sys.argv[2], [(166, 58), (166, 132)]))
