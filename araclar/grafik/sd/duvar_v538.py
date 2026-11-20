"""v5.38: arka duvar dokusu (demir = bölüm 2, cekirdek = bölüm 11).

SD kaynağından (1024x1024, kaynak/duvar_v538/) bir kare kesilir, 3x küçültülür (BOX),
her iki eksende DİKİŞSİZ yapılır (kenar karışımı), koyulaştırılır / kontrastı düşürülür
(oynanabilirlik: ön plan okunsun), palete oturtulur ve assets/<tema>/duvar_doku.png olarak
yazılır. Oyunda game/arka_doku.gd bu dokuyu Arka katmanının duvar karolarına dünya
koordinatına hizalı basar.

Kullanım: python3 araclar/grafik/sd/duvar_v538.py [demir|cekirdek] [--onizleme DIZIN]
"""
import glob
import json
import os
import sys

import numpy as np
from PIL import Image

KOK = os.path.normpath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
KAYNAK = os.path.join(KOK, 'araclar', 'grafik', 'sd', 'kaynak', 'duvar_v538')

# tema -> kaynak etiketi, dosya sırası, kesim (x, y, kenar px), çıkış boyutu, hedef parlaklık/kontrast
AYAR = {
    'demir': dict(etiket='1643298298', sira=1, kutu=(0, 0, 1024), boyut=256,
                  ort=20.0, sapma=8.5, doygun=1.0, renk=20, ton=(22, 16, 42), ton_k=0.8),
    'cekirdek': dict(etiket='227869735', sira=4, kutu=(0, 0, 1024), boyut=256,
                     ort=25.0, sapma=9.0, doygun=0.45, renk=20, ton=(26, 24, 31), ton_k=0.8),
}
BINDIRME = 32   # küçültülmüş px; sağ/alt kenar sol/üst ile bu kadar harmanlanır


def lum(a):
    return a[..., 0] * 0.2126 + a[..., 1] * 0.7152 + a[..., 2] * 0.0722


def dikissiz(a, b=BINDIRME):
    """Her iki eksende dikişsiz: (H+b, W+b) girdi -> (H, W) çıktı. Sağ/alt b piksel
    sol/üst başa doğru çapraz harmanlanır; döşenince dikiş görünmez."""
    H, W = a.shape[0] - b, a.shape[1] - b
    out = a[:H, :W].copy()
    # yatay
    t = ((np.arange(b) + 0.5) / b)[None, :, None]          # 0: sağ uç, 1: sol baş
    sag = a[:, W:W + b]                                    # (H+b, b)
    out_x = np.concatenate([a[:, :b] * t + sag * (1 - t), a[:, b:W]], axis=1)   # (H+b, W)
    # dikey
    t2 = ((np.arange(b) + 0.5) / b)[:, None, None]
    alt = out_x[H:H + b]
    ust = out_x[:b] * t2 + alt * (1 - t2)
    return np.concatenate([ust, out_x[b:H]], axis=0)


def uret(tema):
    c = AYAR[tema]
    dosya = [f for f in sorted(glob.glob(os.path.join(KAYNAK, '*' + c['etiket'] + '*.png')))][c['sira'] - 1]
    im = Image.open(dosya).convert('RGB')
    x, y, k = c['kutu']
    im = im.crop((x, y, x + k, y + k))
    S = c['boyut']
    # kaynak 1024 -> S + BINDIRME (BOX = piksel sanatı için en yakın komşuya yakın, keskin)
    a = np.asarray(im.resize((S + BINDIRME, S + BINDIRME), Image.BOX)).astype(np.float32)
    a = dikissiz(a)
    # doygunluğu kıs (cekirdek'te büyük parlak kırmızı alanlar dikkat çekmesin)
    g = lum(a)[..., None]
    a = g + (a - g) * c['doygun']
    # ton: mevcut duvarın ortalama rengine doğru kaydır (özel karolarla / çevreyle uyum)
    ort_renk = a.reshape(-1, 3).mean(0)
    kazanc = (np.array(c['ton'], np.float32) / np.mean(c['ton'])) / (ort_renk / ort_renk.mean())
    a = a * (1 + (kazanc - 1) * c['ton_k'])
    # kontrastı düşür + hedef ortalamaya koyulaştır
    g = lum(a)
    m, s = g.mean(), g.std()
    hedef = (g - m) * (c['sapma'] / s) + c['ort']
    # aydınlık oranını koruyarak renkleri ölçekle (ton korunur)
    oran = np.clip(hedef, 1.0, None) / np.clip(g, 1.0, None)
    a = np.clip(a * oran[..., None], 0, 255)
    # palete oturt: orta kesim, dither yok
    q = Image.fromarray(a.astype('uint8'), 'RGB').quantize(
        colors=c['renk'], method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGBA')
    return q


def onizleme(img, yol, kat=3):
    S = img.width
    b = Image.new('RGBA', (S * kat, S * kat))
    for i in range(kat):
        for j in range(kat):
            b.paste(img, (i * S, j * S))
    b = b.resize((b.width * 2, b.height * 2), Image.NEAREST)
    b.save(yol)


if __name__ == '__main__':
    temalar = [t for t in sys.argv[1:] if t in AYAR] or list(AYAR)
    onz = sys.argv[sys.argv.index('--onizleme') + 1] if '--onizleme' in sys.argv else None
    for t in temalar:
        img = uret(t)
        if onz:
            os.makedirs(onz, exist_ok=True)
            onizleme(img, os.path.join(onz, 'doku_' + t + '.png'))
        else:
            yol = os.path.join(KOK, 'assets', t, 'duvar_doku.png')
            img.save(yol)
            a = np.asarray(img.convert('RGB')).astype(np.float32)
            print(t, yol, img.size, 'ort', round(float(lum(a).mean()), 1), 'sapma', round(float(lum(a).std()), 1))
