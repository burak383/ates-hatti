"""v5.9: Demir Zihin, Kovan Zihni, Derin Kraken (Su Anası) şeritleri.
Kaynaklar kaynak/ içinde; kutular kaynak ölçeğinde (önce işlenmiş hali 202/208
genişlikte çıktığı için "temel" genişliğe göre verilir ve ölçeklenir)."""
import sys
from PIL import Image
import numpy as np
from sd_isle import isle
from serit_yap import serit_yap, hasar_yap, parlat_goz, kutulari_ciz

A = '../../../assets/v57/patron/'
K = 'kaynak/2026-11-09_'
F = 208
CAPA = (104, 207)


def olc(k, s):
    return tuple(int(round(v * s)) for v in k)


def kur(ad, kaynak, genis, temel, renk=40, tol=40, golgeli=True):
    isle(kaynak, ad + '.png', genis, False, renk=renk, tol=tol, golgeli=golgeli)
    im = Image.open(ad + '.png')
    s = im.width / float(temel)
    ofset = ((F - im.width) // 2, CAPA[1] - im.height)
    return s, ofset, im.size


def cerceve(k, s, ofset):
    x, y, w, h = olc(k, s)
    return (x + ofset[0], y + ofset[1], w, h)


def nokta(p, s, ofset):
    x, y = olc(p, s)
    return (x + ofset[0], y + ofset[1])


def kraken_gozleri(yol, merkezler):
    a = np.array(Image.open(yol).convert('RGBA')).astype(float)
    for cx, cy in merkezler:
        for y in range(cy - 7, cy + 8):
            for x in range(cx - 7, cx + 8):
                r, g, b, al = a[y, x]
                if al > 0 and abs(r - g) < 18 and abs(g - b) < 18 and r > 90:
                    t = max(0.0, 1 - ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5 / 5.0)
                    a[y, x, :3] = np.array([255, 90, 40]) * (1 - t) + np.array([255, 240, 150]) * t
    Image.fromarray(a.astype('uint8')).save(yol)


sonuc = {}

# DEMİR ZİHİN
s, o, boy = kur('demir_zihin', K + '22-42-23-sd_xl_base_1.0_0.9vae-1213315538 (2-4).png', 164, 202)
parlat_goz('demir_zihin.png', 'demir_zihin.png', [olc(k, s) for k in [(78, 44, 22, 16), (104, 44, 22, 16)]])
hasar_yap('demir_zihin.png', 'demir_zihin_hasar.png', sondur=[olc(k, s) for k in [(80, 46, 18, 12), (106, 46, 18, 12)]],
          parlat=[olc((80, 93, 42, 20), s)], catlak=9)
p = [('SOL GÖZ', cerceve((74, 40, 26, 22), s, o), nokta((90, 53), s, o)),
     ('SAĞ GÖZ', cerceve((102, 40, 26, 22), s, o), nokta((114, 53), s, o)),
     ('ÇEKİRDEK', cerceve((78, 90, 46, 24), s, o), nokta((101, 103), s, o))]
serit_yap('demir_zihin.png', A + 'demir_zihin', F, o, [p[0][2], p[1][2]])
serit_yap('demir_zihin_hasar.png', A + 'demir_zihin_hasar', F, o, [p[2][2]])
sonuc['demir_zihin'] = (o, boy, p)

# KOVAN ZİHNİ
s, o, boy = kur('kovan_zihni', K + '22-43-19-sd_xl_base_1.0_0.9vae-460462614 (2-4).png', 160, 202)
# en büyük parça dışındakileri (alttaki yavru) at
a = np.array(Image.open('kovan_zihni.png'))
from scipy import ndimage
lab, n = ndimage.label(a[:, :, 3] > 0, structure=np.ones((3, 3)))
sz = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
a[lab != 1 + int(np.argmax(sz))] = 0
im = Image.fromarray(a)
im = im.crop(im.getbbox())
im.save('kovan_zihni.png')
o = ((F - im.width) // 2, CAPA[1] - im.height)
boy = im.size
parlat_goz('kovan_zihni.png', 'kovan_zihni.png', [olc(k, s) for k in [(85, 121, 14, 12), (107, 121, 14, 12)]])
hasar_yap('kovan_zihni.png', 'kovan_zihni_hasar.png', kizart=[olc(k, s) for k in [(20, 8, 80, 92), (102, 8, 80, 92)]],
          catlak=11, tohum=3)
p = [('SOL LOB', cerceve((24, 12, 72, 84), s, o), nokta((60, 40), s, o)),
     ('SAĞ LOB', cerceve((106, 12, 72, 84), s, o), nokta((142, 40), s, o)),
     ('ZİHİN', cerceve((78, 106, 48, 58), s, o), nokta((102, 140), s, o))]
serit_yap('kovan_zihni.png', A + 'kovan_zihni', F, o, [p[2][2]])
serit_yap('kovan_zihni_hasar.png', A + 'kovan_zihni_hasar', F, o, [p[2][2]])
sonuc['kovan_zihni'] = (o, boy, p)

# DERİN KRAKEN (SU ANASI)
s, o, boy = kur('kraken', K + '22-44-05-sd_xl_base_1.0_0.9vae-2102811382 (3-4).png', 176, 208, renk=64, tol=8,
                golgeli=False)
kraken_gozleri('kraken.png', [olc((83, 75), s), olc((126, 75), s)])
p = [('SOL KOL', cerceve((2, 24, 46, 74), s, o), nokta((24, 40), s, o)),
     ('SAĞ KOL', cerceve((160, 24, 46, 74), s, o), nokta((184, 40), s, o)),
     ('GÖZ', cerceve((82, 4, 46, 36), s, o), nokta((105, 22), s, o))]
serit_yap('kraken.png', A + 'derin_kraken', F, o, [p[2][2]], ucan=True)
sonuc['derin_kraken'] = (o, boy, p)

for ad, (o, boy, p) in sonuc.items():
    print(ad, 'ofset', o, 'boy', boy)
    for n, k, m in p:
        print('   parca("%s", Rect2%s, Vector2%s)' % (n, k, m))
    if len(sys.argv) > 1:
        kutulari_ciz({'demir_zihin': 'demir_zihin.png', 'kovan_zihni': 'kovan_zihni.png',
                      'derin_kraken': 'kraken.png'}[ad], sys.argv[1] + '/k_' + ad + '.png', F, o,
                     [(n[:4], k, m) for n, k, m in p], CAPA)
