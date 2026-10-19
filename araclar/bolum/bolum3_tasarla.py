"""Level 3 ("Proje Magma"), v1.7, after the player's design document
(araclar/tasarim/bolum3_proje_magma.txt), theme "magma":

  A  Kızıl Kanyon Girişi  - red canyon at sunset: slopes, trenches with
                            sandbags, barbed wire, black soldiers, a grenade
                            robot, the first laser turret; capsules Y and L
  B  Çelik İskele / Şaft   - into the enemy base: a vertical shaft over lava,
                            climbed on girder catwalks (and flickering ones
                            near the top); laser turrets fire across it,
                            spider robots crawl on the back wall, Reaperbots
                            dive. At the top: mid-boss "Ağır Muhafız"
  C  Reaktör / Magma       - down into the reactor: steps over lava, living
                            tissue walls, flickering platforms, and the arena
                            of GİGA-DRAKE at the far right (floor deck,
                            catwalk above it, lava pool in front of the wall)

Writes levels/bolum3.txt.

    python3 bolum3_tasarla.py
"""
import os

W, H = 253, 50
Z = [['.'] * W for _ in range(H)]
A = [['.'] * W for _ in range(H)]
G = 46            # canyon / reactor floor row (4 rows of ground below)


def put(x, y, ch, grid=Z):
    if 0 <= x < W and 0 <= y < H:
        grid[y][x] = ch


def ground(x0, x1, top, ch='#', bottom=H):
    for x in range(x0, x1 + 1):
        for y in range(top, bottom):
            put(x, y, ch)


def row_of(x0, x1, y, ch, grid=Z):
    for x in range(x0, x1 + 1):
        put(x, y, ch, grid)


def block(x0, x1, y0, y1, ch, grid=Z):
    for y in range(y0, y1 + 1):
        row_of(x0, x1, y, ch, grid)


def rise(x, g, k):
    """Slope up from floor row g by k rows, starting right of column x."""
    for m in range(1, 2 * k + 1):
        row = g - m // 2
        put(x + m, row, '/')
        for y in range(row + 1, H):
            put(x + m, y, '#')
    return x + 2 * k + 1, g - k


def fall(x, g, k):
    """Slope down from floor row g by k rows, starting at column x."""
    for m in range(0, 2 * k):
        row = g + (m + 1) // 2
        put(x + m, row, '\\')
        for y in range(row + 1, H):
            put(x + m, y, '#')
    return x + 2 * k, g + k


def lava(x0, x1, top):
    for x in range(x0, x1 + 1):
        put(x, top, '^')
        for y in range(top + 1, H):
            put(x, y, ';')


def top_row(x, y0=0):
    for y in range(y0, H):
        if Z[y][x] in '#/\\%&-=~$+':
            return y
    return H


# ---------------------------------------------------- A: red canyon ---
ground(0, 22, G)
x, g = rise(22, G, 2)                 # up to row 42
ground(x, 40, g)
block(30, 31, g - 2, g - 1, '&')      # ammo crates
x, g = fall(41, g, 2)                 # back down to 44
ground(x, 58, g)
# a pit (falls to the bottom of the level)
for xx in range(52, 55):
    for y in range(G, H):
        put(xx, y, '.')
row_of(52, 54, G - 3, '-')            # rock ledge over the pit
x, g = rise(58, G, 3)                 # up to the mesa top, row 41
ground(x, 78, g)
row_of(67, 71, g - 4, '-')            # a ledge with a sniper
x, g = fall(79, g, 3)
ground(x, 99, g)                      # base entrance floor, row 44

# ------------------------------------------- B: the base and its shaft ---
# outer wall of the base with the door, the shaft walls (columns 98-99 and
# 124-125), lava at the bottom of the shaft. The climb: catwalks every 3
# rows from G-3 up to G-33, the exit floor at T = G-35.
SH0, SH1 = 100, 123
T = G - 35
block(96, 99, T - 3, G - 4, '%')      # base front wall above the door
block(96, SH1 + 2, T - 5, T - 4, '%')    # roof of the base
ground(100, 103, G, '%')              # landing inside, over the lava
lava(104, SH1, G + 1)
block(SH1 + 1, SH1 + 2, T, H - 1, '%')   # right wall, open above the exit floor
# (rows above G, first and last column); a jump reaches 3 rows up and about
# 2 cells across, the gaps between steps stay within that
steps = [(3, 104, 110), (6, 112, 118), (9, 105, 111), (12, 114, 121), (15, 106, 112),
         (18, 115, 121), (21, 107, 112), (24, 113, 119), (27, 105, 111), (30, 110, 115),
         (33, 104, 109)]
for i, (dy, a, b) in enumerate(steps):
    ch = '+' if i in (7, 9) else '='
    row_of(a, b, G - dy, ch)
row_of(110, SH1 + 2, T, '%')          # exit floor (climb past its left end)
ground(SH1 + 3, 160, T, '%', T + 3)   # corridor and the mid-boss arena

# ------------------------------------------------ C: down into the reactor ---
# steps down to the right, lava below everything
lava(161, 252, G + 1)
for i, (a, b) in enumerate([(161, 166), (168, 172), (174, 179), (181, 185), (186, 191),
                            (193, 197), (199, 204), (206, 211)]):
    y = T + 4 + i * 4
    block(a, b, y, y + 2, '$')
# flickering platforms over the lava, then the floor of the reactor
row_of(213, 215, G - 1, '+')
row_of(218, 220, G - 2, '+')
ground(222, 240, G, '%', G + 2)
lava(222, 240, G + 2)
# GİGA-DRAKE arena: floor deck 222-240, lava pool 241-243, wall from 244
lava(241, 243, G)
ground(244, 252, G, '%')
row_of(227, 235, G - 3, '=')          # catwalk over the floor
block(176, 221, 0, 1, '$')            # flesh ceiling over the descent

# --------------------------------------------------------- back walls ---
# the shaft shows the base's inner wall (background "saft"); the doorway
# and the corridor at the top get walls of their own
for yy in range(G - 3, G + 1):
    for xx in (96, 97, 98, 99):
        put(xx, yy, 'W', A)
for xx in range(SH1 + 3, 161):
    for yy in range(T - 7, T):
        put(xx, yy, 'W' if xx % 9 else 'n', A)
    put(xx, T - 7, 't', A)

# ---------------------------------------------------------- decoration ---
deco = [(2, 'b'), (6, 'f'), (7, 'f'), (11, 's'), (16, 'c'), (20, 'u'), (27, 'e'), (35, 'm'), (38, 'f'),
        (39, 'f'), (45, 'b'), (49, 'v'), (57, 'i'), (63, 'y'), (66, 't'), (74, 'j'), (76, 'b'),
        (86, 'f'), (87, 'f'), (88, 'f'), (91, 'u'), (92, 'u'), (94, 'l'),
        (130, 'l'), (138, 'u'), (139, 'u'), (154, 'l')]
for xx, ch in deco:
    put(xx, top_row(xx, 2) - 1, ch)
put(226, G - 1, 'l')
put(238, G - 1, 'u')

# -------------------------------------------------------------- enemies ---
# (column, character, row or None = on the ground below row 2)
enemies = [
    (3, '*'),
    # A: canyon
    (10, 'R'), (15, '2', G - 8), (19, 'R'), (25, 'S'), (29, 'J'), (33, 'B'), (37, 'R'), (44, 'N'),
    (48, 'R'), (50, '!'), (56, 'L'), (62, 'R'), (64, 'S'), (69, 'V', G - 8), (73, 'G'), (77, '3', G - 12),
    (83, 'R'), (85, 'B'), (90, 'U', G - 9), (93, '!'),
    # B: the shaft, bottom to top
    (101, 'R', G - 1), (108, 'L', G - 4), (117, 'Y', G - 15), (119, 'L', G - 13), (110, 'U', G - 18),
    (106, 'Y', G - 20), (107, 'L', G - 16), (108, 'L', G - 22), (118, 'W', G - 28), (120, 'Y', G - 32),
    (110, '1', G - 29), (112, 'Y', T - 2), (120, '!', T - 1),
    # mid-boss arena
    (132, 'R', T - 1), (150, 'Q', T - 1),
    # C: down into the reactor
    (158, '!', T - 1), (164, 'R', T + 3), (171, 'Y', T + 2), (176, 'N', T + 11), (183, 'W', T + 10),
    (188, 'L', T + 19), (195, 'R', T + 23), (197, '5', T + 14), (201, 'Y', T + 20), (208, 'N', T + 31),
    (211, '!', T + 31), (215, 'U', G - 10),
    # GİGA-DRAKE
    (244, 'Z', G - 1),
]
for e in enemies:
    xx, ch = e[0], e[1]
    yy = e[2] if len(e) > 2 else top_row(xx, 2) - 1
    put(xx, yy, ch)

header = """# ATEŞ HATTI - bölüm dosyası (rehber: levels/OKU_BENI.txt)
# 3. bölüm: kızıl kanyon -> üssün dikey şaftı -> lavlı reaktör.
# Kamera oyuncuyu aşağı da izler; çukurlar ve lav öldürür.
ad: BÖLÜM 3
alt_baslik: PROJE MAGMA
tema: magma
muzik: bolum3
boss_muzik: boss3
asagi_kaydir: evet
bolgeler: kanyon 0, saft 96, reaktor 158
kamera_dur: 98:126
"""
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, '..', '..', 'levels', 'bolum3.txt')
with open(out, 'w', encoding='utf-8') as f:
    f.write(header + '\n[ZEMIN]\n' + '\n'.join(''.join(r) for r in Z) + '\n\n[ARKA]\n' +
            '\n'.join(''.join(r) for r in A) + '\n')
print('yazıldı', out)
