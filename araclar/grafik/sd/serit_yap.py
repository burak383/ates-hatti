"""v5.7: tek bir SD sprite'ından patron şeritleri (Idle, Walk, Attack; 6'şar
kare) üretir: kare kare hafif salınım, Attack'ta namlu parlaması.

    from serit_yap import serit_yap
    serit_yap('tank.png', 'assets/v57/patron/buzul_tanki', F=240, ofset=(12, 83),
              namlular=[(226, 145)], ucan=False)
"""
import os
from PIL import Image, ImageDraw


def serit_yap(kaynak, klasor, F, ofset, namlular=(), ucan=False):
    os.makedirs(klasor, exist_ok=True)
    art = Image.open(kaynak).convert('RGBA')
    for anim in ('Idle', 'Walk', 'Attack'):
        s = Image.new('RGBA', (F * 6, F), (0, 0, 0, 0))
        for i in range(6):
            dy = ([0, -1, -2, -1, 0, 1][i] if ucan else (1 if (i // 2) % 2 else 0))
            f = Image.new('RGBA', (F, F), (0, 0, 0, 0))
            f.alpha_composite(art, (ofset[0], ofset[1] + dy))
            if anim == 'Attack' and i % 3 == 0:
                d = ImageDraw.Draw(f)
                for (mx, my) in namlular:
                    d.ellipse((mx - 5, my - 5 + dy, mx + 5, my + 5 + dy), fill=(255, 214, 110, 255))
                    d.ellipse((mx - 2, my - 2 + dy, mx + 2, my + 2 + dy), fill=(255, 255, 255, 255))
            s.alpha_composite(f, (i * F, 0))
        s.save(os.path.join(klasor, anim + '.png'))
    print('şerit', klasor)


def kutulari_ciz(kaynak, cikis, F, ofset, kutular, capa):
    art = Image.open(kaynak).convert('RGBA')
    f = Image.new('RGBA', (F, F), (40, 90, 80, 255))
    f.alpha_composite(art, ofset)
    d = ImageDraw.Draw(f)
    for ad, (x, y, w, h), (mx, my) in kutular:
        d.rectangle((x, y, x + w, y + h), outline=(255, 60, 60, 255))
        d.ellipse((mx - 2, my - 2, mx + 2, my + 2), fill=(255, 255, 0, 255))
        d.text((x, y - 10), ad, fill=(255, 255, 255, 255))
    d.line((capa[0] - 6, capa[1], capa[0] + 6, capa[1]), fill=(0, 255, 255, 255))
    d.line((capa[0], capa[1] - 6, capa[0], capa[1] + 6), fill=(0, 255, 255, 255))
    f.resize((F * 2, F * 2), Image.NEAREST).save(cikis)
