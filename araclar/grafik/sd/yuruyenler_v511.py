"""v5.11: yürüyen patronlar (SD çizimi + yuruyen_serit ile bacak animasyonu)."""
import sys
from PIL import Image
from sd_isle import isle

K = 'kaynak/2026-11-09_'
LISTE = {
    # ad: (kaynak, hedef yükseklik, ayna, tol)
    'mekanik': (K + '23-08-23-sd_xl_base_1.0_0.9vae-1384472759 (1-4).png', 128, False, 10),
    'karakoncolos': (K + '23-09-58-sd_xl_base_1.0_0.9vae-513149739 (1-4).png', 116, False, 10),
    'iki_ayakli': (K + '23-11-10-sd_xl_base_1.0_0.9vae-2128390592 (4-4).png', 84, True, 10),
    'tepegoz': (K + '23-12-11-sd_xl_base_1.0_0.9vae-1073056843 (2-4).png', 170, False, 10),
    'kurbaga_kral': (K + '23-13-08-sd_xl_base_1.0_0.9vae-1116825913 (3-4).png', 92, False, 8),
    'bataklik': (K + '23-14-04-sd_xl_base_1.0_0.9vae-963373726 (3-4).png', 64, False, 8),
    'yuruyen_kovan': (K + '23-14-59-sd_xl_base_1.0_0.9vae-440195494 (2-4).png', 124, False, 10),
}


def isle_yukseklik(ad):
    kaynak, h, ayna, tol = LISTE[ad]
    isle(kaynak, ad + '.png', 200, ayna, renk=48, tol=tol, golgeli=True)
    im = Image.open(ad + '.png')
    g = max(16, int(round(200 * (h / float(im.height)))))
    isle(kaynak, ad + '.png', g, ayna, renk=48, tol=tol, golgeli=True)
    return Image.open(ad + '.png').size


if __name__ == '__main__':
    for ad in (sys.argv[1:] or LISTE):
        print(ad, isle_yukseklik(ad))


# ---- şeritler ----
from PIL import ImageDraw
from serit_yap import yuruyen_serit, kukla_serit, renklendir, parlat_goz, kutulari_ciz

# kesme kukla ayarları (resmin kendi koordinatlarında):
# (kol_sol, kol_sag, omuz_y, kalca_y, orta_x, ek ayarlar)
KUKLA = {
    'mekanik': (24, 80, 40, 80, 52, {'el_alt': 92}),
    'karakoncolos': (26, 84, 42, 84, 55, {'el_alt': 92}),
    'iki_ayakli': (None, 58, 20, 48, 40, {'kol_aci': 4.0, 'saldiri_aci': 10.0, 'el_alt': 60}),
    'tepegoz': (32, 112, 45, 130, 73, {'bacak': 4, 'el_alt': 134}),
    'kurbaga_kral': (12, 54, 26, 64, 32, {'kol_sag_tam': 56, 'saldiri_aci': 12.0, 'el_alt': 66}),
    'bataklik': (30, 74, 30, 999, 52, {'kol_aci': 10.0, 'saldiri_aci': 10.0, 'el_alt': 999}),
    'yuruyen_kovan': (36, 102, 42, 92, 68, {'el_alt': 100}),
}
KUKLA_AD = {'kar_mekanigi': 'mekanik', 'son_muhafiz': 'mekanik', 'kovan_muhafizi': 'mekanik', 'albasti': 'bataklik'}

A = '../../../assets/v57/patron/'
# ad: kaynak png, klasör, parçalar [(ad, kutu, namlu)] (resmin kendi koordinatlarında)
PARCALAR = {
    'mekanik': [('GÖZ', (40, 14, 20, 18), (50, 23)), ('ÇEKİRDEK', (40, 42, 20, 18), (50, 51))],
    'karakoncolos': [('BAŞ', (40, 4, 28, 26), (53, 16)), ('GÖĞÜS', (38, 40, 30, 28), (53, 53))],
    'iki_ayakli': [('TOP', (58, 24, 20, 18), (76, 38)), ('KOKPİT', (22, 24, 24, 18), (34, 30))],
    'tepegoz': [('GÖZ', (58, 22, 28, 26), (72, 35)), ('GÖĞÜS', (60, 108, 26, 26), (72, 120))],
    'kurbaga_kral': [('TAÇ', (18, 0, 22, 12), (28, 4)), ('ZIPKIN', (55, 2, 14, 18), (62, 6))],
    'bataklik': [('AĞIZ', (36, 40, 28, 20), (50, 50)), ('SIRT', (44, 0, 22, 16), (54, 6))],
    'yuruyen_kovan': [('TOP', (104, 62, 26, 30), (120, 80)), ('KESELER', (48, 2, 42, 28), (68, 10)),
                      ('KOKPİT', (54, 38, 28, 24), (68, 49))],
}


def zipkin_ciz(yol):
    """Kurbağa Kral'ın elinde (sağda) altın bir zıpkın."""
    a = Image.open(yol).convert('RGBA')
    b = Image.new('RGBA', (a.width + 8, a.height), (0, 0, 0, 0))
    b.alpha_composite(a, (0, 0))
    d = ImageDraw.Draw(b)
    D = (12, 10, 18, 255)
    x = a.width + 1
    # sap
    d.line((x, 18, x, b.height - 6), fill=D, width=3)
    d.line((x, 19, x, b.height - 7), fill=(196, 150, 60, 255), width=1)
    # üç diş
    for dx in (-5, 0, 5):
        d.line((x + dx, 18, x + dx, 8), fill=D, width=3)
        d.line((x + dx, 17, x + dx, 9), fill=(255, 214, 100, 255), width=1)
        d.polygon([(x + dx - 2, 9), (x + dx + 2, 9), (x + dx, 4)], fill=(255, 230, 140, 255), outline=D)
    d.line((x - 6, 18, x + 6, 18), fill=D, width=3)
    d.line((x - 5, 18, x + 5, 18), fill=(230, 180, 70, 255), width=1)
    b.save(yol)


def serit(ad, png, klasor, parcalar):
    im = Image.open(png)
    w, h = im.size
    F = max(w, h) + 16
    F += F % 2
    capa = (F // 2, F - 1)
    o = (capa[0] - w // 2, F - 1 - h)
    p = [(n, (k[0] + o[0], k[1] + o[1], k[2], k[3]), (m[0] + o[0], m[1] + o[1])) for n, k, m in parcalar]
    k = KUKLA[KUKLA_AD.get(ad, ad)]
    kukla_serit(png, A + klasor, F, o, k[0], k[1], k[2], k[3], k[4], namlu=parcalar[0][2], **k[5])
    print(klasor, 'F', F, 'capa', capa, 'boy', (w, h))
    for n, k, m in p:
        print('   parca("%s", Rect2%s, Vector2%s)' % (n, k, m))
    return F, capa, o, p


def hepsi(ciz=None):
    sonuc = {}
    # mekanik: üç renk
    parlat_goz('mekanik.png', 'mekanik.png', [(41, 15, 18, 16)], renk=(255, 120, 40))
    renklendir('mekanik.png', 'kar_mekanigi.png', (190, 215, 235), guc=0.55, koru=[(41, 15, 18, 16)])
    parlat_goz('kar_mekanigi.png', 'kar_mekanigi.png', [(41, 15, 18, 16), (41, 43, 18, 16)], renk=(80, 220, 255))
    renklendir('mekanik.png', 'son_muhafiz.png', (60, 56, 66), guc=0.8, koru=[(41, 15, 18, 16)])
    parlat_goz('son_muhafiz.png', 'son_muhafiz.png', [(41, 15, 18, 16), (41, 43, 18, 16)], renk=(255, 40, 30))
    renklendir('mekanik.png', 'kovan_muhafizi.png', (110, 40, 110), guc=0.75, koru=[(41, 15, 18, 16)])
    parlat_goz('kovan_muhafizi.png', 'kovan_muhafizi.png', [(41, 15, 18, 16), (41, 43, 18, 16)],
               renk=(255, 60, 220))
    for ad in ('kar_mekanigi', 'son_muhafiz', 'kovan_muhafizi'):
        sonuc[ad] = serit(ad, ad + '.png', ad, PARCALAR['mekanik'])
    parlat_goz('karakoncolos.png', 'karakoncolos.png', [(40, 42, 26, 22)], renk=(200, 80, 255))
    sonuc['karakoncolos'] = serit('karakoncolos', 'karakoncolos.png', 'karakoncolos', PARCALAR['karakoncolos'])
    # iki_ayakli'nin altındaki gölge plakasını at (son 13 satır)
    import numpy as np
    a = np.array(Image.open('iki_ayakli.png'))
    if a.shape[0] > 80:
        a = a[:72].copy()
        a[71][a[71, :, 3] > 0] = [12, 10, 18, 255]
        Image.fromarray(a).save('iki_ayakli.png')
    sonuc['iki_ayakli'] = serit('iki_ayakli', 'iki_ayakli.png', 'iki_ayakli', PARCALAR['iki_ayakli'])
    sonuc['tepegoz'] = serit('tepegoz', 'tepegoz.png', 'tepegoz', PARCALAR['tepegoz'])
    zipkin_ciz('kurbaga_kral.png')
    sonuc['kurbaga_kral'] = serit('kurbaga_kral', 'kurbaga_kral.png', 'kurbaga_kral', PARCALAR['kurbaga_kral'])
    # bataklik'ın altındaki gri gölgeyi at
    import numpy as np
    a = np.array(Image.open('bataklik.png')).astype(int)
    alt = np.zeros(a.shape[:2], bool)
    alt[-16:] = True
    gri = (np.abs(a[:, :, 0] - a[:, :, 1]) < 14) & (np.abs(a[:, :, 1] - a[:, :, 2]) < 14) & (a[:, :, 0] > 50)
    a[alt & gri] = 0
    Image.fromarray(a.astype('uint8')).save('bataklik.png')
    sonuc['bataklik'] = serit('bataklik', 'bataklik.png', 'bataklik_yaratigi', PARCALAR['bataklik'])
    renklendir('bataklik.png', 'albasti.png', (120, 140, 160), guc=0.6, koru=[(44, 0, 22, 16)])
    sonuc['albasti'] = serit('albasti', 'albasti.png', 'albasti', PARCALAR['bataklik'])
    sonuc['yuruyen_kovan'] = serit('yuruyen_kovan', 'yuruyen_kovan.png', 'yuruyen_kovan', PARCALAR['yuruyen_kovan'])
    if ciz:
        from PIL import Image as I
        parcs = []
        for ad, (F, capa, o, p) in sonuc.items():
            kutulari_ciz(ad + '.png', ciz + '/kk_' + ad + '.png', F, o, [(n[:4], k, m) for n, k, m in p], capa)
            parcs.append(I.open(ciz + '/kk_' + ad + '.png'))
        W = sum(x.width for x in parcs)
        c = I.new('RGB', (W, max(x.height for x in parcs)))
        X = 0
        for x in parcs:
            c.paste(x, (X, 0))
            X += x.width
        c.save(ciz + '/kk_hepsi.png')
    return sonuc
