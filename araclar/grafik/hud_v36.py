"""v3.6: HUD pictures: the hero's portrait for each look (assets/v36/hud/
portre_<prefix>.png, 18x16): the helmet and shoulders cut from the
standing frame in the sprite atlas, on transparency.

    python3 hud_v36.py      (after hepsi.sprites())
"""
import json
import os

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
A = os.path.join(HERE, '..', '..', 'assets')
OUT = os.path.join(A, 'v36', 'hud')
W, H = 18, 16


def portre(atlas, d, key):
    x, y, w, h, ox, oy = d[key]
    f = atlas.crop((x, y, x + w, y + h))
    bb = f.getbbox()
    f = f.crop(bb)
    # the head: the columns of the top 6 rows
    px = f.load()
    cols = [cx for cx in range(f.width) for cy in range(min(6, f.height)) if px[cx, cy][3]]
    mid = (min(cols) + max(cols)) // 2 if cols else f.width // 2
    out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    out.alpha_composite(f.crop((mid - W // 2, 0, mid - W // 2 + W, H)), (0, 1))
    return out


def build():
    os.makedirs(OUT, exist_ok=True)
    atlas = Image.open(os.path.join(A, 'sprites.png')).convert('RGBA')
    d = json.load(open(os.path.join(A, 'sprites.json')))
    for pre in ('p', 'pk', 'pm', 'pg'):
        portre(atlas, d, '%s_08_0' % pre).save(os.path.join(OUT, 'portre_%s.png' % pre))
    print('hud_v36: tamam')


if __name__ == '__main__':
    build()
