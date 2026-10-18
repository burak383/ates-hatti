"""Title logo (v1.5): "ATEŞ HATTI" in the big game font (Jersey 15) drawn
three times bigger with a fire gradient, a light top edge, a two-step dark
outline and a drop shadow. Writes ../../assets/baslik.png.

    python3 baslik_logo.py
"""
import os

from PIL import Image, ImageColor, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, '..', '..', 'assets')
FONT = os.path.join(ASSETS, 'yazi', 'Jersey15-Regular.ttf')
GRAD = ['fff6b0', 'ffd040', 'ff9a20', 'f05018', 'b02018']


def build(text='ATEŞ HATTI', sc=3, out=None):
    font = ImageFont.truetype(FONT, size=27)
    box = font.getbbox(text, anchor='ls')
    w, h = box[2] - box[0], box[3] - box[1]
    cap = -font.getbbox('H', anchor='ls')[1]
    m = Image.new('L', (w, h), 0)
    d = ImageDraw.Draw(m)
    d.fontmode = '1'
    d.text((-box[0], -box[1]), text, font=font, fill=255, anchor='ls')
    m = m.resize((w * sc, h * sc), Image.NEAREST)
    top = (-box[1] - cap) * sc          # where the capitals start (accents above)
    pad = 6
    size = (m.width + pad * 2, m.height + pad * 2 + sc)
    base = Image.new('L', size, 0)
    base.paste(m, (pad, pad))
    out1 = base.filter(ImageFilter.MaxFilter(3))
    out2 = out1.filter(ImageFilter.MaxFilter(3))
    canvas = Image.new('RGBA', size, (0, 0, 0, 0))
    shadow = Image.new('L', size, 0)
    shadow.paste(out2, (sc, sc * 2))
    canvas.paste(Image.new('RGBA', size, (20, 6, 24, 190)), (0, 0), shadow)
    canvas.paste(Image.new('RGBA', size, (30, 8, 30, 255)), (0, 0), out2)
    canvas.paste(Image.new('RGBA', size, (120, 30, 20, 255)), (0, 0), out1)
    cols = [ImageColor.getrgb('#' + c) for c in GRAD]
    fill = Image.new('RGBA', size)
    px = fill.load()
    y0, y1 = pad + top, pad + top + cap * sc
    for y in range(size[1]):
        t = min(max((y - y0) / max(1, y1 - y0), 0.0), 0.999)
        c = cols[int(t * len(cols))]
        for x in range(size[0]):
            px[x, y] = c + (255,)
    canvas.paste(fill, (0, 0), base)
    # a light line along the top edge of every stroke
    a = base.load()
    hl = Image.new('L', size, 0)
    hp = hl.load()
    for y in range(sc, size[1]):
        for x in range(size[0]):
            if a[x, y] and not a[x, y - sc]:
                hp[x, y] = 255
    canvas.paste(Image.new('RGBA', size, (255, 255, 228, 255)), (0, 0), hl)
    canvas.save(out or os.path.join(ASSETS, 'baslik.png'))
    return canvas


if __name__ == '__main__':
    print(build().size)
