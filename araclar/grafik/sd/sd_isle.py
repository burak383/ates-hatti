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


def arka_plan_maskesi(rgb, tol=40, golgeli=True):
    """Kenarlara bağlı zemin (köşelerin rengine yakın) ve onun üstüne düşen
    yumuşak gölge (aynı tonun koyusu, az doygun)."""
    a = rgb.astype(np.int32)
    kose = np.concatenate([a[:8, :8].reshape(-1, 3), a[:8, -8:].reshape(-1, 3),
                           a[-8:, :8].reshape(-1, 3), a[-8:, -8:].reshape(-1, 3)])
    zemin = np.median(kose, axis=0)
    fark = np.abs(a - zemin).sum(axis=2)
    yakin = fark < tol
    mx = a.max(axis=2); mn = a.min(axis=2)
    doy = mx - mn
    # gölge: zeminden koyu ama gri (doygunluk düşük, değer zeminin %45'inden fazla)
    golge = (doy < 24) & (mx > zemin.max() * 0.45) & (mx <= zemin.max() + 10)
    aday = (yakin | golge) if golgeli else yakin
    etiket, n = ndimage.label(aday)
    kenar = set(np.unique(np.concatenate([etiket[0], etiket[-1], etiket[:, 0], etiket[:, -1]]))) - {0}
    bg = np.isin(etiket, list(kenar))
    return ndimage.binary_opening(bg, iterations=1)


def isle(giris, cikis, genis, ayna=False, renk=40, tol=40, golgeli=True):
    im = Image.open(giris).convert('RGB')
    rgb = np.asarray(im)
    bg = arka_plan_maskesi(rgb, tol, golgeli)
    on = ndimage.binary_fill_holes(~bg)
    # içte kalan büyük zemin renkli boşluklar (boru halkalarının içi) yine zemin
    kose = np.concatenate([rgb[:8, :8].reshape(-1, 3), rgb[-8:, -8:].reshape(-1, 3)]).astype(np.int32)
    zr = np.median(kose, axis=0)
    ic = (np.abs(rgb.astype(np.int32) - zr).sum(axis=2) < tol + 4) & on & ~bg
    etk, n = ndimage.label(ic)
    if n:
        boy = ndimage.sum(ic, etk, range(1, n + 1))
        buyuk = [i + 1 for i, b in enumerate(boy) if b > 2500]
        on &= ~np.isin(etk, buyuk)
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
    tol = int(a[a.index('--tol') + 1]) if '--tol' in a else 40
    isle(a[0], a[1], int(a[2]), '--ayna' in a, tol=tol, golgeli='--golgesiz' not in a)
