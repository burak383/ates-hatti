"""v3.6: runs the pixel finish (piksel_cila.py) over the drawn and the enlarged
boss strips, the drawn creatures and the train's wheel. Order of the art
tools: patronlar_v2.py / patronlar_v35.py -> olcekle_hd.py -> piksel_isle.py.
(Each strip is finished frame by frame, in place.)

    python3 piksel_isle.py
"""
import os

from PIL import Image

import piksel_cila

HERE = os.path.dirname(os.path.abspath(__file__))
A = os.path.join(HERE, '..', '..', 'assets')

# folder -> (texture, strength, outline): drawn at 1x in code
CIZILEN = {
    'v35/patron/tohum_kovani': ('tas', 1.3, True), 'v35/patron/derin_kraken': ('organik', 1.3, True),
    'v35/patron/asansor_kapisi': ('metal', 1.2, True), 'v35/patron/kovan_cekirdegi': ('organik', 1.3, True),
    'v35/patron/kovan_zihni': ('organik', 1.3, True), 'v35/patron/kovan_zihni_hasar': ('organik', 1.3, True),
    'v2/patron/biyo_cekirdek': ('metal', 1.0, False), 'v2/patron/lokomotif': ('metal', 1.1, True),
    'v2/patron/yorunge_lazeri': ('metal', 1.1, True), 'v2/patron/demir_zihin': ('metal', 1.1, True),
    'v2/patron/demir_zihin_hasar': ('metal', 1.1, True),
}
# the Scale2x/3x copies: a gentle finish (the packs have their own outlines
# and shading): 1-pixel rim light, shadow side and texture
BUYUTULEN = ['craftpix/tank_hd', 'craftpix/iri_hd', 'craftpix/orumcek_hd', 'magma/muhafiz_hd', 'neon/komiser_hd',
             'v2/patron/kar_mekanigi_hd', 'v2/patron/buzul_tanki_hd', 'v2/patron/iki_ayakli_hd',
             'v2/patron/savas_gemisi_hd', 'v2/patron/son_muhafiz_hd', 'v2/patron/bataklik_yaratigi_hd',
             'v35/patron/kristal_dev_hd', 'v35/patron/yuruyen_kovan_hd', 'v35/patron/kurbaga_kral_hd',
             'v35/patron/ana_yengec_hd', 'v35/patron/orman_ruhu_hd', 'v35/patron/dev_salyangoz_hd',
             'v35/patron/kadim_bekci_hd', 'v35/patron/ele_gecmis_avci_hd', 'v35/patron/kovan_muhafizi_hd']
ORGANIK = ('orumcek', 'iri', 'bataklik', 'kurbaga', 'yengec', 'ruhu', 'salyangoz', 'kovan')


def serit(path, kare, doku, guc, hat):
    im = Image.open(path).convert('RGBA')
    n = max(1, im.width // kare)
    out = Image.new('RGBA', im.size, (0, 0, 0, 0))
    for i in range(n):
        f = im.crop((i * kare, 0, i * kare + kare, im.height))
        out.paste(piksel_cila.isle(f, doku, guc, seed=i + 1, dis_hat=hat), (i * kare, 0))
    out.save(path)


def main():
    for k, (doku, guc, hat) in CIZILEN.items():
        d = os.path.join(A, k)
        for f in os.listdir(d):
            if f.endswith('.png'):
                p = os.path.join(d, f)
                serit(p, Image.open(p).height, doku, guc, hat)
    for k in BUYUTULEN:
        d = os.path.join(A, k)
        if not os.path.isdir(d):
            continue
        doku = 'organik' if any(o in k for o in ORGANIK) else 'metal'
        for f in os.listdir(d):
            if f.endswith('.png'):
                p = os.path.join(d, f)
                serit(p, Image.open(p).height, doku, 0.6, False)
    print('piksel_isle: tamam')


if __name__ == '__main__':
    main()
