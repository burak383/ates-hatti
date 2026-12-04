"""v5.56: kumanda / klavye ipucu simgeleri: 10 px yuksekliginde minik piksel sanati atlasi.
Uretir: assets/v556/tus/atlas.png + atlas.json  (ad -> [x, y, w, h]; sira = ozel kod noktasi sirasi).
Yazi (game/yazi.gd) bu simgeleri metin icinde ozel karakter olarak cizer (game/tus_ipucu.gd).
Calistir: python3 araclar/grafik/v556/tus.py [onizleme.png]"""
import json, os, sys
from PIL import Image

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..")
CIKTI = os.path.join(KOK, "assets", "v556", "tus")
H = 10
DIS = (13, 8, 24, 255)           # simge dis hatti (oyun yazisinin cerceve rengine yakin)

F3 = {  # 3x5 mini yazi
    "A": ["010", "101", "111", "101", "101"], "B": ["110", "101", "110", "101", "110"],
    "X": ["101", "101", "010", "101", "101"], "Y": ["101", "101", "010", "010", "010"],
    "L": ["100", "100", "100", "100", "111"], "R": ["110", "101", "110", "101", "101"],
    "1": ["010", "110", "010", "010", "111"], "+": ["000", "010", "111", "010", "000"],
    "-": ["000", "000", "111", "000", "000"],
}


class Tuval:
    def __init__(self, w, h=H):
        self.im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.px = self.im.load()
        self.w, self.h = w, h

    def nokta(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[x, y] = c

    def disk(self, dolgu, r=4.9):
        cx, cy = (self.w - 1) / 2.0, (self.h - 1) / 2.0
        for y in range(self.h):
            for x in range(self.w):
                d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
                if d <= r - 0.9:
                    self.px[x, y] = dolgu
                elif d <= r + 0.35:
                    self.px[x, y] = DIS

    def hap(self, dolgu, r=3):
        """yuvarlak uclu dikdortgen (omuz tuslari)"""
        for y in range(self.h):
            for x in range(self.w):
                ic = True
                # kose yuvarlatma
                dx = min(x, self.w - 1 - x)
                dy = min(y, self.h - 1 - y)
                if dx < 2 and dy < 2 and (dx + dy) < 1:
                    continue
                kenar = x == 0 or y == 0 or x == self.w - 1 or y == self.h - 1 or (dx == 1 and dy == 0) or (dx == 0 and dy == 1)
                self.px[x, y] = DIS if kenar else dolgu

    def yazi(self, s, x0, y0, c):
        x = x0
        for ch in s:
            for j, row in enumerate(F3[ch]):
                for i, b in enumerate(row):
                    if b == "1":
                        self.nokta(x + i, y0 + j, c)
            x += 4
        return x - 1

    def ortala_yazi(self, s, c, dy=0):
        gen = len(s) * 4 - 1
        self.yazi(s, (self.w - gen) // 2, 2 + dy, c)


def hex_(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


KOYU = hex_("202028")
ACIK = hex_("e8e6f0")
BEYAZ = hex_("ffffff")
SIYAH = hex_("14101c")


def harf_dugme(harf, renk, yazi_renk):
    t = Tuval(H)
    t.disk(renk)
    t.ortala_yazi(harf, yazi_renk)
    return t


def ps_sembol(tur, renk):
    t = Tuval(H)
    t.disk(hex_("2a2a34"))
    c = 4.5
    if tur == "cross":
        for k in range(-2, 3):
            for d in (0, 1):
                t.nokta(round(c + k - 0.5 + d * 0), round(c + k - 0.5), renk)
                t.nokta(round(c + k - 0.5 + 1), round(c + k - 0.5), renk)
                t.nokta(round(c - k - 0.5), round(c + k - 0.5), renk)
                t.nokta(round(c - k + 0.5), round(c + k - 0.5), renk)
    elif tur == "circle":
        for y in range(H):
            for x in range(H):
                d = ((x - 4.5) ** 2 + (y - 4.5) ** 2) ** 0.5
                if 2.0 <= d <= 3.2:
                    t.px[x, y] = renk
    elif tur == "square":
        for i in range(2, 8):
            for (x, y) in ((i, 2), (i, 7), (2, i), (7, i)):
                t.nokta(x, y, renk)
    elif tur == "triangle":
        pts = [(4, 2), (5, 2), (4, 3), (5, 3), (3, 4), (6, 4), (3, 5), (6, 5), (2, 6), (7, 6), (3, 6), (6, 6), (4, 6), (5, 6)]
        # ucgen: ust tepe, alt taban
        for (x, y) in [(4, 2), (5, 2), (3, 4), (6, 4), (2, 6), (7, 6)]:
            t.nokta(x, y, renk)
        for (x, y) in [(3, 3), (6, 3), (3, 5), (6, 5), (2, 7), (3, 7), (4, 7), (5, 7), (6, 7), (7, 7)]:
            t.nokta(x, y, renk)
        for (x, y) in [(4, 3), (5, 3)]:
            t.nokta(x, y, renk)
    return t


def omuz(etiket, govde, yazi_renk, w):
    t = Tuval(w)
    t.hap(govde)
    gen = len(etiket) * 4 - 1
    t.yazi(etiket, (w - gen) // 2, 2, yazi_renk)
    return t


def menu_disk(tur):
    """xbox menu (uc cizgi) / view (iki kare)"""
    t = Tuval(H)
    t.disk(hex_("3a3a46"))
    if tur == "menu":
        for y in (3, 5, 7 - 0):
            for x in range(3, 7):
                t.nokta(x, y - (1 if y == 3 else 0) if False else y, ACIK)
        # 3 cizgi: y=3,5,7 -> 4 px genis
    else:
        for (x, y) in [(2, 3), (3, 3), (4, 3), (4, 4), (4, 5), (2, 4), (2, 5), (3, 5), (5, 4), (6, 4), (7, 4), (7, 5), (7, 6), (7, 7), (6, 7), (5, 7), (5, 6), (5, 5)]:
            t.nokta(x, y, ACIK)
    return t


def pill_ps(tur):
    t = Tuval(12)
    t.hap(hex_("3a3a46"))
    if tur == "options":
        for y in (3, 5, 7 - 0):
            for x in range(3, 9):
                t.nokta(x, y, ACIK)
    else:  # share / create: kucuk kutu ve ok
        for x in range(3, 9):
            t.nokta(x, 6, ACIK)
            t.nokta(x, 3, ACIK)
        for y in (4, 5):
            t.nokta(3, y, ACIK)
            t.nokta(8, y, ACIK)
    return t


def sw_dugme(harf):
    return harf_dugme(harf, hex_("ecebf2"), SIYAH)


def sw_arti(tur):
    t = Tuval(H)
    t.disk(hex_("3a3a46"))
    t.ortala_yazi("+" if tur == "plus" else "-", ACIK)
    return t


def sol_cubuk():
    t = Tuval(H)
    t.disk(hex_("2a2a34"))
    # ic daire (cubuk basi) + L
    for y in range(H):
        for x in range(H):
            d = ((x - 4.5) ** 2 + (y - 4.5) ** 2) ** 0.5
            if 3.0 <= d <= 3.9:
                t.px[x, y] = hex_("9a98ae")
    t.yazi("L", 3, 2, ACIK)
    return t


def dpad(vurgu):
    t = Tuval(H)
    govde = hex_("7c7a94")
    kollar = {"yukari": (3, 0, 4, 4), "asagi": (3, 6, 4, 4), "sol": (0, 3, 4, 4), "sag": (6, 3, 4, 4)}
    # arti seklinde
    for y in range(H):
        for x in range(H):
            if (3 <= x <= 6) or (3 <= y <= 6):
                t.px[x, y] = govde
    # hat
    ham = [[t.px[x, y] for x in range(H)] for y in range(H)]
    for y in range(H):
        for x in range(H):
            if ham[y][x][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < H and 0 <= ny < H and ham[ny][nx][3] > 0:
                        t.px[x, y] = DIS
    x0, y0, w, h = kollar[vurgu]
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            if t.px[x, y][3] > 0 and t.px[x, y] != DIS:
                t.px[x, y] = BEYAZ
    return t


def tus_ok(yon):
    """klavye ok tusu: 11x10 tus + 5x3 ok"""
    t = Tuval(11)
    for y in range(10):
        for x in range(11):
            kenar = x in (0, 10) or y in (0, 9)
            if (x in (0, 10)) and (y in (0, 9)):
                continue
            if kenar:
                t.px[x, y] = DIS
            elif y == 8:
                t.px[x, y] = hex_("9c98b4")
            else:
                t.px[x, y] = hex_("ecebf6")
    ok = {"yukari": [(5, 2), (4, 3), (5, 3), (6, 3), (3, 4), (4, 4), (5, 4), (6, 4), (7, 4)],
          "asagi": [(5, 6), (4, 5), (5, 5), (6, 5), (3, 4), (4, 4), (5, 4), (6, 4), (7, 4)],
          "sol": [(3, 4), (4, 3), (4, 4), (4, 5), (5, 2), (5, 3), (5, 4), (5, 5), (5, 6)],
          "sag": [(7, 4), (6, 3), (6, 4), (6, 5), (5, 2), (5, 3), (5, 4), (5, 5), (5, 6)]}[yon]
    for (x, y) in ok:
        t.nokta(x, y, SIYAH)
    return t


def uret():
    I = {}
    # Xbox
    I["x_a"] = harf_dugme("A", hex_("5fc95f"), SIYAH)
    I["x_b"] = harf_dugme("B", hex_("e04a4a"), BEYAZ)
    I["x_x"] = harf_dugme("X", hex_("4a86e8"), BEYAZ)
    I["x_y"] = harf_dugme("Y", hex_("f0c838"), SIYAH)
    I["x_lb"] = omuz("L" + "B", hex_("d8d6e4"), SIYAH, 13)
    I["x_rb"] = omuz("R" + "B", hex_("d8d6e4"), SIYAH, 13)
    I["x_menu"] = menu_disk("menu")
    I["x_view"] = menu_disk("view")
    # PlayStation
    I["p_cross"] = ps_sembol("cross", hex_("6aa8ff"))
    I["p_circle"] = ps_sembol("circle", hex_("ff6b6b"))
    I["p_square"] = ps_sembol("square", hex_("f090d8"))
    I["p_triangle"] = ps_sembol("triangle", hex_("5ee0a0"))
    I["p_l1"] = omuz("L1", hex_("3a3a46"), ACIK, 13)
    I["p_r1"] = omuz("R1", hex_("3a3a46"), ACIK, 13)
    I["p_options"] = pill_ps("options")
    I["p_share"] = pill_ps("share")
    # Nintendo (A dogu, B guney; X kuzey, Y bati)
    for h in "ABXY":
        I["s_" + h.lower()] = sw_dugme(h)
    I["s_l"] = omuz("L", hex_("d8d6e4"), SIYAH, 11)
    I["s_r"] = omuz("R", hex_("d8d6e4"), SIYAH, 11)
    I["s_plus"] = sw_arti("plus")
    I["s_minus"] = sw_arti("minus")
    # ortak
    I["ls"] = sol_cubuk()
    I["dpad_yukari"] = dpad("yukari")
    I["dpad_asagi"] = dpad("asagi")
    I["dpad_sol"] = dpad("sol")
    I["dpad_sag"] = dpad("sag")
    for y in ("yukari", "asagi", "sol", "sag"):
        I["k_" + y] = tus_ok(y)
    return I


def main():
    I = uret()
    adlar = list(I.keys())
    gen = sum(I[a].w + 1 for a in adlar)
    atlas = Image.new("RGBA", (gen, H), (0, 0, 0, 0))
    meta = {"adlar": adlar, "yukseklik": H, "alan": {}}
    x = 0
    for a in adlar:
        atlas.paste(I[a].im, (x, 0))
        meta["alan"][a] = [x, 0, I[a].w, H]
        x += I[a].w + 1
    os.makedirs(CIKTI, exist_ok=True)
    atlas.save(os.path.join(CIKTI, "atlas.png"))
    with open(os.path.join(CIKTI, "atlas.json"), "w") as f:
        json.dump(meta, f, indent=0)
    if len(sys.argv) > 1:
        k = 5
        on = atlas.resize((gen * k, H * k), Image.NEAREST)
        sh = Image.new("RGBA", (on.width + 20, on.height + 20), (50, 50, 60, 255))
        sh.paste(on, (10, 10), on)
        sh.save(sys.argv[1])
    print(len(adlar), "simge", gen, "x", H)


main()
