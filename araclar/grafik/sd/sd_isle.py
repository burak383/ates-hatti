"""v5.7: Stable Diffusion çıktısını (SDXL + Pixel Art XL, 1344x768) oyun
sprite'ına çevirir: arka planı ve gölgeyi sil, piksel ızgarasına indir
(yakl. 8x blok), kırp, renkleri azalt, 1 px koyu dış çizgi ekle.

    python3 sd_isle.py GIRIS.png CIKIS.png GENISLIK [--ayna]
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

DIS = (12, 10, 18)


def arka_plan_maskesi(rgb):
    """Kenarlardan taşan açık ve az doygun alan (beyaz/gri zemin + yumuşak gölge)."""
    a = rgb.astype(np.int32)
    mx = a.max(axis=2); mn = a.min(axis=2)
    doy = mx - mn
    acik = (mx > 150) & (doy < 28)
    # kenara bağlı olanlar
    etiket, n = ndimage.label(acik)
    kenar = set(np.unique(np.concatenate([etiket[0], etiket[-1], etiket[:, 0], etiket[:, -1]]))) - {0}
    bg = np.isin(etiket, list(kenar))
    # gölge: zemine bitişik, gri ve orta tonlu (konturdan açık)
    golge = (doy < 22) & (mx > 95) & ~bg
    etk2, _ = ndimage.label(golge | bg)
    bagli = set(np.unique(etk2[bg])) - {0}
    bg = np.isin(etk2, list(bagli)) & (golge | bg)
    return ndimage.binary_opening(bg, iterations=1)


def isle(giris, cikis, genis, ayna=False, renk=40):
    im = Image.open(giris).convert('RGB')
    rgb = np.asarray(im)
    bg = arka_plan_maskesi(rgb)
    on = ~bg
    on = ndimage.binary_opening(on, iterations=2)
    # en büyük parçalar (gürültüyü at)
    etk, n = ndimage.label(on)
    boy = ndimage.sum(on, etk, range(1, n + 1))
    tut = [i + 1 for i, b in enumerate(boy) if b > boy.max() * 0.04]
    on = np.isin(etk, tut)
    ys, xs = np.nonzero(on)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    rgba = np.zeros((rgb.shape[0], rgb.shape[1], 4), np.uint8)
    rgba[..., :3] = rgb
    rgba[..., 3] = np.where(on, 255, 0)
    k = Image.fromarray(rgba[y0:y1, x0:x1], 'RGBA')
    if ayna:
        k = k.transpose(Image.FLIP_LEFT_RIGHT)
    h = max(1, round(k.height * genis / k.width))
    # önce renk ortalaması (BOX), saydamlık eşik
    kk = k.resize((genis, h), Image.BOX)
    arr = np.asarray(kk).copy()
    alfa = arr[..., 3] > 140
    q = Image.fromarray(arr[..., :3], 'RGB').quantize(colors=renk, method=Image.Quantize.MEDIANCUT,
                                                       dither=Image.Dither.NONE).convert('RGB')
    out = np.zeros((h + 2, genis + 2, 4), np.uint8)
    out[1:-1, 1:-1, :3] = np.asarray(q)
    out[1:-1, 1:-1, 3] = np.where(alfa, 255, 0)
    m = out[..., 3] > 0
    kenar = ndimage.binary_dilation(m, structure=[[0, 1, 0], [1, 1, 1], [0, 1, 0]]) & ~m
    out[kenar] = list(DIS) + [255]
    Image.fromarray(out, 'RGBA').save(cikis)
    print('yazıldı', cikis, out.shape[1], out.shape[0])


if __name__ == '__main__':
    a = sys.argv[1:]
    isle(a[0], a[1], int(a[2]), '--ayna' in a)
