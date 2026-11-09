"""v5.10: Kovan Çekirdeği, Tohum Kovanı (ve sonrası) şeritleri. Kutular,
önizlemede kullanılan "temel" genişliğe göre verilir ve ölçeklenir."""
import sys
from PIL import Image
from sd_isle import isle
from serit_yap import serit_yap, hasar_yap, parlat_goz, kutulari_ciz

A = '../../../assets/v57/patron/'
K = 'kaynak/2026-11-09_'


def olc(k, s):
    return tuple(int(round(v * s)) for v in k)


def patron(ad, klasor, kaynak, genis, temel, F, capa, parcalar, renk=48, tol=8, golgeli=True,
           ucan=False, sabit=False, ciz=None, hasar=None):
    isle(kaynak, ad + '.png', genis, False, renk=renk, tol=tol, golgeli=golgeli)
    im = Image.open(ad + '.png')
    s = im.width / float(temel)
    o = (capa[0] - int(round(im.width / 2.0)), capa[1] - im.height)
    p = []
    for n, k, m in parcalar:
        x, y, w, h = olc(k, s)
        mx, my = olc(m, s)
        p.append((n, (x + o[0], y + o[1], w, h), (mx + o[0], my + o[1])))
    serit_yap(ad + '.png', A + klasor, F, o, [p[-1][2]], ucan=ucan, sabit=sabit)
    if hasar:
        hasar_yap(ad + '.png', ad + '_hasar.png', **{k: [olc(b, s) for b in v] if isinstance(v, list) else v
                                                    for k, v in hasar.items()})
        serit_yap(ad + '_hasar.png', A + klasor + '_hasar', F, o, [p[-1][2]], ucan=ucan, sabit=sabit)
    print(ad, 'F', F, 'capa', capa, 'ofset', o, 'boy', im.size)
    for n, k, m in p:
        print('   parca("%s", Rect2%s, Vector2%s)' % (n, k, m))
    if ciz:
        kutulari_ciz(ad + '.png', ciz + '/k_' + ad + '.png', F, o, [(n[:4], k, m) for n, k, m in p], capa)


hedef = sys.argv[1]
ciz = sys.argv[2] if len(sys.argv) > 2 else None
if hedef == 'kovan_cekirdegi':
    patron('kovan_cekirdegi', 'kovan_cekirdegi', K + '22-58-55-sd_xl_base_1.0_0.9vae-1494030129 (1-4).png',
           180, 192, 208, (104, 207),
           [('SOL DÜĞÜM', (62, 66, 22, 20), (73, 76)), ('SAĞ DÜĞÜM', (103, 66, 22, 20), (114, 76)),
            ('KALP', (62, 6, 66, 50), (95, 32))], ucan=True, ciz=ciz)
if hedef == 'tohum_kovani':
    patron('tohum_kovani', 'tohum_kovani', K + '23-00-40-sd_xl_base_1.0_0.9vae-2077618778 (2-4).png',
           170, 172, 176, (88, 175),
           [('SOL KABUK', (12, 20, 58, 60), (40, 40)), ('SAĞ KABUK', (106, 20, 58, 60), (136, 40)),
            ('ÇEKİRDEK', (68, 56, 38, 32), (87, 72))], ciz=ciz)
if hedef == 'dev_salyangoz':
    # kaynakta beyaz bir daire vardı; kaynak/salyangoz_arkaplan_temiz.png onu silinmiş hali
    patron('dev_salyangoz', 'dev_salyangoz', 'kaynak/salyangoz_arkaplan_temiz.png',
           126, 152, 136, (68, 135),
           [('GÖZLER', (124, 54, 28, 32), (140, 64)), ('AĞIZ', (116, 88, 32, 28), (142, 100))],
           tol=10, golgeli=False, ciz=ciz)
