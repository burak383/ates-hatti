"""v5.12: atlas karelerinin yerine geçecek resimleri assets/v57/sprite'a yazar
(game/sprites.gd: Sprites.ust). capalar.json'u günceller."""
import json, os
import numpy as np
from PIL import Image

D = '../../../assets/v57/sprite'
ATLAS = '../../../assets/sprites.png'
JSON = '../../../assets/sprites.json'


def _capalar():
    p = os.path.join(D, 'capalar.json')
    return json.load(open(p)) if os.path.exists(p) else {}


def yaz(anahtar, resim, ox, oy):
    os.makedirs(D, exist_ok=True)
    resim.save(os.path.join(D, anahtar + '.png'))
    c = _capalar()
    c[anahtar] = [int(ox), int(oy)]
    json.dump(c, open(os.path.join(D, 'capalar.json'), 'w'), indent=1, sort_keys=True)


def atlas_kare(anahtar):
    d = json.load(open(JSON))[anahtar]
    x, y, w, h, ox, oy = d
    return Image.open(ATLAS).convert('RGBA').crop((x, y, x + w, y + h)), ox, oy


def kaydir(anahtar, dx, dy):
    """Atlas karesini aynen kopyalar, çapasını (dx, dy) kadar kaydırır
    (resim dünyada +dx, +dy yöne gider)."""
    im, ox, oy = atlas_kare(anahtar)
    yaz(anahtar, im, ox - dx, oy - dy)


def renkli_karart(giris, renk=(70, 70, 84), guc=0.55, doygun=60):
    """Gri-yeşil gövdeyi koyulaştırır; doygun renkli pikseller (cam, kırmızı
    şeritler) kalır."""
    a = np.asarray(Image.open(giris).convert('RGBA')).astype(np.float32)
    rgb = a[:, :, :3]
    d = rgb.max(axis=2) - rgb.min(axis=2)
    l = rgb.mean(axis=2, keepdims=True) / 255.0
    hedef = np.clip(l * np.array(renk, np.float32) * 1.6, 0, 255)
    m = (d < doygun)[:, :, None]
    a[:, :, :3] = np.where(m, rgb * (1 - guc) + hedef * guc, rgb)
    return Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGBA')


def akbaba():
    g = renkli_karart('akbaba_govde.png')
    w, h = g.size
    # burun x=-49'da, alt kenar y=+29'da (eski gövdeyle aynı)
    yaz('akbaba_govde_0', g, 49, h - 29)
    # ikinci kare: kırmızı işaretler parlar (yanıp sönen ışıklar)
    a = np.asarray(g).astype(np.float32)
    kir = (a[:, :, 0] > a[:, :, 1] + 40) & (a[:, :, 3] > 0)
    a[kir, 0] = np.minimum(255, a[kir, 0] * 1.5 + 30)
    a[kir, 1] = np.minimum(255, a[kir, 1] * 1.3 + 20)
    yaz('akbaba_govde_1', Image.fromarray(a.astype('uint8'), 'RGBA'), 49, h - 29)
    # yeni gövdenin rotor göbeği daha geride: pervaneyi 10 px sağa, kuyruk
    # pervanesini kuyruk yüzgecinin üstüne al
    for i in range(4):
        kaydir('akbaba_pervane_%d' % i, 10, 0)
    for i in range(3):
        kaydir('akbaba_kuyruk_%d' % i, 5, 13)



def _cene(bas, a, b, pivot, aci):
    """Alt çene: (a)-(b) çizgisinin altı ve a.x'in sağı; pivot'tan aci derece kapanır."""
    im = Image.open(bas).convert('RGBA')
    arr = np.asarray(im)
    H, W = arr.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W]
    (x0, y0), (x1, y1) = a, b
    cizgi = y0 + (xx - x0) * (y1 - y0) / float(x1 - x0)
    alt = (yy > cizgi) & (xx > x0)
    ust = arr.copy(); ust[alt] = 0
    altr = arr.copy(); altr[~alt] = 0
    altim = Image.fromarray(altr, 'RGBA')
    if aci is None:
        return Image.fromarray(ust, 'RGBA')
    altim = altim.rotate(aci, resample=Image.NEAREST, center=pivot)
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    out.alpha_composite(altim)
    out.alpha_composite(Image.fromarray(ust, 'RGBA'))
    return out


def _yama(kaynak, kutu, boy, tohum=0, parlak=1.0):
    """Kaynak resmin bir parçasından yuvarlak, gölgeli bir gövde halkası."""
    from scipy import ndimage
    p = Image.open(kaynak).convert('RGB').crop(kutu).resize((boy, boy), Image.BOX)
    if tohum:
        p = p.rotate(90 * tohum)
    a = np.asarray(p).astype(np.float32) * parlak
    yy, xx = np.mgrid[0:boy, 0:boy]
    c = (boy - 1) / 2.0
    r = np.sqrt((xx - c) ** 2 + (yy - c) ** 2) / (boy / 2.0 - 1)
    # küre gölgesi: sol üst aydınlık, sağ alt koyu
    isik = 1.15 - 0.55 * np.clip(r, 0, 1) ** 2 - 0.12 * ((xx - c) + (yy - c)) / boy
    a = a * isik[:, :, None]
    out = np.zeros((boy, boy, 4), np.uint8)
    out[..., :3] = a.clip(0, 255)
    m = r < 1.0
    out[..., 3] = np.where(m, 255, 0)
    k = ndimage.binary_dilation(m, structure=[[0, 1, 0], [1, 1, 1], [0, 1, 0]]) & ~ndimage.binary_erosion(m)
    kenar = m & ~ndimage.binary_erosion(m)
    out[kenar, :3] = (12, 10, 18)
    return Image.fromarray(out, 'RGBA')


def _kuyruk(kaynak, kutu, w, h):
    from scipy import ndimage
    p = Image.open(kaynak).convert('RGB').crop(kutu).resize((w, h), Image.BOX)
    a = np.asarray(p).astype(np.float32)
    yy, xx = np.mgrid[0:h, 0:w]
    # sola dönük koni (geniş ucu solda, sivri ucu sağda)
    yar = (h / 2.0 - 1) * (1 - xx / float(w))
    m = np.abs(yy - (h - 1) / 2.0) <= yar
    isik = 1.1 - 0.4 * np.abs(yy - (h - 1) / 2.0) / (h / 2.0)
    a = a * isik[:, :, None]
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = a.clip(0, 255)
    out[..., 3] = np.where(m, 255, 0)
    kenar = m & ~ndimage.binary_erosion(m)
    out[kenar, :3] = (12, 10, 18)
    return Image.fromarray(out, 'RGBA')


def _koyulas_catlak(im):
    import random
    from PIL import ImageDraw
    a = np.asarray(im).astype(np.float32)
    a[..., :3] *= 0.6
    o = Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGBA')
    d = ImageDraw.Draw(o)
    r = random.Random(4)
    al = np.asarray(o)[..., 3] > 0
    ys, xs = np.nonzero(al)
    for _ in range(6):
        i = r.randrange(len(xs)); x, y = int(xs[i]), int(ys[i])
        for _ in range(4):
            nx, ny = x + r.randint(-4, 4), y + r.randint(-4, 4)
            if 0 <= ny < al.shape[0] and 0 <= nx < al.shape[1] and al[ny, nx]:
                d.line((x, y, nx, ny), fill=(14, 10, 14, 255)); x, y = nx, ny
    return o


def yilan(on, bas, a, b, pivot, acilar, capa, kaynak, govde_kutu, kuyruk_kutu):
    for i, aci in enumerate(acilar):          # 0 kapalı ... son açık
        yaz('%s_bas_%d' % (on, i), _cene(bas, a, b, pivot, aci), *capa)
    yaz('%s_bas_x' % on, _koyulas_catlak(_cene(bas, a, b, pivot, None)), *capa)
    yaz('%s_govde_0' % on, _yama(kaynak, govde_kutu, 38), 19, 19)
    yaz('%s_govde_1' % on, _yama(kaynak, govde_kutu, 38, tohum=1, parlak=0.9), 19, 19)
    yaz('%s_kuyruk' % on, _kuyruk(kaynak, kuyruk_kutu, 28, 24), 14, 12)


def solucan():
    yilan('solucan', 'solucan_bas.png', (18, 30), (66, 40), (22, 33), [26.0, 13.0, 0.0], (6, 26),
          'kaynak/2026-11-09_23-58-33-sd_xl_base_1.0_0.9vae-1166148411 (1-4).png',
          (385, 590, 495, 700), (385, 700, 490, 775))


def sahmeran():
    yilan('sahmeran', 'sahmeran_bas.png', (18, 26), (64, 36), (22, 28), [22.0, 11.0, 0.0], (6, 24),
          'kaynak/2026-11-09_23-59-29-sd_xl_base_1.0_0.9vae-818700724 (3-4).png',
          (800, 520, 920, 640), (780, 640, 900, 720))


if __name__ == '__main__':
    import sys
    for ad in sys.argv[1:]:
        globals()[ad]()
