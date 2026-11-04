"""v3.0 (retro review G1, "mixels"): bosses drawn 2 or 3 times bigger had
pixels 2-3 times fatter than the hero's. This makes, for every such strip
folder, a "<folder>_hd" copy enlarged with Scale2x / Scale3x (the AdvanceMAME
pixel-art scalers: only the game's own colours, staircase edges become
clean 1-pixel diagonals and curves). game/serit.gd uses the _hd copy when it
exists and draws it at 1x, so the boss keeps its size but its edges have the
same pixel size as everything else.

    python3 olcekle_hd.py
"""
import os
import numpy as np
from PIL import Image

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets')

# folder -> scale used in the game
KLASORLER = {
    'craftpix/tank': 2, 'craftpix/iri': 2, 'craftpix/orumcek': 2,
    'magma/muhafiz': 2, 'neon/komiser': 2,
    'v2/patron/kar_mekanigi': 2, 'v2/patron/buzul_tanki': 2, 'v2/patron/iki_ayakli': 2,
    'v2/patron/savas_gemisi': 2, 'v2/patron/son_muhafiz': 2,
    'v2/patron/bataklik_yaratigi': 3,
    # v3.5, 2. aşama
    'v35/patron/kristal_dev': 2, 'v35/patron/yuruyen_kovan': 2, 'v35/patron/kurbaga_kral': 3,
    'v35/patron/ana_yengec': 4, 'v35/patron/orman_ruhu': 2, 'v35/patron/dev_salyangoz': 4,
    'v35/patron/kadim_bekci': 3, 'v35/patron/ele_gecmis_avci': 2, 'v35/patron/kovan_muhafizi': 2,
}


def _komsu(a):
    """The 8 neighbours of every pixel (edges repeat)."""
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), mode='edge')
    h, w = a.shape[:2]
    def k(dy, dx):
        return p[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
    return {n: k(dy, dx) for n, (dy, dx) in {
        'A': (-1, -1), 'B': (-1, 0), 'C': (-1, 1), 'D': (0, -1), 'F': (0, 1),
        'G': (1, -1), 'H': (1, 0), 'I': (1, 1)}.items()}


def _es(x, y):
    return np.all(x == y, axis=2)


def scale2x(a):
    n = _komsu(a)
    E, B, D, F, H = a, n['B'], n['D'], n['F'], n['H']
    ne = lambda x, y: ~_es(x, y)
    h, w = a.shape[:2]
    out = np.zeros((h * 2, w * 2, a.shape[2]), a.dtype)
    def sec(cond, src):
        return np.where(cond[..., None], src, E)
    out[0::2, 0::2] = sec(_es(D, B) & ne(B, F) & ne(D, H), D)
    out[0::2, 1::2] = sec(_es(B, F) & ne(B, D) & ne(F, H), F)
    out[1::2, 0::2] = sec(_es(D, H) & ne(D, B) & ne(H, F), D)
    out[1::2, 1::2] = sec(_es(H, F) & ne(D, H) & ne(B, F), F)
    return out


def scale3x(a):
    n = _komsu(a)
    A, B, C, D, F, G, H, I = (n[k] for k in 'ABCDFGHI')
    E = a
    es = _es
    ne = lambda x, y: ~_es(x, y)
    h, w = a.shape[:2]
    out = np.zeros((h * 3, w * 3, a.shape[2]), a.dtype)
    def sec(cond, src):
        return np.where(cond[..., None], src, E)
    db = es(D, B) & ne(B, F) & ne(D, H)
    bf = es(B, F) & ne(B, D) & ne(F, H)
    dh = es(D, H) & ne(D, B) & ne(H, F)
    hf = es(H, F) & ne(D, H) & ne(B, F)
    out[0::3, 0::3] = sec(db, D)
    out[0::3, 1::3] = sec((db & ne(E, C)) | (bf & ne(E, A)), B)
    out[0::3, 2::3] = sec(bf, F)
    out[1::3, 0::3] = sec((db & ne(E, G)) | (dh & ne(E, A)), D)
    out[1::3, 1::3] = E
    out[1::3, 2::3] = sec((bf & ne(E, I)) | (hf & ne(E, C)), F)
    out[2::3, 0::3] = sec(dh, D)
    out[2::3, 1::3] = sec((dh & ne(E, I)) | (hf & ne(E, G)), H)
    out[2::3, 2::3] = sec(hf, F)
    return out


def buyut(img, kat):
    a = np.array(img.convert('RGBA'))
    # fully transparent pixels are all the same "colour"
    a[a[..., 3] == 0] = 0
    if kat == 2:
        b = scale2x(a)
    elif kat == 3:
        b = scale3x(a)
    elif kat == 4:
        b = scale2x(scale2x(a))
    else:
        raise ValueError(kat)
    return Image.fromarray(b, 'RGBA')


def main():
    for klasor, kat in KLASORLER.items():
        src = os.path.join(KOK, klasor)
        if not os.path.isdir(src):
            print('yok:', klasor)
            continue
        dst = src + '_hd'
        os.makedirs(dst, exist_ok=True)
        n = 0
        for f in sorted(os.listdir(src)):
            if f.endswith('.png'):
                buyut(Image.open(os.path.join(src, f)), kat).save(os.path.join(dst, f))
                n += 1
        with open(os.path.join(dst, 'KAYNAK.txt'), 'w', encoding='utf-8') as fh:
            fh.write('%s klasörünün Scale%dx ile büyütülmüş kopyası (araclar/grafik/olcekle_hd.py).\n'
                     'Lisans ve kaynak: asıl klasördeki KAYNAK.txt.\n' % (klasor, kat))
        print(klasor, 'x%d' % kat, n, 'şerit')


if __name__ == '__main__':
    main()
