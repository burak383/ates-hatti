"""Level 10 ("Yörünge İstasyonu"), v2.0, theme "uzay":

  A  İç        - the station's bulkhead corridors: laser turrets, spider
                 robots on the walls, the orange-suited marines
  B  Dış       - out through the airlock onto the hull: floating hull plates
                 over open space, weak gravity ("yercekimi: 0.55" - long, high
                 jumps), red fighters; the mid-boss "Savaş Gemisi" over the
                 big hull plate
  C  Çekirdek  - back inside to the core corridor and the station's great
                 gun, the boss "Yörünge Lazeri"

Writes levels/bolum10.txt.

    python3 bolum10_tasarla.py
"""
from tasarim import Harita

W, H = 252, 20
G = 16
h = Harita(W, H)

# ------------------------------------------------------------ A: inside ---
h.zemin(0, 79, G, '%')
h.blok(0, 79, 2, 5, '%')                  # ceiling
h.kopru(14, 20, 12)
h.kopru(36, 44, 12)
h.blok(52, 54, 14, G - 1, '%')           # a steel block, 2 rows high
h.kopru(62, 68, 12)
# (no back wall: the bulkhead corridor behind is the background)
h.kapi(76, G - 1)                          # the airlock

# ----------------------------------------------------- B: on the hull ---
mods = [(80, 92, G), (97, 108, 14), (113, 122, 12), (127, 136, 15), (140, 172, G)]
for a, b, u in mods:
    h.blok(a, b, u, u + 1, '%')            # floating hull plates (2 rows thick)

# ------------------------------------------------------- C: the core ---
h.zemin(176, W - 1, G, '%')
h.blok(176, 220, 2, 5, '%')
h.kopru(186, 192, 12)
h.kopru(204, 210, 12)
for xx in range(180, 220, 9):
    h.duvar(xx, xx, 6, G - 1, 'p')
h.kapi(176, G - 1)

# -------------------------------------------------------------- enemies ---
enemies = [
    (3, '*'),
    (9, 'R'), (16, 'N', 11), (22, 'L'), (27, 'R'), (31, 'Y', 9), (38, 'R', 11), (42, '9', 9),
    (47, 'J'), (53, 'T', 13), (58, 'B'), (61, '!'), (65, 'V', 11), (70, 'L'), (74, 'S'),
    (82, '!'), (88, 'R'), (95, 'U', 8), (104, 'N'), (110, 'W', 6), (118, 'R'), (124, '0', 7),
    (132, 'V'), (138, 'U', 8), (143, '!'), (164, 'M'),
    (179, '!'), (183, 'R'), (189, 'N', 11), (195, 'L'), (199, 'Y', 9), (203, 'J'), (207, 'R', 11),
    (212, 'B'), (216, 'W', 8), (219, '6', 8), (222, '!'),
    (244, '@'),
]
for e in enemies:
    xx, ch = e[0], e[1]
    yy = e[2] if len(e) > 2 else None
    h.koy(xx, ch, yy)

header = """# ATEŞ HATTI - bölüm dosyası (rehber: levels/OKU_BENI.txt)
# 10. bölüm: istasyonun içi -> gövdenin dışı (zayıf yerçekimi, uzun
# zıplayışlar; plakaların arası boşluk) -> çekirdek koridoru.
ad: BÖLÜM 10
alt_baslik: YÖRÜNGE İSTASYONU
tema: uzay
muzik: bolum9
boss_muzik: patron10
asagi_kaydir: evet
bolgeler: ic 0, dis 80, cekirdek 175
yercekimi: 0.55 80:175
dusman: M = ara_savas_gemisi 0
dusman: @ = boss_yorunge_lazeri 0
"""
h.yaz('bolum10.txt', header)
