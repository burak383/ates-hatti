"""Level 9 ("Zırhlı Tren"), v2.0, theme "tren": a run along the roofs of the
armoured train rushing to the launch base (the sea, hills, poles and the
track slide past by themselves, see "kayma" in the theme). Fall between
the cars and the track takes you.

  boxcars, tank cars and flatcars with crates and turrets; couplings (=)
  three rows down let you climb back up; signal gantries (K) sweep over the
  roofs at head height - lie down; the hover ship "Avcı Gemisi" attacks
  over the long flatcar in the middle; at the front, the "Lokomotif".

Writes levels/bolum9.txt.

    python3 bolum9_tasarla.py
"""
from tasarim import Harita

W, H = 256, 18
h = Harita(W, H)
BOTTOM = 16          # the cars' undersides


def vagon(x0, x1, ust):
    """A car: roof (or deck) at row `ust` down to the bogies."""
    h.blok(x0, x1, ust, BOTTOM, '%')


def kaplin(x0, x1, y=13):
    h.kopru(x0, x1, y)


cars = [(0, 14, 10), (18, 35, 10), (39, 56, 13), (60, 79, 10), (83, 98, 11), (102, 119, 10),
        (123, 154, 12), (158, 176, 10), (180, 196, 13), (200, 216, 10)]
for i, (a, b, u) in enumerate(cars):
    vagon(a, b, u)
    if i + 1 < len(cars):
        kaplin(b + 1, cars[i + 1][0] - 1)
# the flatcar right behind the locomotive, the engine's own deck
h.blok(219, W - 1, 15, BOTTOM, '%')
kaplin(217, 218, 13)
# crates on the flatcars
for xx, yy in ((42, 11), (50, 11), (124, 10), (186, 11), (192, 11), (222, 13)):
    h.sandik(xx, yy)

# -------------------------------------------------------------- enemies ---
enemies = [
    (3, '*'),
    (9, 'R'), (21, 'N'), (26, 'R'), (30, 'K'), (34, 'U', 4),
    (45, 'T'), (47, 'R'), (53, 'B'), (58, '9', 6),
    (63, 'R'), (67, 'V'), (72, 'K'), (77, 'W', 4),
    (86, 'J'), (90, 'R'), (95, 'K'),
    (104, '!'), (108, 'R'), (112, 'N'), (114, 'K'), (118, 'U', 4),
    (125, '!'), (146, 'M'),
    (160, '!'), (164, 'R'), (167, 'J'), (170, 'K'), (174, 'B'),
    (183, 'R'), (189, 'G'), (195, 'N'), (198, '8', 6),
    (203, 'R'), (207, 'K'), (210, 'V'), (214, 'W', 4),
    (220, '!'), (228, '6', 9),
    (244, '@'),
]
for e in enemies:
    xx, ch = e[0], e[1]
    yy = e[2] if len(e) > 2 else None
    h.koy(xx, ch, yy)

header = """# ATEŞ HATTI - bölüm dosyası (rehber: levels/OKU_BENI.txt)
# 9. bölüm: zırhlı trenin üstünde koşu. Vagonlar arasına düşen raylara
# düşer (ölür). K: sinyal köprüsü - kırmızı ! yanınca yere yat.
ad: BÖLÜM 9
alt_baslik: ZIRHLI TREN
tema: tren
muzik: bolum8
boss_muzik: patron09
asagi_kaydir: evet
hava: kivilcim
dusman: K = kiris 0
dusman: M = ara_avci_gemisi 0
dusman: @ = boss_lokomotif 0
"""
h.yaz('bolum9.txt', header)
