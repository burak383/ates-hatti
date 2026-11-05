"""Level 3 ("Proje Magma") sprites taken from the packs the player added
(sources in kaynak/, credits in assets/magma/KAYNAK.txt):

  (v4.0) the "m" enemy set (soldiers) comes from dusmanlar_v2.py: the CC0
                   space marines in black armour with a red visor
  reaperbot.png    Reaperbot by Emcee Flesher (OGA-BY 3.0) -> the attack
                   drone of level 3: m_uc_0..7 (hovering), m_pike_0..7 (dive)
  spidbot.png      Spidbot by Emcee Flesher (OGA-BY 3.0) -> orumcek_0..4
  (v4.0) the laser turret is drawn here (lazer_taret_ciz): lazer_0..4,
                   lazer_isin_0..1 (16 px piece of the beam), lazer_agiz_0..1
  cybertooth.png   Cyber-Tooth by Emcee Flesher (OGA-BY 3.0), the orange set
                   -> the serpent of GİGA-DRAKE: drake_bas_M_H (mouth M 0..2,
                   heat H 0..4), drake_govde_H_D and drake_kuyruk_H_D
                   (direction D 0..15: D points at -22.5*D degrees, 0 = right,
                   4 = down)

    import magma; magma.frames() -> {key: (image, ox, oy)}
"""
import os

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, 'kaynak')

def _sheet_cells(path, cw, ch, cols, rows, x0=0, y0=0):
    sheet = Image.open(path).convert('RGBA')
    out = []
    for r in range(rows):
        line = []
        for c in range(cols):
            line.append(sheet.crop((x0 + c * cw, y0 + r * ch, x0 + c * cw + cw, y0 + r * ch + ch)))
        out.append(line)
    return out


def lazer_taret_ciz(evre):
    """v4.0: the laser turret, 72x72, facing right: a squat armoured base,
    a round head on a neck and a ringed barrel. evre: 0 idle, 1 charging,
    2 firing (thin), 3 firing (thick), 4 cooling."""
    import random
    import cevre_v40 as C
    rnd = random.Random(70 + evre)
    im = Image.new('RGBA', (72, 72), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    govde = (70, 72, 84)
    # base, neck, head, barrel
    d.polygon([(14, 67), (20, 56), (52, 56), (58, 67)], fill=govde)
    d.rectangle([31, 44, 41, 56], fill=govde)
    d.ellipse([20, 22, 50, 48], fill=govde)
    d.rectangle([44, 29, 66, 39], fill=govde)
    im = C.golgele(im, [(150, 154, 170), govde, (40, 40, 50), (14, 12, 20)], rnd, 0.06)
    px = im.load()
    d = ImageDraw.Draw(im)
    kirmizi = [(255, 70, 60), (255, 120, 90), (255, 200, 150), (255, 240, 220), (200, 50, 40)][evre]
    # barrel rings and the eye
    for x in (50, 56, 62):
        d.line([x, 30, x, 38], fill=(30, 28, 38))
    d.rectangle([64, 31, 66, 37], fill=kirmizi)
    d.ellipse([29, 29, 39, 39], fill=(30, 20, 26))
    r = 3 + (1 if evre in (1, 2, 3) else 0)
    d.ellipse([34 - r, 34 - r, 34 + r, 34 + r], fill=kirmizi)
    px[33, 32] = (255, 255, 255, 255)
    # red trim on the base and a vent on the head
    d.line([22, 60, 50, 60], fill=(180, 40, 40))
    d.line([25, 25, 33, 23], fill=(180, 40, 40))
    if evre == 1:                                   # charging: sparks at the muzzle
        for _ in range(6):
            px[rnd.randint(62, 70), rnd.randint(28, 40)] = (255, 220, 180, 255)
    return im


def lazer_isin_ciz(kalin, agiz):
    """16x16 piece of the beam (centre at y 8); the mouth piece flares."""
    im = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
    px = im.load()
    yari = 2 if not kalin else 3
    for x in range(16):
        ek = (3 - x // 5) if agiz else 0
        h = yari + max(0, ek)
        for y in range(8 - h, 8 + h + 1):
            dd = abs(y - 8)
            c = (255, 250, 240) if dd <= h - 2 else ((255, 120, 100) if dd < h else (200, 40, 40))
            px[x, y] = c + (255,)
    return im


def frames():
    f = {}
    # v4.0: the soldiers are the CC0 space marines in black armour with a red
    # visor (dusmanlar_v2.py set "m"); the "Soldier Version Four" sheet is no
    # longer used (its licence could not be confirmed)
    import dusmanlar_v2
    f.update(dusmanlar_v2.soldier_set('m'))
    # Reaperbot: 8 frames per row, 42x44 cells (v2.0: they were cut 48 wide,
    # so the frames slid sideways and the 8th was the sheet's purple label);
    # row 1 upright, row 0 diving
    reaper = _sheet_cells(os.path.join(SRC, 'reaperbot.png'), 42, 44, 8, 3)
    # the art faces left; enemy frames face right (the game mirrors them)
    for i in range(8):
        f['m_uc_%d' % i] = (reaper[1][i].transpose(Image.FLIP_LEFT_RIGHT), 20, 22)
        f['m_pike_%d' % i] = (reaper[0][i].transpose(Image.FLIP_LEFT_RIGHT), 20, 22)
    # Spidbot (purple), 5 frames of 44x42
    spid = _sheet_cells(os.path.join(SRC, 'spidbot.png'), 44, 42, 5, 1)
    for i in range(5):
        f['orumcek_%d' % i] = (spid[0][i], 22, 21)
    # laser turret (v4.0: drawn here, see lazer_taret_ciz): the turret alone
    # (origin = middle of its base, on the ground) and pieces of the beam
    # (origin = left end, beam centre)
    for i in range(5):
        f['lazer_%d' % i] = (lazer_taret_ciz(i), 36, 67)
    for k in range(2):
        f['lazer_isin_%d' % k] = (lazer_isin_ciz(k, False), 0, 8)
        f['lazer_agiz_%d' % k] = (lazer_isin_ciz(k, True), 0, 8)
    # Cyber-Tooth, orange set (second block of the sheet, from y 504)
    ct = os.path.join(SRC, 'cybertooth.png')
    heads = _sheet_cells(ct, 48, 48, 5, 3, 0, 504)
    for m in range(3):
        for h in range(5):
            f['drake_bas_%d_%d' % (m, h)] = (heads[m][h], 24, 24)
    segs = _sheet_cells(ct, 36, 36, 16, 5, 0, 648)
    tails = _sheet_cells(ct, 36, 36, 16, 5, 0, 828)
    for h in range(5):
        for d in range(16):
            f['drake_govde_%d_%d' % (h, d)] = (segs[h][d], 18, 18)
            f['drake_kuyruk_%d_%d' % (h, d)] = (tails[h][d], 18, 18)
    return f


if __name__ == '__main__':
    fr = frames()
    print(len(fr), 'frames')
    keys = ['m_kos_%d' % i for i in range(6)] + ['m_24_0', 'm_26_0', 'm_27_0', 'm_28_0', 'm_vurul',
            'm_uc_0', 'm_pike_0', 'orumcek_0', 'lazer_0', 'lazer_2', 'drake_bas_0_4', 'drake_bas_2_4']
    out = Image.new('RGBA', (len(keys) * 80, 120), (50, 40, 60, 255))
    for i, k in enumerate(keys):
        im, ox, oy = fr[k]
        out.alpha_composite(im, (i * 80 + 40 - ox, 90 - oy))
    out.resize((out.width * 2, out.height * 2), Image.NEAREST).save(
        os.path.join(os.environ.get('TMPDIR', '/tmp'), 'magma.png'))
