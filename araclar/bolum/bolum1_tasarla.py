"""Draws level 1 ("Sınır Karakolu") with small helpers and writes it as the
level text file levels/bolum1.txt (which is what the game and the level
tool read; edit that file directly from now on if you like).

    python3 bolum1_tasarla.py
"""
import os

W, H = 200, 36
Z = [['.'] * W for _ in range(H)]
A = [['.'] * W for _ in range(H)]


def put(x, y, ch, grid=Z):
    if 0 <= x < W and 0 <= y < H:
        grid[y][x] = ch


def ground(x0, x1, top, ch='#'):
    """Solid columns x0..x1 from row `top` to the bottom."""
    for x in range(x0, x1 + 1):
        for y in range(top, H):
            put(x, y, ch)


def rise(x, g, k):
    """Rising slope (up to the right) starting after column x whose ground is
    row g, climbing k rows over 2k columns; ground continues at row g-k."""
    for m in range(1, 2 * k + 1):
        row = g - m // 2
        put(x + m, row, '/')
        for y in range(row + 1, H):
            put(x + m, y, '#')
    return x + 2 * k + 1, g - k     # first flat column, its row


def fall(x, g, k):
    """Falling slope (down to the right) from column x (ground row g to its
    left), descending k rows over 2k columns; ground continues at row g+k."""
    for m in range(0, 2 * k):
        row = g + (m + 1) // 2
        for y in range(g, row):
            put(x + m, y, '.')
        put(x + m, row, '\\')
        for y in range(row + 1, H):
            put(x + m, y, '#')
    return x + 2 * k, g + k


def row_of(x0, x1, y, ch):
    for x in range(x0, x1 + 1):
        put(x, y, ch)


def water(x0, x1, top):
    for x in range(x0, x1 + 1):
        for y in range(top, H):
            put(x, y, '~' if y == top else 'w')


def clear(x0, x1, y0=0, y1=H - 1):
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            put(x, y, '.')


# ------------------------------------------------------------- terrain ---
G0 = 32
# A: river bank (0-21)
ground(0, 21, G0)
# river (22-41) with two steel bridges
water(22, 41, G0 + 1)
row_of(25, 30, G0 - 2, '=')
row_of(34, 39, G0 - 2, '=')
# B: far bank, then a hill up to row 28
ground(42, 49, G0)
x, g = rise(49, G0, 4)              # 50..57 slope, flat from 58 at row 28
ground(x, 80, g)
# (the plateau is kept clear: the mid-boss "Kaya" fights here)
# C: cliff to row 23, reached by a rock ledge
row_of(77, 80, 25, '-')
ground(81, 99, 23)
# D: down into the canyon: slope to row 25, then bridges over a pit
x, g = fall(100, 23, 2)              # 100..103, flat from 104 at row 25
ground(x, 108, g)
clear(109, 128)
row_of(109, 113, 25, '=')
row_of(116, 120, 25, '=')
row_of(123, 128, 25, '=')
row_of(116, 118, 22, '-')
# E: far side of the canyon, climb to the base level (row 21)
ground(129, 132, 25)
x, g = rise(132, 25, 4)              # 133..140, flat from 141 at row 21
ground(x, 152, g)
# F: enemy base, steel floor to the end (boss arena)
ground(153, W - 1, 21, '%')
for yy in (19, 20):
    row_of(163, 164, yy, '&')
# (the boss arena from column 172 on is kept flat for the tank fight)

# ------------------------------------------------------------ background --
# base wall: rows 8..20 from column 156, parapet on top, windows, doors
for x in range(156, W):
    put(x, 8, 't', A)
    for y in range(9, 21):
        put(x, y, 'W', A)
for x in range(156, W, 6):
    for y in (11, 12):
        put(x + 2, y, 'n', A)
        put(x + 3, y, 'n', A)
for x in range(156, W):
    put(x, 15, 's', A)
    if x % 9 == 4:
        put(x, 17, 'v', A)
    if x % 13 == 0:
        put(x, 10, 'p', A)
for dx in (159, 171, 186):
    for y in (18, 19, 20):
        put(dx, y, 'D', A)
        put(dx + 1, y, 'D', A)

# ---------------------------------------------------------- decoration ---
deco = [  # (x, char) on the ground in that column
    (2, 'b'), (5, 'y'), (8, 'c'), (11, 'o'), (14, 'y'), (17, 'i'), (20, 'b'),
    (44, 'e'), (47, 'y'), (60, 'b'), (63, 'o'), (70, 'y'), (74, 'c'), (79, 'f'),
    (83, 'b'), (86, 'y'), (90, 'o'), (94, 'c'), (97, 'y'), (105, 'i'), (107, 'e'),
    (132, 'b'), (143, 'y'), (146, 'c'), (150, 'f'), (151, 'f'),
    (155, 'l'), (161, 'u'), (167, 'l'), (173, 'u'), (174, 'u'), (183, 'l'), (195, 'l'),
]

# v1.4: big props from assets/cevre/cevre.png (a big pine, g/h pines, d bare
# tree, m rock), in columns no enemy or small decoration uses
props = [
    (0, 'h'), (9, 'a'), (16, 'g'), (43, 'd'),
    (58, 'g'), (65, 'a'), (72, 'h'),
    (85, 'd'), (93, 'a'), (99, 'm'), (108, 'd'),
    (129, 'g'), (141, 'a'), (149, 'h'),
]


def top_row(x):
    for y in range(H):
        if Z[y][x] in '#/\\%&-=~':
            return y
    return H


for x, ch in deco + props:
    put(x, top_row(x) - 1, ch)

# -------------------------------------------------------------- enemies ---
enemies = [
    (3, 'start'),
    # A: riverside
    (12, '1', 26), (19, 'R'), (26, 'R'), (36, 'R'), (45, 'N'), (48, 'R'),
    # B: hill and plateau
    (55, 'R'), (56, '2', 22),
    (76, 'K'),                      # mid-boss "Kaya" jumps down from the cliff
    # C: cliff top
    (84, 'N'), (88, 'R'), (91, 'R'), (96, 'R'), (98, 'J'),
    # D: canyon bridges
    (106, 'R'), (111, 'R'), (115, '3', 17), (117, 'N'), (126, 'R'),
    # E: climb to the base
    (131, 'R'), (137, 'R'), (142, 'T'), (145, 'R'), (146, '2', 12), (148, 'G'),
    # F: base
    (157, 'R'), (160, 'D'), (166, 'B'), (169, 'T'), (174, 'R'),
    (175, '2', 10),
    (192, '@'),
    # checkpoints
    (46, '!'), (82, '!'), (130, '!'), (171, '!'),
]
for e in enemies:
    x, ch = e[0], e[1]
    if ch == 'start':
        put(x, top_row(x) - 1, '*')
        continue
    y = e[2] if len(e) > 2 else top_row(x) - 1
    put(x, y, ch)

# camera: (column the player passes, ground row framed at the bottom)
camera = [(60, 28), (88, 23), (146, 21)]

header = """# ATEŞ HATTI - bölüm dosyası
# Bu dosyadan sahne üretmek için: Godot'da Proje > Araçlar > "Ateş Hattı:
# bölümleri metinden oluştur" (ya da oyunu --bolum-yap ile çalıştır).
# Karakterlerin anlamı için levels/OKU_BENI.txt dosyasına bak.
ad: BÖLÜM 1
alt_baslik: SINIR KARAKOLU
muzik: bolum1
boss_muzik: patron01
can: 3
asagi_kaydir: hayir
arkaplan: gunbatimi
kamera: %s
surpriz: can 27:25 2x2
""" % ' '.join('%d:%d' % c for c in camera)


def dump(grid):
    return '\n'.join(''.join(r).rstrip('.') or '.' for r in grid)


here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, '..', '..', 'levels', 'bolum1.txt')
with open(out, 'w', encoding='utf-8') as f:
    f.write(header + '\n[ZEMIN]\n' + '\n'.join(''.join(r) for r in Z) + '\n\n[ARKA]\n' +
            '\n'.join(''.join(r) for r in A) + '\n')
print('yazıldı', out)
