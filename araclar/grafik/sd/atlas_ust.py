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



def _isi(im, h):
    """Giga-Drake'in ısı hâli: 0-1 soğuk (koyu), 2 normal, 3 kızgın, 4 akkor."""
    a = np.asarray(im).astype(np.float32)
    rgb = a[..., :3]
    if h == 0:
        rgb *= 0.7
    elif h == 1:
        rgb *= 0.85
    elif h == 3:
        sicak = (rgb[..., 0] > rgb[..., 2] + 40)[..., None]
        rgb[:] = np.where(sicak, np.minimum(255, rgb * np.array([1.25, 1.2, 0.9]) + 25), rgb * 1.05)
    elif h == 4:
        rgb[:] = rgb * 0.45 + np.array([255, 235, 190]) * 0.55
    a[..., :3] = rgb
    return Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGBA')


def _halka_oval(kaynak, kutu, w, h):
    from scipy import ndimage
    p = Image.open(kaynak).convert('RGB').crop(kutu).resize((w, h), Image.BOX)
    a = np.asarray(p).astype(np.float32)
    yy, xx = np.mgrid[0:h, 0:w]
    r = np.sqrt(((xx - (w - 1) / 2.0) / (w / 2.0 - 1)) ** 2 + ((yy - (h - 1) / 2.0) / (h / 2.0 - 1)) ** 2)
    isik = 1.15 - 0.5 * np.clip(r, 0, 1) ** 2 - 0.15 * (yy - (h - 1) / 2.0) / h
    a = a * isik[..., None]
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = a.clip(0, 255)
    m = r < 1.0
    out[..., 3] = np.where(m, 255, 0)
    out[m & ~ndimage.binary_erosion(m), :3] = (12, 10, 18)
    # ortasından geçen sırt plakası çizgisi
    o = Image.fromarray(out, 'RGBA')
    return o


def _don_kirp(im, aci):
    r = im.rotate(aci, resample=Image.NEAREST, expand=True)
    bb = r.getbbox()
    return r.crop(bb) if bb else r


def drake():
    K = 'kaynak/2026-11-10_00-'
    # --- duvar: yeni doku, eski duvarın silueti ve işlevli yerleri ---
    eski, ox, oy = atlas_kare('drake_duvar')
    eh, _, _ = atlas_kare('drake_duvar_hasar')
    W, H = eski.size
    doku = Image.open(K + '14-24-sd_xl_base_1.0_0.9vae-827529839 (2-4).png').convert('RGB')
    dw, dh = doku.size
    # dokuyu duvar oranına kırp (ortadan), küçült
    hedef_w = int(dh * W / H)
    x0 = (dw - hedef_w) // 2
    y0 = int(dh * 0.06)
    hedef_w = int((dh - y0) * W / H)
    x0 = (dw - hedef_w) // 2
    doku = doku.crop((x0, y0, x0 + hedef_w, dh)).resize((W, H), Image.BOX)
    q = doku.quantize(colors=48, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGBA')
    ea = np.asarray(eski).copy()
    qa = np.asarray(q).copy()
    qa[..., 3] = ea[..., 3]
    # eski duvarın işlevli yerlerini aynen koru: çekirdek yuvası, piston
    # kapısı, batarya ayağı, taban şeridi, sol kenar çizgisi
    yy, xx = np.mgrid[0:H, 0:W]
    koru = ((xx - 20) ** 2 + (yy - 150) ** 2 <= 30 ** 2)
    koru |= (xx < 34) & (yy >= 200) & (yy < 234)
    koru |= (xx < 44) & (yy >= 38) & (yy < 66)
    koru |= yy >= 238
    qa[koru] = ea[koru]
    # dış çizgi
    from scipy import ndimage
    m = qa[..., 3] > 0
    qa[m & ~ndimage.binary_erosion(m)] = [12, 10, 18, 255]
    yeni = Image.fromarray(qa, 'RGBA')
    yaz('drake_duvar', yeni, ox, oy)
    # hasar: eski hasarlı duvarda değişen pikseller yeniye de
    da = np.asarray(eh)
    fark = (np.abs(da.astype(int) - ea.astype(int)).sum(axis=2) > 30) & (da[..., 3] > 0)
    ha = qa.copy()
    ha[fark] = da[fark]
    yaz('drake_duvar_hasar', Image.fromarray(ha, 'RGBA'), ox, oy)

    # --- ejder başı (sola bakar), 3 çene hâli x 5 ısı ---
    from sd_isle import isle
    src = K + '15-23-sd_xl_base_1.0_0.9vae-1489538917 (3-4).png'
    Image.open(src).convert('RGB').crop((130, 115, 430, 445)).save('kaynak/drake_bas_kirp.png')
    isle('kaynak/drake_bas_kirp.png', 'drake_bas.png', 46, False, renk=48, tol=10, golgeli=False)
    bas = Image.open('drake_bas.png').convert('RGBA')
    bw, bh = bas.size
    s = bw / 300.0
    hy = 30
    piv = (32, 31)
    arr = np.asarray(bas)
    yy, xx = np.mgrid[0:bh, 0:bw]
    alt = (yy > hy) & (xx < piv[0])
    ust = arr.copy(); ust[alt] = 0
    altim = arr.copy(); altim[~alt] = 0
    for agiz, aci in enumerate([-26.0, -13.0, 0.0]):    # 0 kapalı, 2 açık
        o = Image.new('RGBA', (bw, bh), (0, 0, 0, 0))
        o.alpha_composite(Image.fromarray(altim, 'RGBA').rotate(aci, resample=Image.NEAREST, center=piv))
        o.alpha_composite(Image.fromarray(ust, 'RGBA'))
        for h in range(5):
            yaz('drake_bas_%d_%d' % (agiz, h), _isi(o, h), bw // 2, bh // 2)

    # --- gövde halkaları ve kuyruk: 16 yön x 5 ısı ---
    seg = _halka_oval(src, (470, 300, 570, 390), 24, 20)
    kuy = _kuyruk(src, (470, 330, 560, 400), 22, 16)
    for h in range(5):
        sh = _isi(seg, h)
        kh = _isi(kuy, h)
        for d in range(16):
            g = _don_kirp(sh, -22.5 * d)
            yaz('drake_govde_%d_%d' % (h, d), g, g.width // 2, g.height // 2)
            k = _don_kirp(kh, -22.5 * d)
            yaz('drake_kuyruk_%d_%d' % (h, d), k, k.width // 2, k.height // 2)



def celik_dev():
    """2. bölüm ÇELİK DEV: SD çizimi (sola bakan ağır robot) + eski
    çizimden kol topu ve roket kutusu (vuruş kutuları aynı yerde kalsın).
    Pozlar: yuru_0..3, ezme, comel, zipla, x; _t (top kırık), _r (roket
    kırık), _tr. Çapa her karede (67, 116): ayaklar y=0'da."""
    from sd_isle import isle
    isle('kaynak/2026-11-10_00-13-21-sd_xl_base_1.0_0.9vae-1986214430 (1-4).png', 'celik_dev.png', 97, True,
         renk=48, tol=10, golgeli=True)
    m = Image.open('celik_dev.png').convert('RGBA')
    mw, mh = m.size
    W, H, CX, CY = 124, 124, 67, 116
    o = (CX - 1 - int(round(45 * mw / 97.0)), CY - mh)
    kalca = int(round(80 * mh / 133.0))
    orta = int(round(59 * mw / 99.0))      # bacakların arasındaki boşluk
    a = np.asarray(m)
    yy, xx = np.mgrid[0:mh, 0:mw]
    def parca(msk):
        b = a.copy(); b[~msk] = 0
        return Image.fromarray(b, 'RGBA')
    govde = parca(yy < kalca)
    on_b = parca((yy >= kalca) & (xx < orta))
    arka_b = parca((yy >= kalca) & (xx >= orta))
    eski, eox, eoy = atlas_kare('mech_yuru_0')
    top = eski.crop((0, 26, 38, 45))
    roket = eski.crop((30, 0, 56, 21))
    # eski karede (0,26) -> dünyada (-67, -77) -> yeni tuvalde (0, 39)
    TOP_AT = (0, 39)
    ROKET_AT = (30, 13)
    POZ = {'yuru_0': (0, 0), 'yuru_1': (-2, -1), 'yuru_2': (0, 0), 'yuru_3': (-2, -1),
           'ezme': (-4, -3), 'comel': (10, 2), 'zipla': (-8, -2), 'x': (18, 6)}

    legh = mh - kalca

    def bacak_ciz(f, b, dx, dy, ezik=1.0):
        # ezik: bacak boyu bu kadar kısalır (kalça yerinde kalır, ayak kalkar)
        if ezik != 1.0:
            bb = b.getbbox()
            if bb:
                k = b.crop(bb)
                k = k.resize((k.width, max(1, int(round(k.height * ezik)))), Image.NEAREST)
                b = Image.new('RGBA', b.size, (0, 0, 0, 0))
                b.alpha_composite(k, (bb[0], bb[1]))
        f.alpha_composite(b, (o[0] + dx, o[1] + dy))

    def kare(poz, son):
        gdy, tdy = POZ[poz]
        f = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        on = (0, 0, 1.0); arka = (0, 0, 1.0)
        if poz == 'yuru_1':
            on = (-2, -3, 1.0); arka = (0, gdy, 1.0)
        elif poz == 'yuru_3':
            arka = (2, -3, 1.0); on = (0, gdy, 1.0)
        elif poz == 'ezme':
            on = (-4, -10, 1.0); arka = (0, gdy, 1.0)
        elif poz == 'comel':
            # gövde 10 px iner, bacaklar o kadar kısalır, ayaklar yerde
            e = (legh - gdy) / float(legh)
            on = (-1, gdy, e); arka = (1, gdy, e)
        elif poz == 'zipla':
            # gövde 8 px kalkar, bacaklar toplanır (kısalır), kalçaya bağlı
            on = (0, gdy, 0.75); arka = (0, gdy, 0.75)
        bacak_ciz(f, arka_b, *arka)
        bacak_ciz(f, on_b, *on)
        f.alpha_composite(govde, (o[0], o[1] + gdy))
        if 'r' not in son:
            f.alpha_composite(roket, (ROKET_AT[0], ROKET_AT[1] + gdy))
        if 't' not in son:
            f.alpha_composite(top, (TOP_AT[0], TOP_AT[1] + gdy + tdy))
        return f

    for poz in ['yuru_0', 'yuru_1', 'yuru_2', 'yuru_3', 'ezme', 'comel', 'zipla']:
        for son in ['', 't', 'r', 'tr']:
            yaz('mech_' + poz + ('_' + son if son else ''), kare(poz, son), CX, CY)
    # enkaz: top ve roket kırık, çökmüş, kararmış, yana yatmış
    x = kare('comel', 'tr')
    x = _koyulas_catlak(x).rotate(-8, resample=Image.NEAREST, center=(CX, CY))
    yaz('mech_x', x, CX, CY - 8)


if __name__ == '__main__':
    import sys
    for ad in sys.argv[1:]:
        globals()[ad]()
