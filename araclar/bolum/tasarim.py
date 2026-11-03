"""Shared helpers for the v2.0 level design scripts (bolum5..10_tasarla.py):
a [ZEMIN] grid and an [ARKA] grid, drawing commands, and the writer.

    from tasarim import Harita
    h = Harita(240, 16)
    h.zemin(0, 30, 13)             # ground '#' from row 13 down, columns 0-30
    h.koy(3, '*')                  # put a character on top of the ground
    h.yaz('bolum5.txt', header)
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
LEVELS = os.path.join(HERE, '..', '..', 'levels')
SOLID = '#/\\%&=-~$+_w'


class Harita:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.Z = [['.'] * w for _ in range(h)]
        self.A = [['.'] * w for _ in range(h)]

    # --------------------------------------------------------------- cells
    def put(self, x, y, ch, arka=False):
        g = self.A if arka else self.Z
        if 0 <= x < self.w and 0 <= y < self.h:
            g[y][x] = ch

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.Z[y][x]
        return '.'

    def satir(self, x0, x1, y, ch, arka=False):
        for x in range(x0, x1 + 1):
            self.put(x, y, ch, arka)

    def blok(self, x0, x1, y0, y1, ch, arka=False):
        for y in range(y0, y1 + 1):
            self.satir(x0, x1, y, ch, arka)

    def bosalt(self, x0, x1, y0, y1):
        self.blok(x0, x1, y0, y1, '.')

    # ------------------------------------------------------------- shapes
    def zemin(self, x0, x1, ust, ch='#'):
        """Ground from row `ust` to the bottom."""
        self.blok(x0, x1, ust, self.h - 1, ch)

    def kopru(self, x0, x1, y, ch='='):
        self.satir(x0, x1, y, ch)

    def sandik(self, x, y_ust):
        """A 2x2 crate with its top-left at (x, y_ust)."""
        self.blok(x, x + 1, y_ust, y_ust + 1, '&')

    def rampa_yukari(self, x0, alt, ust):
        """A slope rising to the right from the lower ground (top row `alt`)
        to the upper ground (top row `ust`), as the guide draws it: a single
        '/' on both end rows, '//' between. Returns the first column after
        it (where the upper ground goes on)."""
        x = x0
        for y in range(alt, ust - 1, -1):
            n = 1 if y in (alt, ust) else 2
            for k in range(n):
                self.put(x + k, y, '/')
                self.blok(x + k, x + k, y + 1, self.h - 1, '#')
            x += n
        return x

    def rampa_asagi(self, x0, ust, alt):
        """A slope falling to the right from row `ust` to row `alt`."""
        x = x0
        for y in range(ust, alt + 1):
            n = 1 if y in (alt, ust) else 2
            for k in range(n):
                self.put(x + k, y, '\\')
                self.blok(x + k, x + k, y + 1, self.h - 1, '#')
            x += n
        return x

    def ust(self, x, y0=0):
        """The top solid row of column x (from y0 down)."""
        for y in range(y0, self.h):
            if self.Z[y][x] in SOLID:
                return y
        return self.h

    def zemin_ust(self, x):
        """The lowest surface one can stand on in column x (a solid cell
        with air above it) - the floor, not a ceiling or an overhang."""
        best = self.h
        for y in range(1, self.h):
            if self.Z[y][x] in SOLID and self.Z[y][x] not in '~w' and self.Z[y - 1][x] not in SOLID:
                best = y
        return best

    def koy(self, x, ch, y=None):
        """A character on top of the floor (or at row y)."""
        if y is None:
            y = self.zemin_ust(x) - 1
        self.put(x, y, ch)

    def duvar(self, x0, x1, y0, y1, desen='W'):
        self.blok(x0, x1, y0, y1, desen, arka=True)

    def kapi(self, x, y_alt):
        """A 2x3 door in the back wall, bottom row y_alt."""
        for y in range(y_alt - 2, y_alt + 1):
            self.put(x, y, 'D', True)
            self.put(x + 1, y, 'D', True)

    # -------------------------------------------------------------- write
    def yaz(self, name, header):
        out = os.path.join(LEVELS, name)
        with open(out, 'w', encoding='utf-8') as f:
            f.write(header.rstrip() + '\n\n[ZEMIN]\n' + '\n'.join(''.join(r) for r in self.Z) +
                    '\n\n[ARKA]\n' + '\n'.join(''.join(r) for r in self.A) + '\n')
        print('yazıldı', os.path.normpath(out))
