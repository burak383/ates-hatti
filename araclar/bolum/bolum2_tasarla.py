"""Level 2 ("Demir Fabrika"): a short factory level that climbs in three
steps to the boss arena. Writes levels/bolum2.txt.

    python3 bolum2_tasarla.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

W, H = 130, 30
Z = [['.'] * W for _ in range(H)]
A = [['.'] * W for _ in range(H)]


def put(x, y, ch, grid=Z):
    if 0 <= x < W and 0 <= y < H:
        grid[y][x] = ch


def ground(x0, x1, top, ch='#'):
    for x in range(x0, x1 + 1):
        for y in range(top, H):
            put(x, y, ch)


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


def top_row(x):
    for y in range(H):
        if Z[y][x] in '#/\\%&-=~':
            return y
    return H


# ------------------------------------------------------------- terrain ---
ground(0, 15, 26)
x, g = rise(15, 26, 2)               # 16..19, flat row 24 from 20
ground(x, 24, g)
ground(25, 44, 24, '%')
# coolant pool with a catwalk above it
for xx in range(45, 53):
    put(xx, 25, '~')
    for yy in range(26, H):
        put(xx, yy, 'w')
row_of(46, 51, 22, '=')
ground(53, 61, 24, '%')
block(58, 59, 22, 23, '&')           # step up to the first deck
ground(62, 83, 21, '%')
block(70, 71, 19, 20, '&')
block(80, 81, 19, 20, '&')           # step up to the top deck
ground(84, W - 1, 18, '%')
block(100, 101, 16, 17, '&')
row_of(106, 110, 15, '=')

# ------------------------------------------------------------ background --
def floor_row(x):
    for y in range(H):
        if Z[y][x] in '#%~/\\':
            return y
    return H


for xx in range(25, W):
    floor = floor_row(xx)
    put(xx, 6, 't', A)
    for yy in range(7, min(floor, H)):
        put(xx, yy, 'W', A)
    for yy in (9, 10):
        if xx % 7 in (2, 3):
            put(xx, yy, 'n', A)
    put(xx, 13, 's', A)
    if xx % 11 == 5:
        put(xx, 8, 'p', A)
    if xx % 9 == 0 and floor - 2 > 14:
        put(xx, floor - 2, 'v', A)
for dx, floor in ((30, 24), (40, 24), (66, 21), (96, 18), (114, 18)):
    for yy in range(floor - 3, floor):
        put(dx, yy, 'D', A)
        put(dx + 1, yy, 'D', A)

# ---------------------------------------------------------- decoration ---
for xx, ch in [(2, 'b'), (5, 'y'), (9, 'i'), (13, 'c'), (21, 'o'), (23, 'f'), (24, 'f'),
               (27, 'l'), (37, 'u'), (38, 'u'), (55, 'l'), (64, 'u'), (75, 'l'),
               (88, 'l'), (93, 'u'), (104, 'l'), (118, 'l'), (126, 'u')]:
    put(xx, top_row(xx) - 1, ch)

# -------------------------------------------------------------- enemies ---
enemies = [
    (3, '*'), (12, 'R'), (18, 'R'), (22, 'R'),
    (31, 'D'), (34, '2', 17), (36, 'T'), (41, 'D'), (43, 'N'),
    (48, 'R'), (50, 'R'), (55, 'R'), (57, 'J'),
    (64, 'G'), (67, 'D'), (70, 'V'), (73, 'R'), (76, 'T'), (79, 'B'), (78, '4', 12),
    (87, 'R'), (90, 'R'), (94, 'S'), (97, 'D'), (100, 'N'), (103, 'T'), (106, 'G'),
    (108, '3', 8), (110, 'R'), (112, 'J'),
    (124, '@'),
    (26, '!'), (63, '!'), (86, '!'),
]
for e in enemies:
    xx, ch = e[0], e[1]
    yy = e[2] if len(e) > 2 else top_row(xx) - 1
    put(xx, yy, ch)

camera = [(70, 21), (92, 18)]
header = """# ATEŞ HATTI - bölüm dosyası (rehber: levels/OKU_BENI.txt)
ad: BÖLÜM 2
alt_baslik: DEMİR FABRİKA
muzik: bolum2
boss_muzik: boss
can: 3
asagi_kaydir: hayir
arkaplan: gunbatimi
kamera: %s
""" % ' '.join('%d:%d' % c for c in camera)
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, '..', '..', 'levels', 'bolum2.txt')
with open(out, 'w', encoding='utf-8') as f:
    f.write(header + '\n[ZEMIN]\n' + '\n'.join(''.join(r) for r in Z) + '\n\n[ARKA]\n' +
            '\n'.join(''.join(r) for r in A) + '\n')
print('yazıldı', out)
