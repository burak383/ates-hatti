"""v3.0 (retro review G6): the armoured train's wheels, so the cars read as
railway cars and not as grey blocks. A spoked steel wheel, 4 frames of its
turn (16x16 each), drawn under every car by game/tren_vagon.gd.

    python3 tren_v3.py      -> assets/tren/teker.png
"""
import math
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'tren', 'teker.png')
KOYU = (20, 16, 26, 255)
CELIK = (92, 92, 108, 255)
ACIK = (150, 152, 168, 255)
GOBEK = (196, 170, 120, 255)

im = Image.new('RGBA', (64, 16), (0, 0, 0, 0))
for f in range(4):
    a0 = f * math.pi / 8           # 4 spokes: a quarter turn in 4 frames
    for y in range(16):
        for x in range(16):
            dx, dy = x - 7.5, y - 7.5
            r = math.hypot(dx, dy)
            if r > 7.6:
                continue
            a = math.atan2(dy, dx)
            if r > 6.5:
                p = KOYU
            elif r > 5.0:
                p = ACIK if dy < -1 else CELIK
            elif r < 1.6:
                p = GOBEK
            elif r < 2.4:
                p = KOYU
            else:
                d = (a - a0) % (math.pi / 2)
                p = CELIK if min(d, math.pi / 2 - d) * r < 1.0 else KOYU
            im.putpixel((f * 16 + x, y), p)
im.save(OUT)
print(OUT)
