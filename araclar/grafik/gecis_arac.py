"""v5.33: bölüm geçişi sinematiğinin araçları (yan görünüş, sağa bakar):
  assets/gecis/helikopter.png  taşıma helikopteri, 6 kare (dönen pervane), her kare 72x34
  assets/gecis/kamyon.png      askerî nakliye kamyonu ARKA katmanı, 4 kare (dönen tekerler), her kare 120x64;
                               v5.34: + kamyon_on.png (yan kapak, ön katman), kamyon_kapak.png (arka kapak, 5 kare),
                               tekne_on.png (teknenin küpeştesi, ön katman)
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


# v5.34: kamyon artık gerçek bir kasalı araç. Üç katman (hepsi sağa bakar, aynı merkez noktası):
#   kamyon.png        arka katman (4 kare, dönen tekerler): şasi, kabin, kasa içi (karşı yan duvarın iç yüzü,
#                     ön duvar, yarım branda); komandolar bunun ÖNÜNDE çizilir
#   kamyon_on.png     ön katman (1 kare): yakın yan kapak; komandoların ÖNÜNDE çizilir, oturan komandonun
#                     belden aşağısını örter
#   kamyon_kapak.png  arka kapak (5 kare, her biri 40x46): menteşe hücrede (34, 28); kare 0 kapalı (dikey),
#                     kare 4 sonuna kadar inik (yatayın 30 derece altı)
# Kamyon hücresi 120x64: zemin çizgisi y=64, kasa zemini y=42 (yerden 22 px), yan kapak tepesi y=24.
KW, KH = 120, 64
KASA_ZEMIN = 42
KAPAK_BOY = 20
KAPAK_ACILAR = (90, 58, 26, -4, -30)


def kamyon_kare(k):
    """k. tekerlek evresi (0..3, her biri 22.5 derece). Kabin sağda, açık kasa solda (arka katman)."""
    im = Image.new('RGBA', (KW, KH), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    zeytin, golge, isik = renk('5d6e3a'), renk('3b4727'), renk('88a05a')
    cam, cam2, gri = renk('9be0f0'), renk('4c9cc4'), renk('8a8fa0')
    # şasi + kasa tabanı (tahta)
    d.rectangle([4, 47, 112, 51], fill=golge)
    d.rectangle([4, KASA_ZEMIN, 79, 46], fill=renk('7a5a38'))
    d.rectangle([4, KASA_ZEMIN, 79, KASA_ZEMIN], fill=renk('a8814f'))
    # karşı yan duvarın iç yüzü (yakın duvardan 4 px yüksek görünür) + ön duvar
    d.rectangle([6, 19, 76, 41], fill=renk('34401f'))
    d.rectangle([6, 19, 76, 20], fill=renk('6f8445'))
    for x in range(10, 76, 12):
        d.rectangle([x, 21, x, 41], fill=renk('2a3418'))
    d.rectangle([72, 16, 79, 41], fill=zeytin)
    d.rectangle([72, 16, 79, 17], fill=isik)
    d.rectangle([72, 18, 73, 41], fill=golge)
    # yarım branda: ön üçte bir kasa üstü kapalı, arkası açık
    d.polygon([(54, 25), (58, 15), (79, 10), (79, 25)], fill=renk('6a7442'))
    d.polygon([(54, 25), (58, 15), (62, 15), (59, 25)], fill=renk('4e5830'))
    d.line([(58, 15), (79, 10)], fill=renk('98a868'))
    for x in (66, 73):
        d.line([(x, 14 - (x - 58) // 5), (x - 2, 25)], fill=renk('4e5830'))
    d.rectangle([54, 24, 79, 25], fill=renk('3b4727'))
    # kabin
    d.polygon([(80, 20), (98, 20), (104, 34), (104, 48), (80, 48)], fill=zeytin)
    d.polygon([(84, 24), (97, 24), (102, 34), (84, 34)], fill=cam)
    d.polygon([(84, 30), (101, 32), (102, 34), (84, 34)], fill=cam2)
    d.rectangle([80, 20, 98, 21], fill=isik)
    d.rectangle([80, 36, 104, 37], fill=golge)
    # kaput + tampon + far
    d.rectangle([100, 38, 114, 50], fill=zeytin)
    d.rectangle([100, 38, 114, 39], fill=isik)
    d.rectangle([112, 45, 117, 49], fill=gri)
    d.rectangle([113, 40, 115, 42], fill=renk('ffe27a'))
    # turuncu şerit
    d.rectangle([8, 48, 108, 49], fill=renk('e8892c'))
    # tekerlekler: arka ikili + ön (yer çizgisi y=64)
    for cx in (20, 40, 92):
        d.ellipse([cx - 9, 46, cx + 9, 63], fill=renk('1b1a26'))
        d.ellipse([cx - 6, 49, cx + 6, 61], fill=renk('3a3c48'))
        a0 = math.radians(22.5 * k)
        for q in range(4):
            a = a0 + q * math.pi / 2
            d.line([(cx, 55), (cx + 6 * math.cos(a), 55 + 6 * math.sin(a))], fill=renk('a0a4b4'))
        d.ellipse([cx - 2, 53, cx + 2, 57], fill=gri)
    return cerceve(im)


def kamyon_on():
    """Yakın yan kapak (ön katman): x 3..80, y 22..46, hücrede x=3, y=22'den başlar. Boyut 78x24."""
    W, H = 78, 24
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    zeytin, golge, isik = renk('5d6e3a'), renk('3b4727'), renk('88a05a')
    d.rectangle([0, 2, W - 1, H - 1], fill=zeytin)
    d.rectangle([0, 2, W - 1, 3], fill=isik)           # üst kenar (korkuluk)
    d.rectangle([0, 4, W - 1, 4], fill=renk('73894a'))
    d.rectangle([0, 9, W - 1, 9], fill=golge)          # tahta aralığı
    d.rectangle([0, 16, W - 1, 16], fill=golge)
    for x in range(8, W - 4, 14):                      # dikey takviye kaburgaları
        d.rectangle([x, 5, x + 1, H - 1], fill=golge)
        d.rectangle([x - 1, 5, x - 1, H - 1], fill=renk('4f6130'))
    d.rectangle([0, H - 3, W - 1, H - 1], fill=renk('2a3418'))
    # arka direk + ön direk
    d.rectangle([0, 0, 2, H - 1], fill=golge)
    d.rectangle([0, 0, 2, 1], fill=isik)
    d.rectangle([W - 3, 0, W - 1, H - 1], fill=golge)
    # beyaz yıldız işareti
    yx, yy = 36, 11
    for dx, dy in ((0, -3), (0, -2), (0, -1), (0, 0), (0, 1), (-3, -1), (-2, -1), (-1, -1), (1, -1), (2, -1), (3, -1),
                   (-2, 2), (2, 2), (-1, 1), (1, 1)):
        d.point((yx + dx, yy + dy), fill=renk('e8e8d8'))
    return cerceve(im)


def kamyon_kapak(k):
    """Arka kapak karesi: 40x46 hücre, menteşe (34, 28); kapak sola doğru uzanır (üst yüzü yürüyüş yüzeyi)."""
    im = Image.new('RGBA', (40, 46), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    a = math.radians(KAPAK_ACILAR[k])
    hx, hy = 34.0, 28.0
    dx, dy = -math.cos(a), -math.sin(a)
    nx, ny = dy, -dx
    T = 3.0
    p0 = (hx, hy)
    p1 = (hx + KAPAK_BOY * dx, hy + KAPAK_BOY * dy)
    p2 = (p1[0] + T * nx, p1[1] + T * ny)
    p3 = (hx + T * nx, hy + T * ny)
    d.polygon([p0, p1, p2, p3], fill=renk('4f6130'))
    d.line([p0, p1], fill=renk('88a05a'), width=1)
    # alt yüz koyu + ortada bir dikme (tahta aralığı)
    mid = (hx + 0.5 * KAPAK_BOY * dx + 1.5 * nx, hy + 0.5 * KAPAK_BOY * dy + 1.5 * ny)
    d.point((round(mid[0]), round(mid[1])), fill=renk('2a3418'))
    d.line([p3, p2], fill=renk('3b4727'))
    d.rectangle([round(hx) - 1, round(hy) - 1, round(hx) + 1, round(hy) + 1], fill=renk('8a8fa0'))
    return cerceve(im)


def tekne_on():
    """v5.34: teknenin yakın küpeştesi (ön katman): v53 tekne resminin x 10..78, y -4..13 bölgesi, 68x18.
    Çömelen komandoların belden aşağısını örter."""
    W, H = 68, 18
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    hull, hull_d, hull_l = renk('34507a'), renk('22344e'), renk('5478a6')
    steel, steel_d = renk('b8c0cc'), renk('6a7488')
    d.rectangle([0, 2, W - 1, H - 1], fill=hull)
    d.rectangle([0, 0, W - 1, 1], fill=steel)
    d.rectangle([0, 2, W - 1, 2], fill=steel_d)
    d.rectangle([0, 3, W - 1, 4], fill=hull_l)
    d.rectangle([0, H - 3, W - 1, H - 1], fill=hull_d)
    for x in range(6, W - 2, 12):
        d.rectangle([x, 5, x, H - 4], fill=hull_d)
        d.rectangle([x + 1, 5, x + 1, H - 4], fill=renk('46689a'))
    d.rectangle([W - 3, 0, W - 1, H - 1], fill=steel_d)
    d.rectangle([0, 0, 2, H - 1], fill=steel_d)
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
    seri([kamyon_on()], 'kamyon_on.png')
    seri([kamyon_kapak(k) for k in range(5)], 'kamyon_kapak.png')
    seri([tekne_on()], 'tekne_on.png')
