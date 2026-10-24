"""Level 4 ("Neon Şehir") sprites and props from the "Cyberpunk City 2" pack
the player added (Luis Zuno / ansimuz, sources in kaynak/neon/):

  polis_kos_1..10, polis_dur_1..3   silver robot cop -> the "n" enemy set:
                                    n_XX_p frames for the soldier codes the
                                    enemy scripts use, n_kos_0..9 (run),
                                    n_vurul (hit)
  yumurta_dur_1..2, yumurta_ates_1..4
                                    the egg turret -> yumurta_0..5 (0-1 shut,
                                    2-5 opening to fire)
  tabela_X_1..4, isik_1..4          neon signs (4 frames each) -> strips in
                                    ../../assets/neon/tabela/ (the level
                                    builder animates them, see
                                    addons/bolum_araci/bolum_yapici.gd)
  arka_on.png                       the water tanks of the near roofs ->
                                    big props (depo, depo_2, blok)

    import neon; neon.frames() -> {key: (image, ox, oy)};  neon.props()
"""
import os

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'kaynak', 'neon')
PROPS = os.path.join(HERE, '..', '..', 'assets', 'neon', 'tabela')

# the cop cells are 61x64, feet on the last row; the art faces left and is
# mirrored (enemy frames face right). Enemies stand with their bottom pixel
# row at pos.y + 15.
COP_W, COP_H = 61, 64
COP_OX = 30
FOOT_DY = 15


def _img(name):
    return Image.open(os.path.join(SRC, name)).convert('RGBA')


def _cop(name):
    im = _img(name).transpose(Image.FLIP_LEFT_RIGHT)
    return im, COP_OX, COP_H - 1 - FOOT_DY


def _barrier():
    """Code 0x26: the cop's head and gun over a striped road barrier."""
    cop = _img('polis_dur_3.png').transpose(Image.FLIP_LEFT_RIGHT)
    top = cop.crop((10, 6, 58, 36))
    im = Image.new('RGBA', (48, 40), (0, 0, 0, 0))
    im.alpha_composite(top, (0, 0))
    d = ImageDraw.Draw(im)
    k = (26, 5, 33, 255)
    d.polygon([(2, 39), (6, 22), (42, 22), (46, 39)], fill=(110, 92, 150, 255), outline=k)
    d.line([7, 23, 41, 23], fill=(185, 160, 215, 255))
    for i, x in enumerate(range(8, 42, 8)):
        d.polygon([(x, 26), (x + 4, 26), (x + 1, 35), (x - 3, 35)], fill=(255, 60, 170, 255))
    d.line([3, 38, 45, 38], fill=(60, 40, 90, 255))
    return im, 24, 24


def frames():
    f = {}
    run = [_cop('polis_kos_%d.png' % i) for i in range(1, 11)]
    stand = [_cop('polis_dur_%d.png' % i) for i in range(1, 4)]
    for i, fr in enumerate(run):
        f['n_kos_%d' % i] = fr
    codes = {0x1b: run[0], 0x1c: run[2], 0x1d: run[4], 0x1e: run[6], 0x1f: run[8], 0x20: run[3],
             0x23: stand[2], 0x24: stand[2], 0x25: stand[2], 0x27: stand[0], 0x28: stand[2]}
    for code, fr in codes.items():
        for p in range(4):
            f['n_%02x_%d' % (code, p)] = fr
    bar = _barrier()
    for p in range(4):
        f['n_26_%d' % p] = bar
    f['n_vurul'] = stand[1]
    f['n_dur_0'] = stand[0]
    f['n_dur_1'] = stand[1]
    f['n_nisan'] = stand[2]
    # egg turret (44x62, faces left as drawn; origin = middle of its feet)
    eggs = [_img('yumurta_dur_%d.png' % i) for i in (1, 2)] + [_img('yumurta_ates_%d.png' % i) for i in range(1, 5)]
    for i, im in enumerate(eggs):
        f['yumurta_%d' % i] = (im, 21, 61)
    return f


SIGNS = {
    # name: (file prefix, frames)
    'ekran': ('tabela_a', 4), 'hayat': ('tabela_b', 4), 'harf': ('tabela_c', 4),
    'kucuk': ('tabela_d', 4), 'dikey': ('tabela_e', 4), 'isik': ('isik', 4),
}


def props():
    """Neon sign strips (frames side by side) and the roof tanks."""
    os.makedirs(PROPS, exist_ok=True)
    for name, (pre, n) in SIGNS.items():
        ims = [_img('%s_%d.png' % (pre, i)) for i in range(1, n + 1)]
        w, h = ims[0].size
        strip = Image.new('RGBA', (w * n, h), (0, 0, 0, 0))
        for i, im in enumerate(ims):
            strip.alpha_composite(im, (i * w, 0))
        strip.save(os.path.join(PROPS, name + '.png'))
    near = _img('arka_on.png')
    for name, box in (('depo', (10, 86, 81, 160)), ('blok', (86, 96, 193, 160)), ('depo_2', (203, 78, 263, 160))):
        near.crop(box).save(os.path.join(PROPS, name + '.png'))
    print('neon props:', len(SIGNS) + 3)


if __name__ == '__main__':
    props()
    fr = frames()
    keys = ['n_kos_%d' % i for i in range(10)] + ['n_24_0', 'n_26_0', 'n_27_0', 'n_vurul'] + \
        ['yumurta_%d' % i for i in range(6)]
    out = Image.new('RGBA', (len(keys) * 56, 100), (42, 0, 63, 255))
    for i, k in enumerate(keys):
        im, ox, oy = fr[k]
        out.alpha_composite(im, (i * 56 + 28 - ox, 70 - oy))
    d = ImageDraw.Draw(out)
    d.line([0, 70 + FOOT_DY, out.width, 70 + FOOT_DY], fill=(255, 255, 0, 255))
    out.resize((out.width * 2, out.height * 2), Image.NEAREST).save(
        os.path.join(os.environ.get('TMPDIR', '/tmp'), 'neon.png'))
    print(len(fr), 'frames')
