"""Level 4 ("Neon Şehir"), v1.9, theme "neon" (made from the "Cyberpunk City
2" pack the player added):

  A  Çatılar     - rooftops at night: jumps over the gaps between towers,
                   neon signs, roof tanks, robot cops, egg turrets, Reaperbots.
                   Mid-boss "Demir Komiser" on a wide roof (a catwalk above it)
  B  Kule        - up the face of the skyscraper on fire-escape catwalks and
                   hologram platforms; egg turrets, a laser turret, spider
                   robots on the wall, diving Reaperbots
  C  Zirve       - the terraces at the top, a hologram bridge, and the helipad
                   where the attack helicopter "Kara Akbaba" waits

Writes levels/bolum4.txt.

    python3 bolum4_tasarla.py
"""
import os

W, H = 250, 50
Z = [['.'] * W for _ in range(H)]
A = [['.'] * W for _ in range(H)]
G = 44            # street-level roofs (rows below are the towers' walls)
T = 10            # the top of the skyscraper


def put(x, y, ch, grid=Z):
    if 0 <= x < W and 0 <= y < H:
        grid[y][x] = ch


def row_of(x0, x1, y, ch, grid=Z):
    for x in range(x0, x1 + 1):
        put(x, y, ch, grid)


def block(x0, x1, y0, y1, ch, grid=Z):
    for y in range(y0, y1 + 1):
        row_of(x0, x1, y, ch, grid)


def tower(x0, x1, top, ch='#'):
    """A building: its roof at row `top`, walls down to the bottom."""
    block(x0, x1, top, H - 1, ch)


def hut(x0, x1, roof_row):
    """A stairwell hut on a roof (background wall) with a door."""
    for x in range(x0, x1 + 1):
        for y in range(roof_row - 4, roof_row):
            put(x, y, 'W' if (x - x0) % 4 else 'n', A)
        put(x, roof_row - 5, 't', A)
    mid = (x0 + x1) // 2
    for y in range(roof_row - 3, roof_row):
        put(mid, y, 'D', A)
        put(mid + 1, y, 'D', A)


def top_row(x, y0=0):
    for y in range(y0, H):
        if Z[y][x] in '#/\\%&-=~$+':
            return y
    return H


# ------------------------------------------------------- A: the rooftops ---
tower(0, 24, G)
tower(27, 44, G - 2)
tower(48, 62, G, '%')
row_of(63, 65, G - 1, '+')            # hologram step over the wide gap
tower(66, 74, G - 3)
tower(75, 101, G - 2)                 # the mid-boss roof
row_of(83, 92, G - 6, '=')            # catwalk over it
block(18, 19, G - 2, G - 1, '&')      # cargo crates
block(54, 55, G - 2, G - 1, '&')
hut(5, 11, G)
hut(33, 39, G - 2)

# --------------------------------------- B: up the face of the tower ---
# the climb: catwalks every 3 rows between column 103 and the tower's wall
# (columns 125-126); falling off the left side is a long drop
SH0, SH1 = 103, 124
tower(SH1 + 1, SH1 + 2, T + 1, '%')   # the tower's edge (climb past its top)
row_of(102, 106, G - 2, '=')          # first catwalk next to the roof
# v3.0 (retro review O2): every catwalk overlaps the next one by 2-3
# columns, so each step is a straight jump up instead of a full-height
# diagonal one, and only one of them flickers
steps = [(5, 107, 113), (8, 112, 118), (11, 108, 114), (14, 104, 110), (17, 108, 114),
         (20, 113, 119), (23, 109, 115), (26, 106, 112), (29, 111, 117), (32, 116, 122)]
for i, (dy, a, b) in enumerate(steps):
    ch = '+' if i == 4 else '='
    row_of(a, b, G - dy, ch)

# ------------------------------------------------------ C: the summit ---
tower(SH1 + 1, 160, T, '%')           # the top terraces
row_of(161, 165, T, '+')              # hologram bridge over the drop
tower(166, 191, T, '%')
tower(192, W - 1, T, '%')             # the helipad
row_of(170, 178, T - 4, '=')
hut(146, 152, T)
block(186, 187, T - 2, T - 1, '&')

# --------------------------------------------------------- back walls ---
# the tower's face behind the climb is the "kule" background

# ---------------------------------------------------------- decoration ---
deco = [(2, 'l'), (14, 'k'), (21, 'u'), (23, 'f'), (30, 'a'), (41, 'd'), (43, 'f'), (50, 'b'), (51, 'c'),
        (58, 'j'), (61, 'u'), (69, 'g'), (73, 'i'), (78, 'm'), (98, 'l'),
        (129, 'l'), (134, 'n'), (140, 'h'), (155, 'e'), (158, 'f'), (159, 'f'),
        (168, 'k'), (181, 'p'), (189, 'u'), (196, 'l'), (200, 'd'), (247, 'l')]
for xx, ch in deco:
    put(xx, top_row(xx, 2) - 1, ch)

# -------------------------------------------------------------- enemies ---
enemies = [
    (3, '*'),
    # A: rooftops
    (9, 'D'), (13, 'R'), (16, '1', G - 8), (22, 'R'), (26, 'U', G - 9), (31, 'J'), (36, 'D'), (40, 'N'),
    (46, 'S'), (52, 'E'), (57, 'R'), (60, 'B'), (64, 'R'), (68, 'V'), (70, '!'), (72, 'G'),
    (80, 'R'),
    # mid-boss
    (96, 'P'),
    # B: the climb, bottom to top
    (100, '!', G - 3), (110, 'E', G - 6), (119, 'Y', G - 13), (104, 'U', G - 14), (112, 'L', G - 12),
    (121, 'Y', G - 24), (114, 'U', G - 30), (108, '2', G - 31),
    (115, 'E', G - 30),
    # C: the summit
    (128, '!', T - 1), (133, 'R', T - 1), (138, 'E', T - 1), (144, 'D', T - 1), (150, 'S', T - 1),
    (156, 'B', T - 1), (163, 'U', T - 6), (169, 'R', T - 1), (174, 'N', T - 5), (179, 'E', T - 1),
    (183, 'L', T - 1), (185, '6', T - 7), (190, '!', T - 1),
    # Kara Akbaba
    (238, 'A', T - 1),
]
for e in enemies:
    xx, ch = e[0], e[1]
    yy = e[2] if len(e) > 2 else top_row(xx, 2) - 1
    put(xx, yy, ch)

header = """# ATEŞ HATTI - bölüm dosyası (rehber: levels/OKU_BENI.txt)
# 4. bölüm: gece çatılar -> gökdelenin cephesinde tırmanış -> tepedeki pist.
# Kamera oyuncuyu aşağı da izler; binalar arasındaki boşluklar öldürür.
ad: BÖLÜM 4
alt_baslik: NEON ŞEHİR
tema: neon
muzik: bolum4
boss_muzik: patron04
asagi_kaydir: evet
bolgeler: cati 0, kule 101, zirve 127
hava: yagmur simsek
kamera_dur: 101:128
"""
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, '..', '..', 'levels', 'bolum4.txt')
with open(out, 'w', encoding='utf-8') as f:
    f.write(header + '\n[ZEMIN]\n' + '\n'.join(''.join(r) for r in Z) + '\n\n[ARKA]\n' +
            '\n'.join(''.join(r) for r in A) + '\n')
print('yazıldı', out)
