"""Büyük bir render'ı oyunun piksel görünümüne çevirir: kutu filtresiyle
küçült, saydamlığı keskinleştir, renkleri azalt (hafif dither), hafif
keskinleştir, 1 px koyu dış çizgi ekle (kenarı aydınlık yanda biraz açık)."""
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

DIS = (12, 10, 18)


def pikselle(giris, cikis, boyut, renk=40, dither=True):
    im = Image.open(giris).convert('RGBA')
    k = im.resize(boyut, Image.BOX)
    a = np.asarray(k).astype(np.float32)
    alfa = a[:, :, 3] > 110
    rgb = Image.fromarray(a[:, :, :3].astype(np.uint8), 'RGB')
    rgb = rgb.filter(ImageFilter.UnsharpMask(radius=1.0, percent=60, threshold=1))
    q = rgb.quantize(colors=renk, method=Image.Quantize.MEDIANCUT,
                     dither=Image.Dither.FLOYDSTEINBERG if dither else Image.Dither.NONE).convert('RGB')
    out = np.zeros((boyut[1], boyut[0], 4), np.uint8)
    out[:, :, :3] = np.asarray(q)
    out[:, :, 3] = np.where(alfa, 255, 0)
    # dış çizgi
    big = np.zeros((boyut[1] + 2, boyut[0] + 2, 4), np.uint8)
    big[1:-1, 1:-1] = out
    m = big[:, :, 3] > 0
    kenar = ndimage.binary_dilation(m, structure=[[0, 1, 0], [1, 1, 1], [0, 1, 0]]) & ~m
    big[kenar] = list(DIS) + [255]
    Image.fromarray(big, 'RGBA').save(cikis)
    print('yazıldı', cikis, (boyut[0] + 2, boyut[1] + 2))
