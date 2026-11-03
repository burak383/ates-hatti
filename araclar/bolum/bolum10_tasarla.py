"""Level 10 ("Makine Çekirdeği"), v2.0, theme "cekirdek" - the last level:

  A  İniş      - down under the border outpost: the fortress under a red sky,
                 pits of molten core energy (^), electric floors (X, Q) that
                 crackle and then arc - be off them or in the air
  B  Koridor   - the machine's ribcage: steel decks, laser turrets, spiders,
                 more electric floors; the mid-boss "Son Muhafız"
  C  Çekirdek  - the pulsing heart: platforms over the molten core, and at
                 the very end the machine mind, "Demir Zihin"

Writes levels/bolum10.txt.

    python3 bolum10_tasarla.py
"""
from tasarim import Harita

W, H = 252, 20
G = 16
h = Harita(W, H)


def lav(x0, x1, y=G):
    h.bosalt(x0, x1, y, H - 1)
    h.satir(x0, x1, y, '^')
    h.blok(x0, x1, y + 1, H - 1, ';')


# ----------------------------------------------------------- A: descent ---
h.zemin(0, 82, G)
lav(22, 27)
h.kopru(21, 28, 13)
x = h.rampa_yukari(36, G, 13)
h.zemin(x, 50, 13)
x = h.rampa_asagi(51, 13, G)
lav(62, 69)
h.kopru(61, 70, 13)

# --------------------------------------------------------- B: corridor ---
h.zemin(83, 162, G, '%')
h.blok(83, 128, 3, 6, '%')
lav(100, 104)
h.kopru(99, 105, 13)
h.kopru(112, 118, 12)
h.blok(122, 123, 13, G - 1, '%')
h.duvar(83, 128, 7, G - 1, 'W')
h.duvar(83, 128, 7, 7, 't')
for xx in range(85, 128, 6):
    h.duvar(xx, xx, 8, G - 1, 'p')
h.kapi(126, G - 1)

# ------------------------------------------------------------- C: core ---
h.zemin(163, W - 1, G, '%')
lav(170, 176)
h.kopru(169, 177, 13)
lav(186, 194)
h.satir(187, 188, 13, '-')
h.satir(191, 192, 13, '-')
h.kopru(200, 206, 12)
lav(208, 213)
h.kopru(207, 214, 13)

# -------------------------------------------------------------- enemies ---
enemies = [
    (3, '*'),
    # A
    (9, 'R'), (14, 'X'), (19, 'U', 8), (24, 'R', 12), (31, 'N'), (34, '8', 8), (40, 'R', 12),
    (44, 'B', 12), (48, 'J', 12), (55, 'Q'), (60, 'S'), (66, 'W', 8), (73, '!'), (76, 'G'), (80, 'R'),
    # B
    (86, 'R'), (90, 'X'), (95, 'L'), (102, 'N', 12), (108, 'Q'), (114, 'R', 11), (117, 'Y', 9),
    (120, 'V'), (125, '9', 9), (130, '!'), (154, 'M'),
    # C
    (165, '!'), (168, 'R'), (173, 'R', 12), (179, 'X'), (183, 'U', 7), (190, 'W', 7), (196, 'L'),
    (199, 'N'), (203, 'R', 11), (211, 'R', 12), (216, '6', 8), (218, '!'),
    (243, '@'),
]
for e in enemies:
    xx, ch = e[0], e[1]
    yy = e[2] if len(e) > 2 else None
    h.koy(xx, ch, yy)

header = """# ATEŞ HATTI - bölüm dosyası (rehber: levels/OKU_BENI.txt)
# 10. bölüm (son): sınır karakolunun altındaki makine çekirdeği.
# Kızıl enerji (^) öldürür; elektrikli zeminler (X, Q) önce yanıp söner,
# sonra şimşek çakar - o anda üstünde olma.
ad: BÖLÜM 10
alt_baslik: MAKİNE ÇEKİRDEĞİ
tema: cekirdek
muzik: bolum10
boss_muzik: boss_son
asagi_kaydir: hayir
bolgeler: inis 0, koridor 83, cekirdek 163
hava: kivilcim 160:252
dusman: X = elektrik_zemin 4
dusman: Q = elektrik_zemin 38
dusman: M = ara_son_muhafiz 0
dusman: @ = boss_demir_zihin 0
"""
h.yaz('bolum10.txt', header)
