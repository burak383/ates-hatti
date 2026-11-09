"""v5.14: Stable Diffusion arka plan katmanları. Kaynak resimden bir bant
kesilir, hedef boyuta küçültülür (BOX), renkler azaltılır ve yatayda
dikişsiz olsun diye sağ kenar sol kenara harmanlanır. Saydam katmanlarda
zemin (gök) rengi kenardan dolgu ile silinir."""
import numpy as np
from PIL import Image
from scipy import ndimage


def _kucult(im, boyut, renk=48, alfa=None):
    k = im.resize(boyut, Image.BOX)
    q = k.convert('RGB').quantize(colors=renk, method=Image.Quantize.MEDIANCUT,
                                  dither=Image.Dither.NONE).convert('RGBA')
    a = np.asarray(q).copy()
    if alfa is not None:
        al = np.asarray(Image.fromarray((alfa * 255).astype('uint8')).resize(boyut, Image.BOX)) > 127
        a[..., 3] = np.where(al, 255, 0)
    return a


def _dikissiz(a, bindirme=32):
    """Sağdaki `bindirme` sütun soldakilerle harmanlanır, sonra kesilir:
    katman tekrar ettiğinde dikiş görünmez."""
    H, W = a.shape[:2]
    out = a[:, :W - bindirme].copy().astype(np.float32)
    sag = a[:, W - bindirme:].astype(np.float32)
    for i in range(bindirme):
        t = (i + 0.5) / bindirme          # 0: sağ uç (sol başa bağlanır), 1: sol baş
        out[:, i] = sag[:, i] * (1 - t) + out[:, i] * t
    out[..., 3] = np.where(out[..., 3] > 127, 255, 0)
    return out.astype('uint8')


def opak(kaynak, kutu, boyut, renk=48):
    im = Image.open(kaynak).convert('RGBA').crop(kutu)
    W, H = boyut
    a = _kucult(im, (W + 32, H), renk)
    return Image.fromarray(_dikissiz(a), 'RGBA')


def saydam(kaynak, kutu, boyut, zemin_tol=60, renk=48, ust_sinir=None, zemin=None, tum_kenar=False):
    """Kenara bağlı zemin rengini (üst kenardan) siler."""
    im = Image.open(kaynak).convert('RGB').crop(kutu)
    rgb = np.asarray(im).astype(np.int32)
    if zemin is None:
        zemin = np.median(rgb[:6].reshape(-1, 3), axis=0)
    yakin = np.abs(rgb - np.array(zemin)).sum(axis=2) < zemin_tol
    etk, n = ndimage.label(yakin)
    kenar = [etk[0]] + ([etk[-1], etk[:, 0], etk[:, -1]] if tum_kenar else [])
    ust = set(np.unique(np.concatenate(kenar))) - {0}
    bg = np.isin(etk, list(ust))
    bg = ndimage.binary_opening(bg, iterations=2)
    on = ndimage.binary_fill_holes(~bg)
    # içte kalan büyük zemin renkli boşluklar da zemin (boruların arası)
    ic = yakin & on
    etk2, n2 = ndimage.label(ic)
    if n2:
        boy = ndimage.sum(ic, etk2, range(1, n2 + 1))
        on &= ~np.isin(etk2, [i + 1 for i, b in enumerate(boy) if b > 400])
    W, H = boyut
    a = _kucult(im.convert('RGBA'), (W + 32, H), renk, alfa=on.astype(np.float32))
    a = _dikissiz(a)
    # 1 px koyu üst çizgi (siluet belli olsun)
    m = a[..., 3] > 0
    kenar = m & ~ndimage.binary_erosion(m, structure=[[0, 1, 0], [0, 1, 0], [0, 0, 0]])
    a[kenar, :3] = (a[kenar, :3] * 0.6).astype('uint8')
    return Image.fromarray(a, 'RGBA')


def bolum1():
    K = 'kaynak/2026-11-10_01-0'
    D = '../../../assets/bg/'
    # gök: gün batımı, bulutlar, güneş (alt kısımdaki kara kesilir)
    opak(K + '3-28-sd_xl_base_1.0_0.9vae-174749323 (3-4).png', (0, 0, 1344, 720), (426, 240)).save(D + 'gok.png')
    # dağlar: beyaz zemin üstünde dağ sırası (alttaki bej toprak kesilir)
    saydam(K + '4-26-sd_xl_base_1.0_0.9vae-545867043 (3-4).png', (0, 120, 1344, 470), (512, 110),
           zemin_tol=24).save(D + 'daglar.png')
    # tepeler: çam ormanı (pembe gök silinir)
    saydam(K + '5-26-sd_xl_base_1.0_0.9vae-1822694415 (1-4).png', (0, 60, 1344, 768), (512, 120),
           zemin_tol=60).save(D + 'tepeler.png')



def _yerlestir(katman, boyut, alt_bosluk=0, ton=None, ton_guc=0.0):
    """Saydam katmanı boyut tuvalin altına yerleştirir, istenirse bir renge doğru soldurur."""
    W, H = boyut
    a = np.asarray(katman).astype(np.float32)
    if ton is not None:
        a[..., :3] = a[..., :3] * (1 - ton_guc) + np.array(ton, np.float32) * ton_guc
    k = Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGBA')
    c = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    c.alpha_composite(k, (0, H - k.height - alt_bosluk))
    return c


def bolum2():
    # NOT: denendi, kullanılmadı - 2. bölüm çoğunlukla kapalı alan, arka plan
    # yalnız tavanın üstündeki ince şeritte görünüyor; eski siluetler kaldı.
    K = 'kaynak/2026-11-10_01-1'
    D = '../../../assets/demir/bg/'
    W, H = 576, 324
    opak(K + '1-01-sd_xl_base_1.0_0.9vae-2114498625 (3-4).png', (0, 10, 1344, 760), (W, H)).save(D + 'gok.png')
    bos = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    # 1: uzak fabrikalar (beyaz zeminli alt yarı), göğün rengine soldurulmuş
    uzak = saydam(K + '1-01-sd_xl_base_1.0_0.9vae-2114498625 (4-4).png', (0, 470, 1344, 768), (W, 128), zemin_tol=40)
    _yerlestir(uzak, (W, H), 70, ton=(120, 70, 120), ton_guc=0.55).save(D + '1.png')
    bos.save(D + '2.png')
    # 3: orta plan fabrika yapıları (koyu), 5: ön plan (biraz daha aydınlık)
    orta = saydam(K + '2-06-sd_xl_base_1.0_0.9vae-1433950566 (2-4).png', (0, 0, 1344, 768), (W, 200), zemin_tol=40,
                  zemin=(255, 255, 255), tum_kenar=True)
    _yerlestir(orta, (W, H), 0, ton=(52, 34, 66), ton_guc=0.7).save(D + '3.png')
    bos.save(D + '4.png')
    on = saydam(K + '2-06-sd_xl_base_1.0_0.9vae-1433950566 (2-4).png', (300, 300, 1344, 768), (W, 150), zemin_tol=40,
                zemin=(255, 255, 255), tum_kenar=True)
    _yerlestir(on, (W, H), 0, ton=(26, 18, 34), ton_guc=0.75).save(D + '5.png')


if __name__ == '__main__':
    import sys
    globals()[sys.argv[1]]()
