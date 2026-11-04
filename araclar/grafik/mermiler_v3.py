"""v3.0: enemy bullets that read on every background (retro review G3).

Contra's rule: an enemy bullet must be seen at first glance, on any floor or
sky. The old ones were a red glow with a white centre and vanished on the red
reactor, the neon tower and the pink sky. Now: a bright core, a coloured
ring, a hard dark outline (pops on light AND red backgrounds) and a faint
halo. Writes assets/mermi/dusman.png, dusman_gumus.png (11x11).

    python3 mermiler_v3.py
"""
import os
from PIL import Image

KOK = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'mermi')


def mermi(ad, cekirdek, halka, hale):
    n = 11
    im = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    c = (n - 1) / 2.0
    for y in range(n):
        for x in range(n):
            d = ((x - c) ** 2 + (y - c) ** 2) ** 0.5
            if d <= 1.6:
                p = (*cekirdek, 255)
            elif d <= 2.7:
                t = (d - 1.6) / 1.1
                p = tuple(int(cekirdek[i] * (1 - t) + halka[i] * t) for i in range(3)) + (255,)
            elif d <= 3.7:
                p = (*halka, 255)
            elif d <= 4.6:
                p = (22, 4, 14, 255)          # the dark outline
            elif d <= 5.6:
                p = (*hale, 70)
            else:
                continue
            im.putpixel((x, y), p)
    im.save(os.path.join(KOK, ad + '.png'))


mermi('dusman', (255, 255, 236), (255, 92, 60), (255, 120, 80))
mermi('dusman_gumus', (255, 255, 255), (170, 196, 230), (200, 220, 255))
print('dusman.png, dusman_gumus.png')
