"""Level 7 ("Bataklık Ormanı"), v2.0, theme "orman":

  A  Orman     - the tall forest: mossy ground, branches to climb (-), a
                 forest pool, swamp aliens (C) crawling out of the bushes,
                 wasps (U) and the olive soldiers
  B  Bataklık  - the drowned ruins: islands of mud in murky water (you can
                 swim), gas vents (Z, Y) puffing poison, and the mid-boss
                 "Bataklık Yaratığı" on the big island
  C  Lab       - the hidden laboratory: steel decks, ceilings, cloning tubes
                 behind, more vents, and the boss "Biyo-Çekirdek" at the end

Writes levels/bolum7.txt.

    python3 bolum7_tasarla.py
"""
from tasarim import Harita

W, H = 240, 20
G = 16
h = Harita(W, H)


def havuz(x0, x1, y=G):
    h.bosalt(x0, x1, y, H - 1)
    h.satir(x0, x1, y, '~')
    h.blok(x0, x1, y + 1, H - 1, 'w')


# ------------------------------------------------------------- A: forest ---
h.zemin(0, 92, G)
x = h.rampa_yukari(14, G, 14)
h.zemin(x, 24, 14)
x = h.rampa_asagi(25, 14, G)
havuz(31, 38)
h.satir(33, 34, 13, '-')                  # a branch over the pool
h.satir(44, 47, 13, '-')
h.satir(50, 53, 10, '-')
h.satir(56, 60, 12, '-')
h.zemin(62, 70, 14)
h.satir(76, 79, 13, '-')

# ------------------------------------------------------------- B: swamp ---
havuz(93, 133)
for a, b in ((97, 101), (106, 109), (114, 118), (123, 127)):
    h.zemin(a, b, G - 1)                  # mud islands, one row above the water
h.satir(102, 105, 12, '-')                # old planks between them
h.satir(119, 122, 12, '-')
h.zemin(134, 163, G - 1)                  # the big island (mid-boss)
havuz(164, 168)
h.satir(164, 168, 12, '-')

# --------------------------------------------------------------- C: lab ---
h.zemin(169, W - 1, G, '%')
h.blok(169, 210, 3, 6, '%')               # the lab's ceiling
h.kopru(178, 184, 12)
h.kopru(192, 198, 12)
h.blok(201, 202, 13, G - 1, '%')
h.duvar(169, 210, 7, G - 1, 'W')
h.duvar(169, 210, 7, 7, 't')
for xx in range(171, 210, 5):
    h.duvar(xx, xx + 1, 9, 11, 'v')
h.duvar(169, 210, G - 2, G - 2, 's')
h.kapi(186, G - 1)

# ---------------------------------------------------------- decoration ---
for xx, ch in [(5, 'a'), (11, 'g'), (20, 'h'), (27, 'b'), (41, 'a'), (48, 'c'), (55, 'g'), (66, 'h'),
               (73, 'e'), (82, 'a'), (88, 'b'), (99, 'd'), (116, 'd'), (125, 'e'), (138, 'h'),
               (160, 'g'), (172, 'u'), (189, 'l'), (205, 'u'), (213, 'l')]:
    h.koy(xx, ch)

# -------------------------------------------------------------- enemies ---
enemies = [
    (3, '*'),
    # A: forest
    (10, 'R'), (19, 'C'), (24, 'N'), (29, 'U', 8), (36, '8', 8), (42, 'C'), (46, 'R', 12), (52, 'B', 9),
    (58, 'R', 11), (61, '!'), (64, 'V'), (68, 'C'), (73, 'W', 8), (78, 'S', 12), (84, 'G'), (88, 'C'),
    # B: swamp
    (92, '!'), (99, 'Z'), (104, 'R', 11), (108, 'C'), (112, 'U', 7), (121, 'N', 11),
    (125, 'C'), (128, '0', 7), (136, '!'), (154, 'M'),
    # C: lab
    (166, 'R', 11), (171, '!'), (175, 'R'), (180, 'N', 11), (183, 'Z'), (188, 'L'), (191, 'Y', 9), (195, 'R', 11),
    (199, 'X'), (204, 'B'), (207, 'U', 9), (209, '6', 9), (212, '!'),
    (232, '@'),
]
for e in enemies:
    xx, ch = e[0], e[1]
    yy = e[2] if len(e) > 2 else None
    h.koy(xx, ch, yy)

header = """# ATEŞ HATTI - bölüm dosyası (rehber: levels/OKU_BENI.txt)
# 7. bölüm: uzun orman -> bataklık harabeleri -> gizli laboratuvar.
# Bataklık suyunda yüzülür; gaz bacaları (Z, Y) zehirli bulut çıkarır,
# bulutun altına yatarak geçilir. C: bataklık yaratıkları.
ad: BÖLÜM 7
alt_baslik: BATAKLIK ORMANI
tema: orman
muzik: bolum7
boss_muzik: patron07
asagi_kaydir: hayir
bolgeler: orman 0, bataklik 92, lab 168
hava: yaprak 0:92; yagmur 92:168
dusman: C = uzayli 0
dusman: Z = gaz_bacasi 0
dusman: X = gaz_bacasi 3
dusman: Y = orumcek_bot 0
dusman: M = ara_bataklik_yaratigi 0
dusman: @ = boss_biyo_cekirdek 0
"""
h.yaz('bolum7.txt', header)
