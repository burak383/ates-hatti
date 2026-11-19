"""Level 8 ("Nehir Geçidi"), v5.3, theme "orman": the boat level.

The players ride a patrol boat down a jungle river (the boat sails by itself,
see "tekne" in levels/OKU_BENI.txt). The river has no tiles: the water is
drawn by the game (oyun/dunya/nehir.gd) and falling in puts you back on the
boat for a heart. Over the river: lookout huts on bamboo stilts (K, on the
"=" row 8) with soldiers, low trunks to jump (L), hanging vines to lie under
(Y), floating mines (O) and drums (Q) to shoot before the boat hits them,
the enemy's gunboats (X comes at you, Z keeps ahead and fires), fish that
leap out of the water (C), drones and weapon capsules.

  A  Akıntı      calm start, the first trunk, vines and mines (0-64)
  B  Gözcüler    lookout huts and gunboats (64-132)
  C  Çağlayan    rapids: the boat speeds up (132-200)
  D  Köprü       an old rope bridge full of soldiers (200-258)
  E  Şelale      the boat docks at a rocky landing (262); General Demirtaş's
                 armoured hovercraft waits over the waterfall (boss)

Writes levels/bolum8.txt.

    python3 bolum8_tasarla.py
"""
from tasarim import Harita

W, H = 288, 15
h = Harita(W, H)
GUVERTE = 12         # the boat's deck = ground row 12 (the landing)
SU = 12              # markers of things in the water
ISKELE = 8           # the huts' floors ("=" row)


def kulube(x):
    """A lookout hut: its floor (5 cells of "=") at row 8, marker above."""
    h.kopru(x, x + 4, ISKELE)
    h.put(x, ISKELE - 1, 'K')


def kopru(x0, x1, y=6):
    """The old rope bridge over the river (section D)."""
    h.kopru(x0, x1, y)


# ------------------------------------------------------------ the land ---
# the rocky landing at the end, where the boat docks; the river goes on to
# the waterfall right of it (the boss floats there)
h.zemin(262, 271, GUVERTE)
for x in range(262, 272):
    if x % 3 == 0:
        h.koy(x, 'o')
h.koy(264, 'a')
h.koy(269, 'g')
# rocks at the foot of the waterfall (they also set the level's width:
# the level is as wide as its tiles reach)
h.blok(285, W - 1, 13, H - 1, '#')

# huts
for x in (26, 70, 84, 110, 152, 176, 236):
    kulube(x)
kopru(206, 226)

# --------------------------------------------------------------- things ---
T = []          # (column, char, row)


def ekle(x, ch, y):
    T.append((x, ch, y))


ekle(6, '*', GUVERTE - 1)
# A  Akıntı
ekle(18, 'L', GUVERTE - 1)
ekle(24, '2', 5)
ekle(28, 'N', ISKELE - 1)
ekle(36, 'O', SU)
ekle(42, 'Y', GUVERTE - 1)
ekle(48, 'C', SU)
ekle(54, 'O', SU)
ekle(56, 'Q', SU)
ekle(62, 'L', GUVERTE - 1)
# B  Gözcüler
ekle(66, 'X', SU)
ekle(72, 'R', ISKELE - 1)
ekle(74, 'V', ISKELE - 1)
ekle(78, '!', ISKELE - 1)
ekle(86, 'N', ISKELE - 1)
ekle(88, 'G', ISKELE - 1)
ekle(92, 'Y', GUVERTE - 1)
ekle(98, 'U', 4)
ekle(100, 'Q', SU)
ekle(103, 'O', SU)
ekle(106, 'Z', SU)
ekle(112, 'T', ISKELE - 1)
ekle(114, 'R', ISKELE - 1)
ekle(118, 'L', GUVERTE - 1)
ekle(124, 'C', SU)
ekle(126, '1', 5)
ekle(128, 'C', SU)
# C  Çağlayan (rapids)
ekle(136, 'Y', GUVERTE - 1)
ekle(142, 'O', SU)
ekle(145, 'L', GUVERTE - 1)
ekle(150, 'X', SU)
ekle(154, 'V', ISKELE - 1)
ekle(156, '!', ISKELE - 1)
ekle(160, 'W', 4)
ekle(164, 'Y', GUVERTE - 1)
ekle(168, 'Q', SU)
ekle(170, 'C', SU)
ekle(172, 'L', GUVERTE - 1)
ekle(178, 'N', ISKELE - 1)
ekle(180, 'G', ISKELE - 1)
ekle(186, 'O', SU)
ekle(188, 'O', SU)
ekle(192, 'Z', SU)
ekle(196, 'Y', GUVERTE - 1)
# D  Köprü
ekle(204, '8', 4)
ekle(208, 'R', 5)
ekle(212, 'G', 5)
ekle(216, 'N', 5)
ekle(220, 'G', 5)
ekle(224, 'V', 5)
ekle(214, 'L', GUVERTE - 1)
ekle(222, 'C', SU)
ekle(230, 'X', SU)
ekle(238, 'R', ISKELE - 1)
ekle(240, '!', ISKELE - 1)
ekle(244, 'Q', SU)
ekle(246, 'O', SU)
ekle(250, 'Y', GUVERTE - 1)
ekle(254, '6', 5)
# E  Şelale: the boss over the water right of the landing
ekle(279, '@', SU)

for xx, ch, yy in T:
    h.put(xx, yy, ch)

header = """# ATEŞ HATTI - bölüm dosyası (rehber: levels/OKU_BENI.txt)
# 8. bölüm: orman nehrinde tekneyle şelaleye kadar. Tekne kendi gider;
# L kütüğün üstünden zıpla, Y sarmaşığın altına yat, O mayın / Q varili
# tekne çarpmadan vur, X / Z düşman botları, C sıçrayan balık.
ad: BÖLÜM 8
alt_baslik: NEHİR GEÇİDİ
tema: orman
muzik: bolum1
boss_muzik: patron08
asagi_kaydir: hayir
bolgeler: orman 0, bataklik 400, lab 420
hava: yaprak
tekne: 40 132:56 200:42 dur:262 selale:283 guverte:12
dusman: K = kulube 0
dusman: L = kutuk 0
dusman: Y = dal 0
dusman: O = nehir_mayini 0
dusman: Q = nehir_mayini 1
dusman: X = dusman_botu 0
dusman: Z = dusman_botu 1
dusman: C = yaratik 6
dusman: @ = boss_hucumbotu 0
dusman: 1 = flying_capsule 10
"""
h.yaz('bolum8.txt', header)
