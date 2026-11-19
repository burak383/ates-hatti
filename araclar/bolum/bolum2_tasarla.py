"""Level 2 ("Demir Fabrika"), v1.2: inside a steel works (theme "fabrika").
Loading dock -> toxic coolant pool crossed on hanging platforms -> a zigzag
climb up catwalks -> upper floor with pits and containers -> the assembly
hall where the mid-boss "Tırpan" (v1.3) waits -> ramp up to the furnace hall
where the walker boss "Çelik Dev" drops in.
Writes levels/bolum2.txt.

    python3 bolum2_tasarla.py
"""
import os

W, H = 193, 34
S = 28          # v1.3: columns added for the assembly hall (mid-boss arena)
Z = [['.'] * W for _ in range(H)]
A = [['.'] * W for _ in range(H)]


def put(x, y, ch, grid=Z):
    if 0 <= x < W and 0 <= y < H:
        grid[y][x] = ch


def ground(x0, x1, top, ch='#'):
    for x in range(x0, x1 + 1):
        for y in range(top, H):
            put(x, y, ch)


def clear(x0, x1, y0=0, y1=H - 1):
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            put(x, y, '.')


def rise(x, g, k):
    for m in range(1, 2 * k + 1):
        row = g - m // 2
        put(x + m, row, '/')
        for y in range(row + 1, H):
            put(x + m, y, '#')
    return x + 2 * k + 1, g - k


def row_of(x0, x1, y, ch):
    for x in range(x0, x1 + 1):
        put(x, y, ch)


def block(x0, x1, y0, y1, ch):
    for y in range(y0, y1 + 1):
        row_of(x0, x1, y, ch)


def floor_row(x):
    for y in range(H):
        if Z[y][x] in '#%~w/\\':
            return y
    return H


def top_row(x):
    for y in range(H):
        if Z[y][x] in '#/\\%&-=~':
            return y
    return H


# ------------------------------------------------------------- terrain ---
G = 30
# A: loading dock
ground(0, 27, G)
block(10, 11, G - 2, G - 1, '&')
block(16, 17, G - 2, G - 1, '&')
block(18, 19, G - 4, G - 1, '&')
# B: acid pool (v1.9.2: falling in burns, header "su: asit") crossed on
#    hanging platforms and a catwalk
for x in range(28, 57):
    put(x, G + 1, '~')
    for y in range(G + 2, H):
        put(x, y, 'w')
# v1.9.2: the platforms hang one row above the floor (two rows above the
# acid) with short gaps: from row G-2 with 3-tile gaps a jump only worked
# off the very edge, and a miss now burns
row_of(29, 33, G - 1, '-')
row_of(36, 39, G - 1, '-')
row_of(42, 44, G - 1, '-')
row_of(46, 51, G - 4, '=')
row_of(53, 56, G - 1, '-')             # last step, up to the far floor
# C: the climb: zigzag catwalks up to the upper floor (row 18)
ground(57, 84, G)
row_of(62, 68, 27, '=')
row_of(65, 71, 24, '=')
row_of(62, 68, 21, '=')
row_of(64, 77, 18, '=')
U = 18
ground(78, 118 + S, U)
# D: upper floor with pits and containers
clear(92, 93, U, H - 1)
clear(101, 103, U, H - 1)
row_of(100, 104, U - 2, '-')
block(96, 97, U - 2, U - 1, '&')
block(112, 113, U - 2, U - 1, '&')
# D2: assembly hall 119..146, flat: mid-boss "Tırpan"
# E: ramp up to the furnace hall (row 15)
x, g = rise(118 + S, U, 3)             # 147..152, flat from 153 at row 15
ground(x, 134 + S, g)
# F: boss arena, heavy deck
ground(135 + S, W - 1, g, '%')

# ------------------------------------------------------------ background --
for xx in range(W):
    fl = floor_row(xx)
    if fl >= H:
        continue
    top = max(0, fl - 7) if xx < 135 + S else 1
    put(xx, top, 't', A)
    for yy in range(top + 1, fl):
        put(xx, yy, 'W', A)
    if xx % 9 in (3, 4) and fl - 4 > top:
        put(xx, fl - 4, 'n', A)
        put(xx, fl - 5, 'n', A)
    if xx % 13 == 6 and fl - 2 > top:
        put(xx, fl - 2, 'v', A)
    if xx % 11 == 0 and top + 2 < fl:
        put(xx, top + 2, 'p', A)
for xx in range(135 + S, W):
    for yy in (4, 5):
        if xx % 8 in (2, 3, 4):
            put(xx, yy, 'n', A)
    put(xx, 9, 's', A)
for dx, fl in ((88, U), (108, U), (124, U), (140, U), (140 + S, 15)):
    for yy in range(fl - 3, fl):
        put(dx, yy, 'D', A)
        put(dx + 1, yy, 'D', A)

# ---------------------------------------------------------- decoration ---
for xx, ch in [(3, 'b'), (6, 'c'), (12, 'l'), (14, 'o'), (23, 'u'), (24, 'u'), (26, 'i'),
               (58, 'f'), (59, 'f'), (79, 'l'), (84, 'c'), (90, 'u'), (95, 'b'), (99, 'o'),
               (106, 'l'), (110, 'i'), (116, 'c'), (121, 'l'), (132, 'u'), (133, 'u'), (145, 'l'),
               (126 + S, 'y'), (130 + S, 'l'), (137 + S, 'l'),
               (150 + S, 'u'), (151 + S, 'u'), (162 + S, 'l')]:
    put(xx, top_row(xx) - 1, ch)

# -------------------------------------------------------------- enemies ---
enemies = [
    (3, '*'),
    # A: dock
    (8, 'R'), (14, 'R'), (19, 'N'), (22, 'U', 20), (25, 'R'),
    # B: pool
    (31, 'J'), (34, '2', 18), (37, 'R'), (40, 'U', 19), (48, 'V'), (52, 'W', 18),
    (58, '!'),
    # C: climb
    (60, 'T'), (64, '3', 12), (66, 'U', 14), (70, 'R'), (75, 'N'), (82, 'G'),
    (80, '!'),
    # D: upper floor
    (88, 'D'), (95, '1', 9), (97, 'N'), (106, 'B'), (108, 'D'), (112, 'W', 9), (115, 'R'),
    (117, '!'),
    # D2: assembly hall
    (140, 'O'),
    # E: ramp
    (121 + S, 'R'), (128 + S, 'T'), (131 + S, 'R'),
    (133 + S, '!'),
    # F: boss
    (157 + S, 'M'),
]
for e in enemies:
    xx, ch = e[0], e[1]
    yy = e[2] if len(e) > 2 else top_row(xx) - 1
    put(xx, yy, ch)

header = """# ATEŞ HATTI - bölüm dosyası (rehber: levels/OKU_BENI.txt)
# Bu bölümde kamera oyuncuyu aşağı da izler (asagi_kaydir: evet); çukurlar
# bölümün dibine kadar açık olduğu için yine öldürür.
ad: BÖLÜM 2
alt_baslik: DEMİR FABRİKA
tema: fabrika
muzik: bolum2
boss_muzik: patron02
asagi_kaydir: evet
# v1.9.2: fabrikanın yeşil sıvısı asit: düşen yanar (lav gibi)
su: asit
"""
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, '..', '..', 'levels', 'bolum2.txt')
with open(out, 'w', encoding='utf-8') as f:
    f.write(header + '\n[ZEMIN]\n' + '\n'.join(''.join(r) for r in Z) + '\n\n[ARKA]\n' +
            '\n'.join(''.join(r) for r in A) + '\n')
print('yazıldı', out)
