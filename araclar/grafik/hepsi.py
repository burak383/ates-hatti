"""Builds every graphic asset of the game into ../../assets:
sprites.png/json (player, enemies, boss, HUD), tiles.png/json, bg/*.png,
font.png/json, baslik.png (title logo) and ../../icon.png.

    python3 hepsi.py
"""
import os
import sys
import json
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from piksel import Sheet, Canvas, Part, hexc, outlined, recolor  # noqa: E402
import oyuncu  # noqa: E402
import dusmanlar  # noqa: E402
import boss  # noqa: E402
import boss2  # noqa: E402
import karolar  # noqa: E402
import arkaplan  # noqa: E402
import yazi  # noqa: E402

ASSETS = os.path.join(HERE, '..', '..', 'assets')

LIFE = """
.wWWWw.
wWWWWWw
wWWzzzz
vwzZyoz
.vvzzz.
..CcC..
"""


HEART = """
.RR.RR.
RrRRRRR
RRRRRRR
.RRRRR.
..RRR..
...R...
"""
HEART_PAL = {'R': hexc('e2483e'), 'r': hexc('ffc0b0')}
HEART_EMPTY = {'R': hexc('3a3450'), 'r': hexc('5a5470')}

# checkpoint flag: pole standing on the ground (origin = pole foot)
POLE = """
hh
mm
mm
mm
mm
mm
mm
mm
mm
mm
mm
mm
mm
mm
mm
mm
mm
mm
mm
mm
MM
"""
FLAG_DOWN = """
ff
fF
fF
fF
fF
fF
.f
"""
FLAG_UP = ["""
cccccccc..
cCbbbbbcc.
cCbcccbccc
cCbbbbbcc.
cccccccc..
""", """
ccccccc...
cCbbbbbcc.
cCbcccbccc
cCbbbbbccc
ccccccccc.
"""]
FLAG_PAL = {'h': hexc('ffffff'), 'm': hexc('a8b2c2'), 'M': hexc('4c5468'),
            'f': hexc('7c8496'), 'F': hexc('4c5468'),
            'c': hexc('ff9a30'), 'C': hexc('c05a10'), 'b': hexc('fff2a0')}
BASE = """
.MMMM.
MmmmmM
"""


# factory robots (level theme "fabrika"): dark helmets, hazard-yellow bodies,
# cyan eyes; snipers orange, heavies gunmetal
FACTORY_CODES = set(range(0x1b, 0x21)) | {0x23, 0x24, 0x25, 0x26, 0x27, 0x28}
_P = dusmanlar.PAL
FACTORY_COLORS = {
    _P['E']: hexc('8a8aa0'), _P['e']: hexc('5a5a70'), _P['D']: hexc('34344a'),
    _P['R']: hexc('ffc030'), _P['r']: hexc('a06a10'),
    _P['L']: hexc('4ad8ff'), _P['Y']: hexc('e8ffff'),
    _P['P']: hexc('ff8a30'), _P['p']: hexc('a04a10'),
    _P['O']: hexc('8a94a8'), _P['o']: hexc('4a5468'),
}


def hud(sheet):
    cv = Canvas(16, 16, 8, 8)
    cv.put(Part(oyuncu.HEAD, oyuncu.PAL), -5, -4)
    sheet.add_canvas('hud_can', cv)
    for key, pal in (('hud_kalp', HEART_PAL), ('hud_kalp_bos', HEART_EMPTY)):
        cv = Canvas(16, 16, 8, 8)
        cv.put(Part(HEART, pal), -3, -3)
        sheet.add_canvas(key, cv)
    # checkpoint flags: 0 waiting (flag down), 1-2 reached (waving)
    for i in range(3):
        cv = Canvas(32, 40, 8, 34)
        cv.put(Part(BASE, FLAG_PAL), -3, -2)
        cv.put(Part(POLE, FLAG_PAL), -1, -23)
        if i == 0:
            cv.put(Part(FLAG_DOWN, FLAG_PAL), 1, -21)
        else:
            cv.put(Part(FLAG_UP[i - 1], FLAG_PAL), 1, -22)
        sheet.add_canvas('bayrak_%d' % i, cv)


def sprites():
    sh = Sheet(1024)
    for code, cv in oyuncu.frames().items():
        if cv is None:
            continue
        sh.add('p_%02x_0' % code, cv.im, cv.ox, cv.oy)
        sh.add('p_%02x_1' % code, oyuncu.alt(cv.im), cv.ox, cv.oy)
    for code, cvs in dusmanlar.frames().items():
        for p, cv in enumerate(cvs):
            sh.add('e_%02x_%d' % (code, p), cv.im, cv.ox, cv.oy)
            if code in FACTORY_CODES:
                sh.add('f_%02x_%d' % (code, p), recolor(cv.im, FACTORY_COLORS), cv.ox, cv.oy)
    for key, (im, ox, oy) in boss.frames().items():
        sh.add(key, im, ox, oy)
    for key, (im, ox, oy) in boss2.frames().items():
        sh.add(key, im, ox, oy)
    # v1.7: level 3 art from the packs the player added (magma.py)
    import magma
    import drake
    for key, (im, ox, oy) in magma.frames().items():
        sh.add(key, im, ox, oy)
    for key, (im, ox, oy) in drake.frames().items():
        sh.add(key, im, ox, oy)
    # v1.8: the red and the blue soldier (the player's other looks)
    import oyuncu_asker
    for key, (im, ox, oy) in oyuncu_asker.frames().items():
        sh.add(key, im, ox, oy)
    # v3.6: the commando (the new main look, oyuncu_gunner.py)
    import oyuncu_gunner
    for key, (im, ox, oy) in oyuncu_gunner.frames().items():
        sh.add(key, im.crop(im.getbbox()) if im.getbbox() else im,
               ox - (im.getbbox() or (0, 0))[0], oy - (im.getbbox() or (0, 0))[1])
    # v1.9: level 4 robot cops and egg turrets (neon.py)
    import neon
    import komiser
    import akbaba
    for mod in (neon, komiser, akbaba):
        for key, (im, ox, oy) in mod.frames().items():
            sh.add(key, im, ox, oy)
    # v2.0: soldiers and flyers of levels 5-10, their projectiles and hazards
    import dusmanlar_v2
    import mermiler_v2
    import solucan
    import yaratiklar_v35
    for mod in (dusmanlar_v2, mermiler_v2, solucan, yaratiklar_v35):
        for key, (im, ox, oy) in mod.frames().items():
            sh.add(key, im, ox, oy)
    hud(sh)
    atlas, index = sh.build()
    atlas.save(os.path.join(ASSETS, 'sprites.png'))
    with open(os.path.join(ASSETS, 'sprites.json'), 'w') as f:
        json.dump(index, f, separators=(',', ':'), sort_keys=True)
    return atlas, index


def logo():
    """Title logo: the font at 3x with a hot gradient, outline and drop shadow."""
    text = ['ATEŞ', 'HATTI']
    font = {ch: yazi.G[ch].split('|') for ch in yazi.G}
    # full-height S with the cedilla hanging below the baseline
    font['Ş'] = yazi.G['S'].split('|') + ['..X..', '.XX..']
    s = 4
    w = max(len(t) for t in text) * 6 * s + 8
    h = len(text) * 10 * s + 8
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    grad = ['fff6c0', 'ffe070', 'ffb040', 'ff7a20', 'e04018', 'a02010', '701810']
    for li, line in enumerate(text):
        lw = len(line) * 6 * s
        x0 = (w - lw) // 2
        y0 = 4 + li * 10 * s
        for ci, ch in enumerate(line):
            for gy, row in enumerate(font[ch]):
                for gx, c in enumerate(row):
                    if c != 'X':
                        continue
                    for yy in range(s):
                        for xx in range(s):
                            py = gy * s + yy
                            col = grad[min(len(grad) - 1, min(py, 7 * s - 1) * len(grad) // (7 * s))]
                            im.putpixel((x0 + ci * 6 * s + gx * s + xx, y0 + py), hexc(col) + (255,))
    shadow = Image.new('RGBA', im.size, (0, 0, 0, 0))
    a = im.split()[3]
    shadow.paste((40, 16, 50, 255), (0, 0), a)
    out = Image.new('RGBA', (w + 4, h + 4), (0, 0, 0, 0))
    out.alpha_composite(outlined(shadow, (20, 8, 28)), (3, 3))
    out.alpha_composite(outlined(im, (20, 8, 28)), (0, 0))
    out.save(os.path.join(ASSETS, 'baslik.png'))


def icon():
    cv = Canvas(16, 16, 0, 0)
    cv.put(Part(oyuncu.HEAD, oyuncu.PAL), 3, 4)
    im = cv.im.resize((128, 128), Image.NEAREST)
    bg = Image.new('RGBA', (128, 128), hexc('2a1c4a') + (255,))
    d = ImageDraw.Draw(bg)
    d.rectangle([0, 96, 127, 127], fill=hexc('ff8a5c') + (255,))
    bg.alpha_composite(im)
    bg.save(os.path.join(ASSETS, '..', 'icon.png'))


def main():
    os.makedirs(os.path.join(ASSETS, 'bg'), exist_ok=True)
    atlas, index = sprites()
    karolar.build(os.path.join(ASSETS, 'tiles.png'), os.path.join(ASSETS, 'tiles.json'))
    arkaplan.build(os.path.join(ASSETS, 'bg'))
    yazi.build(os.path.join(ASSETS, 'font.png'), os.path.join(ASSETS, 'font.json'))
    # v1.5: the title logo and the game fonts come from the Jersey fonts
    import baslik_logo
    import yazi_tipi
    for n, (f, sz) in yazi_tipi.FONTS.items():
        yazi_tipi.build(n, f, sz)
    yazi_tipi.cursor()
    baslik_logo.build()
    import tank_hasar
    tank_hasar.build()
    # v1.7: level 3 tiles, backgrounds and the mid-boss strips
    import karolar_magma
    import arkaplan_magma
    import muhafiz
    karolar_magma.build()
    arkaplan_magma.build()
    muhafiz.build()
    # v1.9: level 4 tiles, backgrounds and neon signs
    import karolar_neon
    import arkaplan_neon
    import neon
    karolar_neon.build()
    arkaplan_neon.build()
    neon.props()
    import komiser
    komiser.build()
    icon()
    print('sprites', len(index), atlas.size)


if __name__ == '__main__':
    main()
