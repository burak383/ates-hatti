"""v3.5, 2. aşama "İstila": the comic panels of levels 11-20 and the new end
(the same painter as hikaye_kareler.py, the same size: 406 x 144, some
wider for the slow pan). Writes ../../assets/hikaye/k_<name>.png.

    python3 hikaye_kareler_v35.py [name ...]
"""
import math
import os
import random

from PIL import Image, ImageDraw

import hikaye_kareler as K

A = K.A
W, H = K.W, K.H


def bg(tema, ad):
    return os.path.join(A, tema, 'bg', ad + '.png')


def patron(ad, anim='Idle', kare=0):
    s = K.resim(os.path.join(A, 'v35', 'patron', ad, anim + '.png'))
    k = s.height
    return s.crop((kare * k, 0, kare * k + k, k))


def gemi(im, cx, cy, olcek=1.0, renk=(40, 10, 40)):
    """The hive's mothership: a huge organic shell with glowing pores."""
    d = ImageDraw.Draw(im)
    pts = []
    for i in range(40):
        a = i / 40 * math.tau
        r = (1 + 0.12 * math.sin(a * 5) + 0.06 * math.sin(a * 11))
        pts.append((cx + math.cos(a) * 120 * olcek * r, cy + math.sin(a) * 34 * olcek * r))
    d.polygon(pts, fill=renk + (255,))
    rnd = random.Random(5)
    for _ in range(int(40 * olcek)):
        a = rnd.random() * math.tau
        rr = rnd.random() * 0.8
        x = cx + math.cos(a) * 110 * olcek * rr
        y = cy + math.sin(a) * 28 * olcek * rr
        d.point((x, y), fill=(255, 120, 230, 255))
    K.ates_isigi(im, cx, cy + 20 * olcek, int(60 * olcek), (255, 80, 200), 0.35)


def asama2():
    im = K.gradyan(W, H, (30, 4, 20), (4, 2, 6))
    K.yildiz(im, 90, 7)
    d = ImageDraw.Draw(im)
    d.ellipse([-80, 96, 486, 300], fill=(30, 60, 110))
    d.ellipse([-70, 100, 476, 300], fill=(40, 90, 150))
    gemi(im, 300, 40, 0.7)
    for i in range(7):
        x = 60 + i * 50
        d.line([x, 0, x - 30, 60], fill=(255, 140, 220), width=1)
    K.metin(im, 'İKİNCİ AŞAMA', W // 2, 64, 24, (255, 120, 210), orta=True)
    K.metin(im, 'İSTİLA', W // 2, 92, 32, (255, 255, 255), orta=True)
    return K.kaydet(im, 'asama2')


def sinyal_uzay():
    im = K.gradyan(W, H, (4, 4, 12), (10, 4, 20))
    K.yildiz(im, 140, 9)
    d = ImageDraw.Draw(im)
    d.ellipse([20, 70, 160, 210], fill=(30, 70, 130))
    d.ellipse([30, 74, 156, 200], fill=(50, 110, 170))
    for i in range(30):
        x = 140 + i * 9
        d.line([x, 110 - i * 3, x + 6, 108 - i * 3], fill=(255, 60, 60), width=2)
    K.ates_isigi(im, 390, 20, 50, (255, 60, 60), 0.6)
    K.metin(im, '...BURADAYIZ...', 250, 120, 16, (255, 90, 90), None)
    return K.kaydet(im, 'sinyal_uzay')


def meteor_yagmuru():
    w = 436
    im = Image.new('RGBA', (w, H))
    K.katman(im, bg('dusus', 'dusus_gok'), y=-30)
    K.katman(im, bg('dusus', 'dusus_meteor'), y=0)
    K.katman(im, bg('dusus', 'dusus_meteor'), y=-20, x=120)
    K.katman(im, bg('dusus', 'dusus_orman'), y=40)
    K._yer(im, 124, (34, 24, 20), (70, 50, 30))
    K.ates_isigi(im, 320, 110, 90, (255, 120, 40), 0.5)
    K.patlama(im, 330, 112, 3, 1.0)
    K.koy(im, 'pk_02_0', 110, 124, 2)
    K.koy(im, 'pm_02_0', 150, 124, 2, ayna=True)
    return K.kaydet(im, 'meteor_yagmuru')


def tohum_krater():
    w = 446
    im = Image.new('RGBA', (w, H))
    K.katman(im, bg('dusus', 'dusus_gok'), y=-40)
    K.katman(im, bg('dusus', 'dusus_dag'), y=30)
    p = patron('tohum_kovani')
    K.yapistir(im, p.crop((0, 40, 176, 176)), 230, 8)
    K._yer(im, 134, (40, 28, 26), (80, 50, 40))
    K.koy(im, 'pk_02_0', 120, 134, 2)
    return K.kaydet(im, 'tohum_krater')


def karantina_sehir():
    w = 436
    im = Image.new('RGBA', (w, H))
    K.katman(im, bg('karantina', 'karantina_gok'), y=-40)
    K.katman(im, bg('karantina', 'karantina_uzak'), y=10)
    K.katman(im, bg('karantina', 'karantina_bina'), y=20)
    K.katman(im, bg('karantina', 'karantina_kovan'), y=18)
    d = ImageDraw.Draw(im)
    for x in (60, 330):
        K.ates_isigi(im, x, 30, 40, (255, 40, 40), 0.5)
    K.metin(im, 'KARANTİNA', 300, 112, 16, (255, 220, 60), None)
    K.koy(im, 'x_kos_0', 200, 134, 2)
    return K.kaydet(im, 'karantina_sehir')


def kanal_giris():
    im = Image.new('RGBA', (W + 30, H))
    K.katman(im, bg('kanal', 'kanal_duvar'), y=-40)
    K.katman(im, bg('kanal', 'kanal_boru'), y=-20)
    K._yer(im, 118, (40, 70, 30), (90, 140, 60))
    K.koy(im, 'kurbaga_yuru_0', 300, 118, 2, ayna=True)
    K.koy(im, 'yumurta_1', 150, 118, 2)
    K.koy(im, 'pk_02_0', 60, 118, 2)
    return K.kaydet(im, 'kanal_giris')


def batik_us():
    w = 446
    im = Image.new('RGBA', (w, H))
    K.katman(im, bg('batik', 'batik_su'), y=-20)
    K.katman(im, bg('batik', 'batik_kaya'), y=-60)
    p = patron('derin_kraken')
    K.yapistir(im, p.crop((0, 40, 208, 200)), 230, -10)
    K.koy(im, 'balik_0', 120, 60, 2)
    K.koy(im, 'mayin', 80, 100, 1)
    return K.kaydet(im, 'batik_us')


def magara_yumurta():
    im = Image.new('RGBA', (W + 30, H))
    K.katman(im, bg('magara', 'magara_bg'), y=-50)
    K.katman(im, bg('magara', 'magara_orta'), y=-30)
    K._yer(im, 122, (60, 30, 90), (180, 120, 230))
    for x in (90, 170, 250, 320):
        K.koy(im, 'yumurta_%d' % (x % 4), x, 122, 2)
    K.ates_isigi(im, 200, 100, 120, (255, 90, 220), 0.35)
    return K.kaydet(im, 'magara_yumurta')


def orman_spor():
    im = Image.new('RGBA', (W + 30, H))
    K.katman(im, bg('yaban', 'yaban_gok'), y=-40)
    K.katman(im, bg('yaban', 'yaban_uzak'), y=-60)
    K.katman(im, bg('yaban', 'yaban_orta'), y=-80)
    for i, (x, y) in enumerate(((80, 50), (150, 30), (230, 70), (300, 40), (360, 80))):
        K.koy(im, 'spor_%d' % (i % 4), x, y, 2)
    K.koy(im, 'pm_02_0', 200, 140, 2)
    return K.kaydet(im, 'orman_spor')


def kalinti_kesif():
    w = 446
    im = Image.new('RGBA', (w, H))
    K.katman(im, bg('kalinti', 'kalinti_gok'), y=-40)
    K.katman(im, bg('kalinti', 'kalinti_uzak'), y=10)
    K.katman(im, bg('kalinti', 'kalinti_kule'), y=-20)
    K._yer(im, 128, (200, 150, 100), (240, 210, 160))
    p = patron('kadim_bekci')
    K.yapistir(im, p.resize((144, 144), Image.NEAREST).crop((0, 20, 144, 144)), 270, 4)
    K.koy(im, 'pk_02_0', 100, 128, 2)
    K.koy(im, 'pm_02_0', 140, 128, 2)
    return K.kaydet(im, 'kalinti_kesif')


def asansor_kalkis():
    im = Image.new('RGBA', (W, H + 30))
    K.katman(im, bg('asansor', 'asansor_gok'), y=0)
    K.katman(im, bg('asansor', 'asansor_yildiz'), y=0)
    K.katman(im, bg('asansor', 'asansor_gezegen'), y=-40)
    K.katman(im, bg('asansor', 'asansor_kablo'), y=0)
    gemi(im, 120, 30, 0.5)
    return K.kaydet(im, 'asansor_kalkis')


def ana_gemi():
    w = 466
    im = K.gradyan(w, H, (6, 2, 12), (2, 2, 6))
    K.yildiz(im, 120, 21)
    d = ImageDraw.Draw(im)
    d.ellipse([-60, 100, 520, 400], fill=(30, 70, 130))
    gemi(im, 260, 60, 1.3)
    return K.kaydet(im, 'ana_gemi')


def kovan_zihin_yuz():
    im = K.gradyan(W, H, (30, 4, 16), (6, 0, 4))
    p = patron('kovan_zihni', 'Attack')
    K.yapistir(im, p.crop((0, 20, 208, 164)), W // 2 - 104, 0)
    return K.kaydet(im, 'kovan_zihin_yuz')


def gemi_patlama():
    im = K.gradyan(W, H, (8, 4, 20), (2, 2, 6))
    K.yildiz(im, 100, 33)
    d = ImageDraw.Draw(im)
    d.ellipse([-60, 100, 470, 360], fill=(30, 70, 130))
    gemi(im, 220, 50, 1.0, (60, 20, 40))
    for x, y, k, s in ((160, 40, 4, 1.4), (260, 60, 5, 1.2), (220, 30, 3, 1.6), (300, 50, 6, 1.0)):
        K.patlama(im, x, y, k, s)
    K.hiz_cizgileri(im, 220, 50, (255, 230, 200), 50, 7, 80)
    return K.kaydet(im, 'gemi_patlama')


def son2_safak():
    w = 446
    im = K.gradyan(w, H, (255, 160, 120), (255, 230, 190))
    K.katman(im, os.path.join(A, 'bg', 'daglar.png'), y=40)
    K.katman(im, os.path.join(A, 'bg', 'tepeler.png'), y=72)
    K._yer(im, 128, (90, 60, 40), (120, 200, 80))
    d = ImageDraw.Draw(im)
    rnd = random.Random(4)
    for _ in range(9):
        x, y = rnd.randrange(w), rnd.randrange(10, 70)
        d.line([x, y, x - 14, y - 8], fill=(255, 250, 220), width=1)
    K.koy(im, 'bayrak_1', 230, 128, 2)
    K.koy(im, 'pk_02_0', 200, 128, 2)
    K.koy(im, 'pm_02_0', 262, 128, 2, ayna=True)
    return K.kaydet(im, 'son2_safak')


KARELER = [asama2, sinyal_uzay, meteor_yagmuru, tohum_krater, karantina_sehir, kanal_giris, batik_us,
           magara_yumurta, orman_spor, kalinti_kesif, asansor_kalkis, ana_gemi, kovan_zihin_yuz,
           gemi_patlama, son2_safak]


if __name__ == '__main__':
    import sys
    sadece = sys.argv[1:]
    n = 0
    for f in KARELER:
        if not sadece or f.__name__ in sadece:
            f()
            n += 1
    print('hikaye_kareler_v35: %d kare' % n)
