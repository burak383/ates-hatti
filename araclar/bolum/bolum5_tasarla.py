"""Level 5 ("Buzul Üssü"), v2.0, theme "buzul":

  A  Kar       - the snowy pass under the aurora: slippery ice patches, a
                 frozen pond with ice floes, an overhang full of icicles
                 (they drop when you pass under), an ice bridge over a gorge
  B  Üs        - inside the base: icy floors, icicles under the pipes, a
                 climb up the catwalks to the upper deck; the mid-boss
                 "Kar Mekaniği" in the open courtyard
  C  Pist      - the runway: ice stepping stones over a crevasse, the
                 hangars, and the boss "Buzul Tankı" at the end

Writes levels/bolum5.txt.

    python3 bolum5_tasarla.py
"""
from tasarim import Harita

W, H = 262, 22
G = 19            # the pass and the base's lower floor
G2 = 13           # the base's upper deck, the courtyard and the runway
h = Harita(W, H)

# ------------------------------------------------------------ A: the pass ---
h.zemin(0, 44, G)
h.satir(19, 24, G, '_')                   # ice patch
h.bosalt(30, 38, G, H - 1)                # the frozen pond
h.satir(30, 38, G, '~')
h.blok(30, 38, G + 1, H - 1, 'w')
h.satir(32, 33, G - 1, '_')               # ice floes
h.satir(35, 36, G - 1, '_')
x = h.rampa_yukari(45, G, 15)
h.zemin(x, 70, 15)
h.blok(56, 66, 9, 10, '#')                # the overhang (icicles below it)
h.satir(60, 63, 15, '_')
x = h.rampa_asagi(71, 15, G)
h.zemin(x, 84, G)
h.satir(85, 92, G - 2, '=')               # ice bridge over the gorge
h.zemin(93, 118, G, '#')

# ------------------------------------------------------------ B: the base ---
h.zemin(100, 118, G, '%')
h.satir(106, 112, G, '_')                 # frozen leak
h.blok(100, 142, 5, 8, '%')               # the ceiling
h.kopru(113, 117, 16)                     # catwalk up to the upper deck
h.zemin(119, 172, G2, '%')
h.satir(150, 154, G2, '_')
# back walls: lower hall, upper deck
h.duvar(100, 118, 9, G - 1, 'W')
for xx in range(102, 118, 5):
    h.duvar(xx, xx, 11, 12, 'n')
h.duvar(100, 118, 9, 9, 't')
h.duvar(104, 105, 14, 15, 'v')
h.duvar(119, 142, 9, G2 - 1, 'W')
h.duvar(119, 142, 9, 9, 't')
for xx in range(121, 141, 6):
    h.duvar(xx, xx, 10, 11, 'p')
h.kapi(98, G - 1)
h.kapi(135, G2 - 1)

# ---------------------------------------------------------- C: the runway ---
h.zemin(173, 191, G2, '#')
h.satir(180, 184, G2, '_')
h.bosalt(192, 199, G2, H - 1)             # crevasse with ice stepping stones
h.satir(193, 194, G2 - 1, '_')
h.satir(197, 198, G2 - 1, '_')
h.zemin(200, W - 1, G2, '%')
h.sandik(208, G2 - 2)
h.duvar(218, 226, 8, G2 - 1, 'W')         # a hangar's wall
h.duvar(218, 226, 8, 8, 't')
h.kapi(221, G2 - 1)

# ---------------------------------------------------------- decoration ---
for xx, ch in [(6, 'k'), (11, 'n'), (15, 'k'), (27, 'k'), (42, 'n'), (54, 'k'), (68, 'k'),
               (80, 'n'), (89, 'f'), (95, 'l'), (102, 'u'), (124, 'u'), (147, 'l'),
               (170, 'l'), (176, 'k'), (186, 'n'), (203, 'l'), (213, 'u'), (232, 'l'), (246, 'l')]:
    h.koy(xx, ch)

# -------------------------------------------------------------- enemies ---
enemies = [
    (3, '*'),
    # A: the pass
    (12, 'R'), (22, 'R'), (28, 'U', G - 6), (35, '1', G - 6), (41, 'N'), (52, 'J'),
    (57, 'I', 11), (60, 'I', 11), (63, 'I', 11), (66, 'I', 11), (64, 'B'), (69, 'V'),
    (76, 'S'), (82, 'G'), (88, 'W', G - 8), (91, 'R'), (95, '!'), (99, 'D'),
    # B: the base
    (104, 'R'), (108, 'T'), (110, 'I', 9), (115, 'I', 9), (116, 'Y', 12), (122, 'R'),
    (128, 'L'), (132, 'J'), (136, 'D'), (139, '8', 10), (141, '!'),
    (166, 'M'),
    # C: the runway
    (176, '!'), (179, 'R'), (183, 'B'), (186, '2', 7), (189, 'N'), (196, 'U', 7),
    (204, 'R'), (206, '!'), (211, 'L'), (215, 'G'), (219, 'R'), (222, 'D'), (227, 'W', 7),
    (231, '6', 7), (236, 'V'),
    (255, '@'),
]
for e in enemies:
    xx, ch = e[0], e[1]
    yy = e[2] if len(e) > 2 else None
    h.koy(xx, ch, yy)

header = """# ATEŞ HATTI - bölüm dosyası (rehber: levels/OKU_BENI.txt)
# 5. bölüm: karlı geçit -> buz üssünün içi -> pist. Buz (_) kaygandır;
# saçak altındaki buz sarkıtları (I) altından geçerken düşer.
ad: BÖLÜM 5
alt_baslik: BUZUL ÜSSÜ
tema: buzul
muzik: bolum5
boss_muzik: patron05
asagi_kaydir: evet
bolgeler: kar 0, us 99, pist 142
hava: kar 0:100 140:262; tipi 18:44 64:96 162:190 204:238
dusman: I = dusen 0
dusman: M = ara_kar_mekanigi 0
dusman: @ = boss_buzul_tanki 0
"""
h.yaz('bolum5.txt', header)
