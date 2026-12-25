"""Game fonts (v1.5): the open pixel fonts "Jersey 10" and "Jersey 15"
(SIL Open Font License, assets/yazi/OFL.txt) rendered at their native pixel
size into bitmap atlases the game draws with (game/yazi.gd):

    assets/yazi/kucuk.png + kucuk.json    Jersey 10  (capitals 10 px)
    assets/yazi/buyuk.png + buyuk.json    Jersey 15  (capitals 15 px)

Each atlas has two strips: the glyphs (white) and, under them, the same
glyphs grown by one pixel for the dark outline. The json gives, per
character, [x, w, h, xoff, yoff, advance]; yoff is from the top of the
capitals. Also writes assets/yazi/ok.png, the menu cursor.

    python3 yazi_tipi.py
"""
import json
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets', 'yazi')

# font file, pixel size of one em (the fonts are drawn on a pixel grid)
FONTS = {
    'kucuk': ('Jersey10-Regular.ttf', 18 + 2 / 3),
    'buyuk': ('Jersey15-Regular.ttf', 27),
}
CHARS = ''.join(chr(c) for c in range(32, 127)) + 'ÇĞİÖŞÜçğıöşüÂâÎîÛû°·•ÄßäÉÈÊËÀÏÔÙŒéèêëàïôùœÑñÁÍÓÚáíóú¿¡ÃÕãõ«»„“”’–—…ŸÿẞÌìÒò'


def build(name, file, size):
    font = ImageFont.truetype(os.path.join(OUT, file), size=size)
    cap = -font.getbbox('H', anchor='ls')[1]
    glyphs = []
    for ch in CHARS:
        box = font.getbbox(ch, anchor='ls')
        adv = round(font.getlength(ch))
        w, h = box[2] - box[0], box[3] - box[1]
        if w <= 0 or h <= 0:
            glyphs.append((ch, None, 0, 0, 0, 0, adv))
            continue
        im = Image.new('L', (w, h), 0)
        d = ImageDraw.Draw(im)
        d.fontmode = '1'
        d.text((-box[0], -box[1]), ch, font=font, fill=255, anchor='ls')
        glyphs.append((ch, im, w, h, box[0], box[1] + cap, adv))
    cell_h = max(g[3] for g in glyphs if g[1] is not None) + 2
    width = sum(g[2] + 2 for g in glyphs if g[1] is not None)
    atlas = Image.new('RGBA', (width, cell_h * 2), (0, 0, 0, 0))
    index = {}
    x = 0
    for ch, im, w, h, xo, yo, adv in glyphs:
        if im is None:
            index[ch] = [0, 0, 0, 0, 0, adv]
            continue
        white = Image.new('RGBA', (w, h), (255, 255, 255, 255))
        atlas.paste(white, (x + 1, 1), im)
        grown = Image.new('L', (w + 2, h + 2), 0)
        grown.paste(im, (1, 1))
        grown = grown.filter(ImageFilter.MaxFilter(3))
        atlas.paste(Image.new('RGBA', (w + 2, h + 2), (255, 255, 255, 255)), (x, cell_h), grown)
        index[ch] = [x, w, h, xo, yo, adv]
        x += w + 2
    asc, desc = font.getmetrics()
    meta = {'cap': cap, 'line': cap + max(4, desc) + 1, 'cell_h': cell_h, 'glyphs': index}
    atlas.save(os.path.join(OUT, name + '.png'))
    with open(os.path.join(OUT, name + '.json'), 'w', encoding='utf-8') as f:
        json.dump(meta, f, ensure_ascii=False)
    print(name, atlas.size, 'cap', cap, 'line', meta['line'], len(index), 'chars')


def cursor():
    """A small pointed arrow for the menus (7x9, white with dark outline)."""
    rows = ['X......', 'XX.....', 'XXX....', 'XXXX...', 'XXXXX..', 'XXXX...', 'XXX....', 'XX.....', 'X......']
    im = Image.new('RGBA', (9, 11), (0, 0, 0, 0))
    px = im.load()
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c == 'X':
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        if px[x + 1 + dx, y + 1 + dy][3] == 0:
                            px[x + 1 + dx, y + 1 + dy] = (16, 8, 30, 255)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c == 'X':
                px[x + 1, y + 1] = (255, 255, 255, 255)
    im.save(os.path.join(OUT, 'ok.png'))


if __name__ == '__main__':
    for n, (f, s) in FONTS.items():
        build(n, f, s)
    cursor()
