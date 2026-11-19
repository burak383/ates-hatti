"""Level 6 ("Çöl Rafinerisi"), v2.0, theme "col":

  A  Çöl       - dunes in the purple dusk, pools of crude oil (deadly, "su:
                 petrol") crossed on the pipeline, cacti and agaves
  B  Rafineri  - the refinery: fire jets in the floor (F, X), catwalks above
                 them, an oil pit; the mid-boss "İki Ayaklı" in the pipe yard
  C  Depo      - the tank farm: a long catwalk over an oil channel, more fire
                 jets, and the sand yard where "Kum Solucanı" lives

Writes levels/bolum6.txt.

    python3 bolum6_tasarla.py
"""
from tasarim import Harita

W, H = 252, 20
G = 16
h = Harita(W, H)


def havuz(x0, x1, y=G):
    """A pool of crude oil from row y down."""
    h.bosalt(x0, x1, y, H - 1)
    h.satir(x0, x1, y, '~')
    h.blok(x0, x1, y + 1, H - 1, 'w')


# ------------------------------------------------------------- A: dunes ---
h.zemin(0, 20, G)
x = h.rampa_yukari(21, G, 13)
h.zemin(x, 38, 13)
x = h.rampa_asagi(39, 13, G)
h.zemin(x, 92, G)
havuz(47, 55)
h.kopru(46, 56, 13)                       # the pipeline over the oil
havuz(71, 78)
h.satir(72, 73, 14, '-')                  # rock ledges in the second pool
h.satir(76, 77, 14, '-')

# ---------------------------------------------------------- B: refinery ---
h.zemin(92, 170, G, '%')
h.kopru(96, 108, 12)                      # catwalk over the fire jets
havuz(112, 117)
h.kopru(111, 118, 13)
h.blok(124, 127, 13, G - 1, '%')          # a pump house to climb over
h.sandik(122, 14)
h.duvar(92, 130, 6, G - 1, 'W')
for xx in range(94, 130, 7):
    h.duvar(xx, xx, 7, G - 1, 'p')
h.duvar(92, 130, 6, 6, 't')
for xx in (100, 116):
    h.duvar(xx, xx + 1, 9, 10, 'v')
h.duvar(92, 130, G - 2, G - 2, 's')
h.kapi(119, G - 1)

# ------------------------------------------------------- C: tank farm ---
h.zemin(170, 171, G, '%')
havuz(172, 188)
h.kopru(170, 190, 13)                     # long catwalk over the oil channel
h.zemin(189, W - 1, G, '#')
h.sandik(200, 14)
h.sandik(210, 14)
h.duvar(190, 216, 7, G - 1, 'W')
h.duvar(190, 216, 7, 7, 't')
for xx in range(192, 216, 6):
    h.duvar(xx, xx, 8, G - 1, 'p')
h.kapi(206, G - 1)

# ---------------------------------------------------------- decoration ---
for xx, ch in [(8, 's'), (14, 'v'), (19, 'p'), (30, 't'), (35, 'q'), (44, 's'), (60, 'v'), (66, 't'),
               (82, 'p'), (88, 's'), (94, 'u'), (110, 'u'), (131, 'l'), (150, 'u'), (165, 'l'),
               (168, 'u'), (193, 'u'), (215, 'l'), (220, 's'), (226, 'v'), (247, 't')]:
    h.koy(xx, ch)

# -------------------------------------------------------------- enemies ---
enemies = [
    (3, '*'),
    # A: dunes
    (12, 'R'), (17, 'J'), (26, 'U', 8), (33, 'N'), (37, 'R'), (43, 'S'), (51, 'R', 12), (54, '1', 8),
    (58, 'B'), (62, '!'), (66, 'R'), (69, 'V'), (75, 'W', 9), (81, 'G'), (86, 'R'), (90, 'D'),
    # B: refinery
    (95, '!'), (98, 'F'), (101, 'R', 11), (104, 'X'), (106, 'N', 11), (110, 'R'), (114, '9', 8),
    (120, 'J'), (126, 'T'), (129, 'F'), (132, '!'), (156, 'M'),
    # C: tank farm
    (166, '!'), (174, 'R', 12), (178, 'U', 6), (182, 'S', 12), (186, 'R', 12), (192, 'F'),
    (195, 'N'), (197, 'X'), (203, 'R'), (205, '6', 8), (208, 'B'), (213, 'G'), (216, '!'),
    (236, '@'),
]
for e in enemies:
    xx, ch = e[0], e[1]
    yy = e[2] if len(e) > 2 else None
    h.koy(xx, ch, yy)

header = """# ATEŞ HATTI - bölüm dosyası (rehber: levels/OKU_BENI.txt)
# 6. bölüm: kum tepeleri -> rafineri -> tank çiftliği. Ham petrol (~)
# öldürür (su: petrol); yerdeki alev ağızları (F, X) sırayla alev püskürtür.
ad: BÖLÜM 6
alt_baslik: ÇÖL RAFİNERİSİ
tema: col
muzik: bolum6
boss_muzik: patron06
asagi_kaydir: hayir
su: petrol
bolgeler: col 0, rafineri 92, depo 170, avlu 214
hava: kum 0:94 214:252; firtina 6:44 60:70 212:232
dusman: F = alev_jeti 0
dusman: X = alev_jeti 2
dusman: M = ara_iki_ayakli 0
dusman: @ = boss_kum_solucani 0
"""
h.yaz('bolum6.txt', header)
