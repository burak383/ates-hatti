"""Level 3 ("Proje Magma") sprites taken from the packs the player added
(sources in kaynak/, credits in assets/magma/KAYNAK.txt):

  kara_asker.png   black soldier with a red visor ("Soldier Version Four")
                   -> the "m" enemy set: m_XX_p frames for the soldier codes
                   the enemy scripts use, m_kos_0..7 (run), m_vurul (hit)
  reaperbot.png    Reaperbot by Emcee Flesher (OGA-BY 3.0) -> the attack
                   drone of level 3: m_uc_0..7 (hovering), m_pike_0..7 (dive)
  spidbot.png      Spidbot by Emcee Flesher (OGA-BY 3.0) -> orumcek_0..4
  lazer_taret_N    Laser Turret Pack -> lazer_0..4 (turret), lazer_isin_0..1
                   (16 px piece of the beam), lazer_agiz_0..1 (beam start)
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

# black soldier sheet: 3 columns x 22 rows of 116x67 cells, feet at y 65,
# body centred at x 57 (frames face right)
CELL_W, CELL_H = 116, 67
FOOT_X, FOOT_Y = 57, 64          # last row of the feet
# enemies stand with the bottom pixel row at pos.y + 15 (like the old art)
FOOT_DY = 15

ASKER = {
    # code -> (column, row) in the sheet
    0x1b: (0, 5), 0x1c: (1, 5), 0x1d: (2, 5), 0x1e: (0, 6), 0x1f: (1, 6),
    0x20: (0, 7),                       # in the air
    0x23: (2, 20), 0x24: (0, 0), 0x25: (2, 8),   # sniper: up, level, down
    0x27: (0, 14), 0x28: (2, 20),       # grenade robot: standing, throwing
}
KOS = [(0, 5), (1, 5), (2, 5), (0, 6), (1, 6), (2, 6), (0, 7), (1, 7)]


def _cell(sheet, col, row):
    return sheet.crop((col * CELL_W, row * CELL_H, col * CELL_W + CELL_W, row * CELL_H + CELL_H))


def _soldier(sheet, col, row):
    im = _cell(sheet, col, row)
    return im, FOOT_X, FOOT_Y - FOOT_DY


def _sandbag(sheet):
    """Code 0x26: the soldier's head and rifle over a wall of sandbags."""
    top = _cell(sheet, 0, 0).crop((30, 26, 100, 52))     # helmet to belt, aiming
    im = Image.new('RGBA', (44, 30), (0, 0, 0, 0))
    im.alpha_composite(top, (-6, -2))
    d = ImageDraw.Draw(im)
    bag = [(64, 58, 44), (98, 88, 62), (128, 116, 82), (34, 30, 26)]
    for i, (x, y) in enumerate([(0, 18), (14, 18), (28, 18), (7, 12), (21, 12)]):
        d.rounded_rectangle([x, y, x + 15, y + 9], 3, fill=bag[1] + (255,), outline=bag[3] + (255,))
        d.line([x + 3, y + 2, x + 12, y + 2], fill=bag[2] + (255,))
        d.line([x + 2, y + 7, x + 13, y + 7], fill=bag[0] + (255,))
    return im, 22, 14


def _sheet_cells(path, cw, ch, cols, rows, x0=0, y0=0):
    sheet = Image.open(path).convert('RGBA')
    out = []
    for r in range(rows):
        line = []
        for c in range(cols):
            line.append(sheet.crop((x0 + c * cw, y0 + r * ch, x0 + c * cw + cw, y0 + r * ch + ch)))
        out.append(line)
    return out


def frames():
    f = {}
    sheet = Image.open(os.path.join(SRC, 'kara_asker.png')).convert('RGBA')
    for code, (c, r) in ASKER.items():
        im, ox, oy = _soldier(sheet, c, r)
        for p in range(4):
            f['m_%02x_%d' % (code, p)] = (im, ox, oy)
    for i, (c, r) in enumerate(KOS):
        f['m_kos_%d' % i] = _soldier(sheet, c, r)
    f['m_vurul'] = _soldier(sheet, 0, 11)
    im, ox, oy = _sandbag(sheet)
    for p in range(4):
        f['m_26_%d' % p] = (im, ox, oy)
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
    # laser turret: the turret alone (origin = middle of its base, on the
    # ground) and pieces of the beam (origin = left end, beam centre)
    for i in range(5):
        im = Image.open(os.path.join(SRC, 'lazer_taret_%d.png' % (i + 1))).convert('RGBA')
        f['lazer_%d' % i] = (im.crop((8, 0, 80, 72)), 36, 67)
    for k, src in enumerate((3, 4)):
        im = Image.open(os.path.join(SRC, 'lazer_taret_%d.png' % src)).convert('RGBA')
        f['lazer_isin_%d' % k] = (im.crop((150, 22, 166, 38)), 0, 8)
        f['lazer_agiz_%d' % k] = (im.crop((76, 22, 92, 38)), 0, 8)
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
    keys = ['m_kos_%d' % i for i in range(8)] + ['m_24_0', 'm_26_0', 'm_27_0', 'm_28_0', 'm_vurul',
            'm_uc_0', 'm_pike_0', 'orumcek_0', 'lazer_0', 'lazer_2', 'drake_bas_0_4', 'drake_bas_2_4']
    out = Image.new('RGBA', (len(keys) * 80, 120), (50, 40, 60, 255))
    for i, k in enumerate(keys):
        im, ox, oy = fr[k]
        out.alpha_composite(im, (i * 80 + 40 - ox, 90 - oy))
    out.resize((out.width * 2, out.height * 2), Image.NEAREST).save(
        os.path.join(os.environ.get('TMPDIR', '/tmp'), 'magma.png'))
