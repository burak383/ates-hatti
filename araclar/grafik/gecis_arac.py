"""v5.33: bölüm geçişi sinematiğinin araçları (yan görünüş, sağa bakar):
  assets/gecis/helikopter.png  taşıma helikopteri, 6 kare (dönen pervane), her kare 72x34
  assets/gecis/kamyon.png      askerî nakliye kamyonu, 4 kare (dönen tekerler), her kare 120x52, oyunun
                               komando ölçeğinde (yük sahanlığı yerden 20 px, kasa zemini y=30)
  assets/gecis/mekik.png       yörünge mekiği, 3 kare (0 alevsiz, 1-2 motor alevi), her kare 88x34
Kareler yan yana dizilidir; hücre boyutları game/sahne/gecis_sinematik.gd'deki
HELI_KARE / MEKIK_KARE ile aynı olmalı. Çalıştır: python3 gecis_arac.py
"""
import math
import os

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets', 'gecis')
KOYU = (14, 12, 22, 255)


def renk(s, a=255):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


def cerceve(im):
    """Opak piksellerin çevresine 1 px koyu çizgi (resim aynı boyutta kalır)."""
    w, h = im.size
    src = im.load()
    out = im.copy()
    o = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 200:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 200:
                    o[x, y] = KOYU
                    break
    return out


def heli_govde():
    W, H = 72, 34
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    zeytin, golge, isik = renk('5d6e3a'), renk('3b4727'), renk('88a05a')
    turuncu, cam, cam2 = renk('e8892c'), renk('9be0f0'), renk('4c9cc4')
    gri = renk('8a8fa0')
    # kuyruk bumu + dikey kanat (sol)
    d.polygon([(4, 13), (26, 11), (26, 19), (4, 16)], fill=zeytin)
    d.polygon([(4, 14), (26, 16), (26, 19), (4, 16)], fill=golge)
    d.polygon([(2, 5), (9, 5), (9, 15), (4, 15)], fill=zeytin)
    d.rectangle([2, 5, 3, 9], fill=turuncu)
    # gövde (burun sağda, yuvarlak)
    d.rounded_rectangle([20, 9, 58, 25], radius=6, fill=zeytin)
    d.rounded_rectangle([20, 17, 58, 25], radius=4, fill=golge)
    d.rectangle([24, 10, 46, 11], fill=isik)
    # turuncu şerit
    d.rectangle([22, 19, 52, 20], fill=turuncu)
    # kokpit camı
    d.polygon([(48, 11), (56, 14), (59, 19), (48, 19)], fill=cam)
    d.polygon([(48, 15), (58, 17), (59, 19), (48, 19)], fill=cam2)
    # yan kapı (açık, karanlık)
    d.rectangle([29, 12, 40, 19], fill=renk('1b1a26'))
    d.rectangle([29, 12, 40, 13], fill=gri)
    # motor kaportası + direk
    d.rectangle([28, 6, 44, 9], fill=golge)
    d.rectangle([34, 3, 38, 7], fill=gri)
    # iniş kızakları
    d.line([(22, 29), (54, 29)], fill=gri)
    d.line([(54, 29), (58, 27)], fill=gri)
    d.line([(30, 25), (28, 29)], fill=gri)
    d.line([(46, 25), (48, 29)], fill=gri)
    return im


def heli_kare(k, n=6):
    """k. pervane evresi: ana kanat (direkte, y=3) ve kuyruk kanadı (x=4, y=12)."""
    im = heli_govde()
    d = ImageDraw.Draw(im, 'RGBA')
    th = math.pi * k / n
    yari = max(5, int(33 * abs(math.cos(th))))
    # hareket bulanıklığı: soluk tam açıklık + koyu kısa kanat
    d.line([(36 - 33, 3), (36 + 33, 3)], fill=(200, 205, 220, 70))
    d.line([(36 - yari, 3), (36 + yari, 3)], fill=renk('2a2c38'))
    d.line([(36 - yari + 2, 2), (36 + yari - 2, 2)], fill=renk('b8bccb'))
    # kuyruk kanadı: küçük dönen çizgi
    r = int(7 * abs(math.sin(th * 2 + 0.6))) + 1
    d.line([(5, 12 - r), (5, 12 + r)], fill=renk('b8bccb'))
    d.point((5, 12), fill=renk('2a2c38'))
    return cerceve(im)


def mekik_govde():
    W, H = 88, 34
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    beyaz, golge, koyu = renk('eef0f8'), renk('a9b2c8'), renk('2a2c38')
    kirmizi, mavi, cam = renk('d8443a'), renk('3a6ad0'), renk('8fd8f0')
    # ana gövde
    d.polygon([(18, 12), (60, 10), (74, 14), (82, 18), (74, 22), (60, 24), (18, 24)], fill=beyaz)
    d.polygon([(18, 19), (74, 19), (82, 18), (74, 22), (60, 24), (18, 24)], fill=golge)
    # burun karoları (siyah)
    d.polygon([(72, 14), (82, 18), (74, 22), (70, 22), (74, 18)], fill=koyu)
    # kokpit
    d.polygon([(62, 12), (70, 14), (72, 16), (62, 16)], fill=cam)
    # şerit
    d.rectangle([22, 17, 60, 18], fill=mavi)
    d.rectangle([22, 19, 40, 19], fill=kirmizi)
    # delta kanat (alta)
    d.polygon([(16, 22), (56, 22), (30, 31), (14, 31)], fill=golge)
    d.polygon([(18, 22), (56, 22), (46, 26), (24, 26)], fill=beyaz)
    d.line([(14, 31), (30, 31)], fill=koyu)
    # dikey kuyruk
    d.polygon([(14, 4), (24, 4), (28, 12), (16, 12)], fill=beyaz)
    d.rectangle([14, 4, 16, 8], fill=kirmizi)
    # motor nozulları
    d.rectangle([12, 13, 17, 15], fill=koyu)
    d.rectangle([12, 18, 17, 20], fill=koyu)
    d.rectangle([12, 22, 17, 23], fill=koyu)
    return im


def mekik_kare(k):
    im = mekik_govde()
    if k == 0:
        return cerceve(im)
    d = ImageDraw.Draw(im, 'RGBA')
    uz = 11 + 4 * (k % 2)
    for y0, h in ((13, 3), (18, 3), (22, 2)):
        d.rectangle([12 - uz, y0, 11, y0 + h - 1], fill=renk('ff9a2a'))
        d.rectangle([12 - uz + 4, y0, 11, y0 + h - 1], fill=renk('ffe27a'))
        d.rectangle([12 - uz // 2, y0 + (1 if h > 2 else 0), 11, y0 + (1 if h > 2 else 0)], fill=renk('ffffff'))
    return cerceve(im)


def kamyon_kare(k):
    """k. tekerlek evresi (0..3, her biri 22.5 derece). Sağa bakar: kabin sağda, açık kasa solda."""
    W, H = 120, 52
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    zeytin, golge, isik = renk('5d6e3a'), renk('3b4727'), renk('88a05a')
    cam, cam2, gri = renk('9be0f0'), renk('4c9cc4'), renk('8a8fa0')
    # şasi
    d.rectangle([4, 32, 112, 38], fill=golge)
    # kasa: taban (y=30) + yan duvarlar (y 22-30) + bank
    d.rectangle([4, 30, 78, 34], fill=zeytin)
    d.rectangle([4, 22, 78, 29], fill=zeytin)
    d.rectangle([6, 24, 76, 27], fill=golge)
    d.rectangle([4, 22, 78, 23], fill=isik)
    d.rectangle([4, 22, 6, 33], fill=golge)
    # kabin
    d.polygon([(80, 14), (98, 14), (104, 26), (104, 36), (80, 36)], fill=zeytin)
    d.polygon([(84, 17), (97, 17), (102, 26), (84, 26)], fill=cam)
    d.polygon([(84, 22), (101, 24), (102, 26), (84, 26)], fill=cam2)
    d.rectangle([80, 14, 98, 15], fill=isik)
    # kaput + tampon + far
    d.rectangle([100, 26, 114, 38], fill=zeytin)
    d.rectangle([100, 26, 114, 27], fill=isik)
    d.rectangle([112, 33, 117, 37], fill=gri)
    d.rectangle([113, 28, 115, 30], fill=renk('ffe27a'))
    # turuncu şerit + çamurluk
    d.rectangle([8, 35, 108, 36], fill=renk('e8892c'))
    # tekerlekler: arka ikili + ön
    for cx in (20, 40, 92):
        d.ellipse([cx - 9, 34, cx + 9, 51], fill=renk('1b1a26'))
        d.ellipse([cx - 6, 37, cx + 6, 49], fill=renk('3a3c48'))
        a0 = math.radians(22.5 * k)
        for q in range(4):
            a = a0 + q * math.pi / 2
            d.line([(cx, 43), (cx + 6 * math.cos(a), 43 + 6 * math.sin(a))], fill=renk('a0a4b4'))
        d.ellipse([cx - 2, 41, cx + 2, 45], fill=gri)
    return cerceve(im)


def seri(kareler, ad):
    w, h = kareler[0].size
    sheet = Image.new('RGBA', (w * len(kareler), h), (0, 0, 0, 0))
    for i, k in enumerate(kareler):
        sheet.paste(k, (i * w, 0))
    os.makedirs(OUT, exist_ok=True)
    sheet.save(os.path.join(OUT, ad))
    print(ad, sheet.size)


if __name__ == '__main__':
    seri([heli_kare(k) for k in range(6)], 'helikopter.png')
    seri([mekik_kare(k) for k in range(3)], 'mekik.png')
    seri([kamyon_kare(k) for k in range(4)], 'kamyon.png')
