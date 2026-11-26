"""v5.52: kullanıcının çizdiği arka planlar (kaynak/b2_demir_fabrika.png, kaynak/b4_neon_sehir.png,
1672x941). Yöntem arkaplan_v516/v538 ile aynı: sahne tek bir statik "gök" katmanına
konur (alan ortalamalı küçültme = BOX, yakın komşu süzgeç, 64 renk), kenar dikişsiz,
oynanabilirlik için temaya doğru koyulaştırılır (koyu()). Eski katmanlar
assets/<tema>/bg/eski/ altına alınır (demir'de v5.38 SD çelikhane eski/v538/ altında).

  demir: katman '1' = fabrika (426x324: sahne 240 satır, üstte 84 satır tavan uzantısı;
         tscn'de katman y=-84 olduğundan sahne ekrana tam oturur); '2'-'5' boş (eski siluetler sahneyi örtüyordu).
         Duvar dokusu (assets/demir/duvar_doku.png) yeni paletin mor-turuncusuna çekilir
         (özgün v5.38 dokusu eski/duvar_doku_v538.png).
  neon : cati_gok ve zirve_gok = şehir (426x320: sahne 240 satır altta, üstte 80 satır
         fırtına bulutuna giden degrade). tscn'de y=-80 ve dikey paralaks 0.13: kamera
         yükseldikçe katman aşağı kayar, üst bulutlar görünür. cati_uzak/orta/on boş
         (eski ince şehir/çatı siluetleri yeni sahneyi örter); zirve_sehir boş.
Kullanım (bu klasörden): python3 arkaplan_v552.py demir|neon [onizle]
"""
import os
import shutil
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sd'))
from arkaplan import _kucult, _dikissiz          # noqa: E402
from arkaplan_v516 import koyu, bos, ton, yaz, ONIZLE   # noqa: E402

KOK = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
KAYNAK = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'kaynak')
VIEW = (426, 240)


def sahne(ad, boyut=VIEW, renk=64):
    im = Image.open(os.path.join(KAYNAK, ad)).convert('RGBA')
    a = _kucult(im, (boyut[0] + 32, boyut[1]), renk)
    return Image.fromarray(_dikissiz(a), 'RGBA')


def yedekle(tema, dosyalar, alt='v538'):
    """Yazmadan önce şimdiki hali eski/<alt>/ altına koyar (varsa dokunmaz)."""
    d = os.path.join(KOK, 'assets', tema, 'bg')
    os.makedirs(os.path.join(d, 'eski', alt), exist_ok=True)
    for f in dosyalar:
        h = os.path.join(d, 'eski', alt, f + '.png')
        if os.path.exists(os.path.join(d, f + '.png')) and not os.path.exists(h):
            shutil.copy(os.path.join(d, f + '.png'), h)


# ---------------------------------------------------------------- DEMİR ----
ONIZLE['demir'] = [('fabrika', [('1', 0, .04)])]
TAVAN = 84


def demir(onizle=False):
    yedekle('demir', ['1', '2', '3', '4', '5'])
    s = sahne('b2_demir_fabrika.png')
    # üst uzantı: sahnenin üst kenarının aynası (tavan kirişleri), alta doğru koyulaşan
    c = np.zeros((TAVAN + VIEW[1], VIEW[0], 4), np.uint8)
    c[TAVAN:] = np.asarray(s)
    c[:TAVAN] = np.asarray(s)[:TAVAN][::-1]
    im = Image.fromarray(c, 'RGBA')
    im = koyu(im, (22, 12, 34), .38)
    k = {'1': im, '2': bos((576, 324)), '3': bos((576, 324)), '4': bos((576, 324)), '5': bos((576, 324))}
    yaz('demir', k, onizle)


def demir_duvar(onizle=False, ton_rgb=(34, 16, 34), guc=.55):
    """duvar_doku.png'yi yeni fabrikanın mor-turuncusuna (erik moru) çeker."""
    yol = os.path.join(KOK, 'assets', 'demir', 'duvar_doku.png')
    yedek = os.path.join(KOK, 'assets', 'demir', 'eski_duvar_doku_v538.png')
    if not os.path.exists(yedek):
        shutil.copy(yol, yedek)
    a = np.asarray(Image.open(yedek).convert('RGB')).astype(np.float32)
    ort = a.reshape(-1, 3).mean(0)
    hedef = np.array(ton_rgb, np.float32) * (ort.mean() / np.mean(ton_rgb))
    kaz = (hedef / ort)
    a = a * (1 + (kaz - 1) * guc)
    im = Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGB')
    q = im.quantize(colors=20, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGBA')
    if not onizle:
        q.save(yol)
    return q


# ----------------------------------------------------------------- NEON ----
ONIZLE['neon'] = [('cati', [('cati_gok', 0, 0)]),
                  ('zirve', [('zirve_gok', 0, 0)])]
UST = 80
FIRTINA = (8, 10, 34)


def uzat_ust(s, n, renk):
    """Sahnenin üstüne n satırlık uzantı: üst kenar renkleri yatayda bulanıklaştırılıp
    yukarı doğru fırtına rengine koyulaşır (bulut bandı)."""
    a = np.asarray(s).astype(np.float32)
    kenar = a[:6, :, :3].mean(0)
    kenar = ndimage.gaussian_filter1d(kenar, 14, axis=0, mode='wrap')
    t = np.linspace(1, 0, n)[:, None, None] ** 1.2          # 1: sahneye bitişik, 0: en üst
    # hafif bulut dokusu: düşük frekanslı gürültü
    rng = np.random.default_rng(552)
    g = ndimage.gaussian_filter(rng.standard_normal((n, a.shape[1])), (5, 18), mode='wrap')
    g = g / np.abs(g).max()
    ust = kenar[None] * (.55 + .45 * t) + np.array(renk, np.float32) * (1 - t) * .6
    ust = ust * (1 + .22 * g[..., None])
    c = np.zeros((n + a.shape[0], a.shape[1], 4), np.uint8)
    c[..., 3] = 255
    c[:n, :, :3] = ust.clip(0, 255).astype('uint8')
    c[n:] = a.astype('uint8')
    return Image.fromarray(c, 'RGBA')


def neon(onizle=False):
    s = sahne('b4_neon_sehir.png')
    im = uzat_ust(s, UST, FIRTINA)
    # fırtınalı gece: mavi-mora koyulaştır (mermiler/düşmanlar okunsun)
    im = koyu(im, (8, 8, 30), .34)
    # renk sayısı: uzantı degradesi bantlanmasın diye 64'e yeniden kuantala
    im = Image.fromarray(np.asarray(im.convert('RGB').quantize(colors=64, method=Image.Quantize.MEDIANCUT,
                                                              dither=Image.Dither.NONE).convert('RGBA')), 'RGBA')
    k = {'cati_gok': im, 'zirve_gok': im,
         'cati_uzak': bos((96, 160)), 'cati_orta': bos((144, 160)),
         'zirve_sehir': bos((96, 130))}
    k['cati_on'] = bos((272, 160))
    yaz('neon', k, onizle)


if __name__ == '__main__':
    onz = 'onizle' in sys.argv
    if 'demir' in sys.argv:
        demir(onz)
        demir_duvar(onz)
    if 'neon' in sys.argv:
        neon(onz)
