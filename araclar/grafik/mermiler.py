"""Bullet / laser sprites for v1.4, from the pack the player added
("Sprites - Lasers Bullets 1-66", big glowing images). Each chosen image is
cropped to its glow and shrunk (with smooth resampling) to game size, then
written to ../../assets/mermi/<name>.png pointing right.

    python3 mermiler.py KAYNAK_KLASORU      (folder with 01.png ... 66.png)
"""
import os
import sys

from PIL import Image

# name: (source number, target width or None, target height or None)
SECIM = {
    # player (cool colours)
    'oyuncu_normal': ('07', None, 9),     # cyan orb
    'oyuncu_hizli': ('18', 20, None),     # yellow streak
    'oyuncu_yayilim': ('08', None, 10),   # green orb
    'oyuncu_lazer': ('15', 26, None),     # long cyan beam
    'oyuncu_alev': ('19', 24, None),      # orange fire streak
    # enemies (red / pink)
    'dusman': ('02', None, 9),            # red orb
    'dusman_gumus': ('03', None, 9),      # magenta orb (turrets)
    'tank_mermi': ('02', None, 15),       # big red orb (tank shells)
}


def premul_resize(im, size):
    """Resize RGBA without dark fringes (premultiplied alpha)."""
    r, g, b, a = im.split()
    import numpy as np
    arr = np.asarray(im).astype(np.float32) / 255.0
    arr[..., :3] *= arr[..., 3:4]
    pm = Image.fromarray((arr * 255).astype('uint8'), 'RGBA')
    pm = pm.resize(size, Image.LANCZOS)
    out = np.asarray(pm).astype(np.float32) / 255.0
    al = out[..., 3:4]
    out[..., :3] = np.where(al > 0.004, out[..., :3] / np.maximum(al, 0.004), 0)
    out = np.clip(out, 0, 1)
    return Image.fromarray((out * 255).astype('uint8'), 'RGBA')


def main(src):
    here = os.path.dirname(os.path.abspath(__file__))
    out_dir = os.path.join(here, '..', '..', 'assets', 'mermi')
    os.makedirs(out_dir, exist_ok=True)
    for name, (num, tw, th) in SECIM.items():
        im = Image.open(os.path.join(src, num + '.png')).convert('RGBA')
        # crop to where the glow is noticeable
        a = im.split()[3].point(lambda v: 255 if v > 24 else 0)
        im = im.crop(a.getbbox())
        w, h = im.size
        if tw:
            size = (tw, max(3, round(h * tw / w)))
        else:
            size = (max(3, round(w * th / h)), th)
        small = premul_resize(im, size)
        small.save(os.path.join(out_dir, name + '.png'))
        print('%-16s %s -> %dx%d' % (name, num, *size))


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else '.')
