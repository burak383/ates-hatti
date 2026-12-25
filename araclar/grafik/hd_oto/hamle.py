"""12.25: patronların özel saldırı nesneleri ve mermileri (oyun/dusman/patron/hamle.gd, oyun/silah/oz.gd).
   python3 araclar/grafik/hd_oto/hamle.py  -> assets/hd/hamle.png (5 sütun, 240 px) ve assets/v57/hamle_piksel.png (32 px)
Hücre sırası SIRA listesidir; mermi gibi yönlü çizimler sağa bakar."""
import math, os
import cairocffi as cairo
import numpy as np
from PIL import Image

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')
B = 240
KONTUR = (0.045, 0.05, 0.12)


def renk(h, a=1.0):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)) + (a,)


def isima(c, r0, r1, h, a=0.5, sx=1.0):
    c.save(); c.scale(sx, 1)
    g = cairo.RadialGradient(0, 0, r0, 0, 0, r1)
    g.add_color_stop_rgba(0, *renk(h, a)); g.add_color_stop_rgba(0.5, *renk(h, a * 0.35)); g.add_color_stop_rgba(1, *renk(h, 0))
    c.set_source(g); c.arc(0, 0, r1, 0, 7); c.fill(); c.restore()


def yuvarlak(c, x, y, r, acik, orta, koyu, kal=7):
    c.new_path(); c.arc(x, y, r, 0, 7)
    g = cairo.RadialGradient(x - r * 0.35, y - r * 0.4, r * 0.05, x, y, r)
    g.add_color_stop_rgba(0, *renk(acik)); g.add_color_stop_rgba(0.5, *renk(orta)); g.add_color_stop_rgba(1, *renk(koyu))
    c.set_source(g)
    if kal:
        c.fill_preserve(); c.set_line_width(kal); c.set_source_rgba(*KONTUR); c.stroke()
    else:
        c.fill()


def parlak(c, x, y, rx, ry, a=0.75, don=-0.6):
    c.save(); c.translate(x, y); c.rotate(don); c.scale(rx, ry)
    c.arc(0, 0, 1, 0, 7); c.set_source_rgba(1, 1, 1, a); c.fill(); c.restore()


def cokgen(c, n, dolgu, kal=7):
    c.new_path()
    for p in n: c.line_to(*p)
    c.close_path(); c.set_source_rgba(*renk(dolgu)) if isinstance(dolgu, str) else c.set_source(dolgu)
    if kal:
        c.fill_preserve(); c.set_line_width(kal); c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_source_rgba(*KONTUR); c.stroke()
    else:
        c.fill()


def dogru(x0, y0, x1, y1, *duraklar):
    g = cairo.LinearGradient(x0, y0, x1, y1)
    for i, h in enumerate(duraklar): g.add_color_stop_rgba(i / (len(duraklar) - 1), *renk(h))
    return g


def hucre(c):
    isima(c, 60, 118, 'd8ff4a', 0.85)
    yuvarlak(c, 0, 0, 86, 'fdffd8', 'fdffd8', 'e4ff6a')
    yuvarlak(c, 0, 0, 74, 'f7ffb0', 'a6f02e', '3f9a1c', 0)
    for a, d, r in ((0.4, 40, 11), (2.2, 48, 8), (4.0, 45, 13), (5.3, 54, 7)):
        yuvarlak(c, math.cos(a) * d, math.sin(a) * d, r, 'd8ff9a', '3fa733', '1f6a2b', 0)
    yuvarlak(c, 4, 6, 30, 'fffbb8', 'b9e63a', '3f7d1d', 5)
    yuvarlak(c, 6, 8, 13, '3f6b1c', '173f16', '0b2410', 0)
    parlak(c, -36, -42, 24, 11)


def muhur(c):
    isima(c, 55, 118, '5dffa0', 0.85)
    yuvarlak(c, 0, 0, 84, 'f0fff4', '7dffb0', '1fae62')
    yuvarlak(c, 0, 0, 60, '0d3a2a', '0a2c22', '082019', 5)
    c.set_line_width(9)
    for i in range(4):
        c.save(); c.rotate(i * math.pi / 2 + 0.4); c.arc(0, 0, 44, -0.45, 0.45); c.set_source_rgba(*renk('7dffb0')); c.stroke(); c.restore()
    yuvarlak(c, 0, 0, 26, 'ffffff', '8dffb8', '20c06a', 0)
    parlak(c, -44, -50, 22, 9)


def komur(c):
    isima(c, 60, 118, 'ff9a2e', 0.95)
    n = [(math.cos(a) * r, math.sin(a) * r) for a, r in zip(np.linspace(0, 2 * math.pi, 10)[:-1], (84, 76, 88, 78, 82, 88, 74, 86, 80))]
    cokgen(c, n, dogru(-60, -80, 60, 80, 'a5614a', '4a2326', '1d0f18'))
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    for w, h in ((20, 'ff4a0a'), (12, 'ffb52e'), (5, 'fff8d0')):
        c.set_line_width(w); c.set_source_rgba(*renk(h))
        for yol in (((-60, -14), (-26, -4), (-8, -34), (18, -52)), ((-26, -4), (-14, 30), (-34, 58)), ((-14, 30), (22, 22), (48, 44)), ((22, 22), (38, -8), (66, -18))):
            c.new_path()
            for p in yol: c.line_to(*p)
            c.stroke()


def kaya(c):
    n = [(-98, 18), (-84, -46), (-40, -88), (22, -96), (74, -62), (100, -6), (82, 56), (30, 92), (-36, 90), (-82, 62)]
    cokgen(c, n, dogru(-40, -90, 40, 90, 'c79aa6', '7d4f68', '3a2140'))
    for f, h in ((((-84, -46), (-40, -88), (-22, -34), (-52, -8)), 'e2bcc0'), (((-40, -88), (22, -96), (36, -40), (-22, -34)), 'b98698'),
                 (((36, -40), (74, -62), (100, -6), (58, 14)), '8f5f77'), (((-52, -8), (-22, -34), (36, -40), (58, 14), (10, 44), (-44, 38)), '9a6880'),
                 (((58, 14), (100, -6), (82, 56), (30, 92), (10, 44)), '532f55')):
        cokgen(c, f, h, 2.5)
    for x, y, d, b in ((-14, -18, -0.5, 1.0), (30, -2, 0.35, 0.8), (-34, 30, -1.2, 0.7)):
        c.save(); c.translate(x, y); c.rotate(d); c.scale(b, b)
        cokgen(c, [(-13, 18), (-15, -22), (0, -50), (15, -20), (12, 18)], dogru(-14, -50, 14, 18, 'ffd9ff', 'ff63e6', '8e1c9c'), 5)
        cokgen(c, [(-7, 12), (-8, -20), (0, -40), (1, 12)], 'ffc9fb', 0); c.restore()


def kristal(c):
    isima(c, 30, 116, 'ff5ae6', 0.55, 1.0)
    n = [(108, 0), (34, -40), (-70, -30), (-100, 4), (-62, 34), (40, 34)]
    cokgen(c, n, dogru(0, -40, 0, 40, 'ffe3ff', 'f35fe0', '7a1690'))
    cokgen(c, [(108, 0), (34, -40), (-70, -30), (-40, -6)], 'ffc2f8', 0)
    cokgen(c, [(108, 0), (-40, -6), (-62, 34), (40, 34)], 'b838bf', 0)
    parlak(c, 10, -20, 38, 4, 0.9, 0.1)


def mayin(c):
    for i in range(8):
        c.save(); c.rotate(i * math.pi / 4)
        cokgen(c, [(66, -13), (104, -7), (104, 7), (66, 13)], dogru(0, -13, 0, 13, 'c9d0d8', '5b6472'), 6); c.restore()
    yuvarlak(c, 0, 0, 76, 'dff2ff', '6f8ea6', '26364a')
    cokgen(c, [(-74, 10), (74, 10), (70, 30), (-70, 30)], '2a2430', 0)
    for x in range(-60, 61, 30): cokgen(c, [(x - 10, 30), (x, 10), (x + 10, 10), (x, 30)], 'ffcf3a', 0)
    yuvarlak(c, 0, -20, 28, 'ffffff', 'ff3b2e', '7a0b12', 6)
    parlak(c, -36, -48, 20, 8, 0.7)


def spor(c):
    isima(c, 50, 116, 'b25bff', 0.6)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    for i in range(9):
        a = i * 2 * math.pi / 9 + 0.2
        for w, h in ((15, None), (8, 'a45cf0')):
            c.set_line_width(w); c.set_source_rgba(*(KONTUR + (1,) if h is None else renk(h)))
            c.move_to(math.cos(a) * 50, math.sin(a) * 50)
            c.curve_to(math.cos(a) * 74, math.sin(a) * 74, math.cos(a + 0.2) * 84, math.sin(a + 0.2) * 84, math.cos(a + 0.45) * 94, math.sin(a + 0.45) * 94); c.stroke()
        yuvarlak(c, math.cos(a + 0.45) * 94, math.sin(a + 0.45) * 94, 10, 'f4ffc8', '9dff5a', '3c8b2a', 4)
    yuvarlak(c, 0, 0, 60, 'e9c4ff', '8a3fd8', '36106a')
    for x, y, r in ((-20, 4, 14), (18, -16, 11), (14, 22, 15)): yuvarlak(c, x, y, r, 'fbffd6', 'a8ff5c', '2f8f2a', 4)
    parlak(c, -26, -34, 16, 7)


def bomba(c):
    for s in (-1, 1): cokgen(c, [(-52, s * 20), (-104, s * 56), (-104, s * 24), (-74, s * 8)], dogru(0, -56, 0, 56, '9fb4ff', '46539a'), 7)
    c.new_path(); c.move_to(-80, 0); c.curve_to(-70, -46, 30, -52, 70, -34); c.curve_to(96, -20, 106, -6, 106, 0)
    c.curve_to(106, 6, 96, 20, 70, 34); c.curve_to(30, 52, -70, 46, -80, 0); c.close_path()
    c.set_source(dogru(0, -46, 0, 46, 'dfe8ff', '6f82c4', '2a3266')); c.fill_preserve(); c.set_line_width(8); c.set_source_rgba(*KONTUR); c.stroke()
    cokgen(c, [(16, -45), (34, -45), (34, 45), (16, 45)], 'ff4b3a', 0)
    c.new_path(); c.arc(74, 0, 13, 0, 7); c.set_source_rgba(*renk('ffd35a')); c.fill()
    parlak(c, -18, -26, 40, 5, 0.75, 0)


def ok(acik, orta, koyu, hale):
    def f(c):
        isima(c, 20, 114, hale, 0.75)
        n = [(108, 0), (56, -34), (-30, -24), (-108, 0), (-30, 24), (56, 34)]
        cokgen(c, n, dogru(0, -34, 0, 34, orta, acik, orta, koyu), 7)
        cokgen(c, [(92, 0), (50, -14), (-50, 0), (50, 14)], 'ffffff', 0)
    return f


def damla(c):
    isima(c, 40, 114, '4fd8ff', 0.5)
    c.new_path(); c.move_to(-104, 0); c.curve_to(-50, -12, -20, -62, 38, -62); c.arc(38, 0, 62, -math.pi / 2, math.pi / 2); c.curve_to(-20, 62, -50, 12, -104, 0); c.close_path()
    c.set_source(dogru(0, -62, 0, 62, 'e6ffff', '49c8f5', '125a9c')); c.fill_preserve(); c.set_line_width(7); c.set_source_rgba(*KONTUR); c.stroke()
    parlak(c, 36, -30, 24, 10, 0.95, 0.1); parlak(c, 56, 28, 20, 6, 0.4, -0.5)


def yaprak(c):
    isima(c, 30, 114, '9dff4a', 0.5)
    c.new_path(); c.move_to(106, 0); c.curve_to(60, -58, -30, -62, -96, 0); c.curve_to(-30, 62, 60, 58, 106, 0); c.close_path()
    c.set_source(dogru(0, -50, 0, 50, 'eaff9e', '5fc93a', '1c6b2c')); c.fill_preserve(); c.set_line_width(7); c.set_source_rgba(*KONTUR); c.stroke()
    c.set_source_rgba(*renk('f6ffd0')); c.set_line_width(7); c.move_to(-86, 0); c.line_to(92, 0); c.stroke()
    c.set_line_width(4)
    for x in (-50, -18, 14, 44):
        for s in (-1, 1): c.move_to(x, 0); c.line_to(x + 26, s * 27); c.stroke()


def dil_ucu(c):
    yuvarlak(c, 0, 0, 90, 'ffd3dc', 'f2607f', '8e1f49', 9)
    yuvarlak(c, 14, 10, 44, 'ffb0c0', 'd8476c', 'b0315a', 0)
    parlak(c, -36, -44, 30, 12, 0.85)


def nisan(c):
    for w, k in ((20, KONTUR + (0.85,)), (10, (1, 1, 1, 1))):
        c.set_line_width(w); c.set_source_rgba(*k)
        for i in range(4):
            c.save(); c.rotate(i * math.pi / 2 + math.pi / 4); c.arc(0, 0, 84, -0.5, 0.5); c.stroke(); c.restore()
            c.save(); c.rotate(i * math.pi / 2); c.move_to(56, 0); c.line_to(108, 0); c.stroke(); c.restore()
        c.arc(0, 0, 10, 0, 7); c.stroke()


def cizgi_mermi(c):      # İki Ayaklı'nın izli mermisi
    isima(c, 10, 112, 'ff9a2e', 0.7)
    cokgen(c, [(104, 0), (70, -26), (-20, -26), (-104, -8), (-104, 8), (-20, 26), (70, 26)], dogru(-104, 0, 104, 0, 'ff5a1a', 'ffb03a', 'fff2b8'), 7)
    cokgen(c, [(92, 0), (62, -12), (-30, -8), (-30, 8), (62, 12)], 'ffffff', 0)


# ---------------------------------------------------------------- 12.26
def boya(c, dolgu, kal=7):
    c.set_source(dolgu) if not isinstance(dolgu, str) else c.set_source_rgba(*renk(dolgu))
    if kal:
        c.fill_preserve(); c.set_line_width(kal); c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_source_rgba(*KONTUR); c.stroke()
    else:
        c.fill()


def egri(c, bas, *parcalar):
    c.new_path(); c.move_to(*bas)
    for q in parcalar: c.curve_to(*q)
    c.close_path()


def yumruk(c):           # Demir Zihin'in roketli yumruğu
    egri(c, (-70, -26), (-100, -30, -112, -12, -118, 0), (-112, 12, -100, 30, -70, 26)); boya(c, dogru(-118, 0, -70, 0, 'fff3b0', 'ff9a2e', 'ff4a1a'), 0)
    cokgen(c, [(-74, -40), (-34, -48), (-34, 48), (-74, 40)], dogru(0, -48, 0, 48, '9a8794', '4a3a48', '1d1520'))
    cokgen(c, [(-34, -62), (40, -70), (74, -46), (74, 50), (40, 72), (-34, 62)], dogru(0, -70, 0, 72, 'd08a86', '7a2f38', '2e1020'))
    for y in (-46, -14, 18): cokgen(c, [(60, y - 14), (96, y - 10), (108, y + 6), (98, y + 18), (60, y + 18)], dogru(0, y - 14, 0, y + 18, 'eba39a', '9a3a40', '4a1526'), 5)
    cokgen(c, [(-14, -44), (34, -48), (34, -30), (-14, -26)], 'ff5a3a', 4); parlak(c, 4, -58, 30, 4, 0.5, -0.08)


def kiskac(c):           # Kovan Çekirdeği'nin zeminden süren kıskacı
    egri(c, (-104, 60), (-96, -50, -10, -112, 104, -34), (40, -52, 6, -20, 18, 8), (40, -8, 74, -8, 106, 20), (60, 24, 30, 60, -20, 66)); boya(c, dogru(0, -90, 0, 70, 'e3b4ff', '7a36c8', '2a0d5a'))
    egri(c, (-84, 44), (-70, -30, -10, -72, 50, -52), (0, -44, -30, -10, -36, 44)); boya(c, 'b67af2', 0)
    for x, y in ((-60, 46), (-30, 50), (0, 46)): yuvarlak(c, x, y, 7, 'ffffff', 'ff8cff', 'a020c0', 3)


def tohum(c):
    isima(c, 40, 114, 'ffb52e', 0.5)
    egri(c, (100, 0), (50, -62, -50, -70, -92, 0), (-50, 70, 50, 62, 100, 0)); boya(c, dogru(0, -60, 0, 60, 'ffe9a0', 'f08a1e', '7a2a10'))
    c.set_line_width(5); c.set_source_rgba(*renk('7a2a10', 0.7))
    for k in (-26, 0, 26): c.move_to(-78, k * 0.4); c.curve_to(-30, k * 1.5, 40, k * 1.5, 86, k * 0.3); c.stroke()
    parlak(c, 6, -34, 40, 7, 0.8, 0.05)


def diken(c):            # filizlenen dikenli bitki; taban hücrenin altında
    for s, e, b in ((-1, -0.55, 0.8), (1, 0.55, 0.8), (1, 0.0, 1.0)):
        c.save(); c.translate(0, 112); c.rotate(e); c.scale(b, b)
        egri(c, (-20, 0), (-26, -80, -10, -150, 4, -216), (14, -150, 26, -80, 20, 0)); boya(c, dogru(-20, 0, 20, 0, '7fd44a', '3a8a2e', '16401e'))
        for y in (-40, -84, -128):
            for yan in (-1, 1): cokgen(c, [(yan * 15, y + 12), (yan * 46, y - 8), (yan * 13, y - 14)], 'ffd97a', 5)
        c.restore()
    yuvarlak(c, 0, -88, 17, 'ffe0a0', 'ff7a2e', '9a2010', 5)


def kok(c):              # Arçura'nın kökü; ucu yukarı
    egri(c, (-62, 116), (-52, 40, -44, -40, 10, -114), (4, -50, 52, 20, 62, 116)); boya(c, dogru(-60, 0, 60, 0, 'b98a55', '6d4526', '2d1810'))
    c.set_line_width(5); c.set_source_rgba(*renk('2d1810', 0.65))
    for x in (-26, 2, 28): c.move_to(x, 112); c.curve_to(x - 6, 40, x * 0.4 - 6, -20, 6, -84); c.stroke()
    for x, y, d in ((-46, 40, 2.6), (44, 64, 0.5), (-30, -10, 2.8), (30, 6, 0.3)):
        c.save(); c.translate(x, y); c.rotate(d); egri(c, (0, 0), (14, -18, 40, -14, 52, 0), (40, 14, 14, 14, 0, 0)); boya(c, dogru(0, -14, 0, 14, 'c2f06a', '3f9a2e'), 5); c.restore()


def tumsek(c):
    egri(c, (-116, 60), (-90, -30, -40, -66, 0, -66), (40, -66, 90, -30, 116, 60)); boya(c, dogru(0, -66, 0, 60, 'a87848', '5d3a22', '2a170f'))
    for x, y, r in ((-54, 14, 13), (-10, -26, 15), (40, 0, 12), (12, 30, 10), (74, 34, 9), (-86, 42, 8)): yuvarlak(c, x, y, r, 'd8a870', '8a5a34', '4a2c1a', 4)


def direk(c):            # Kovan Muhafızı'nın elektrik direği
    isima(c, 10, 60, 'ff5ad8', 0.9); c.save(); c.translate(0, -62); isima(c, 10, 52, 'ff5ad8', 0.9); c.restore()
    cokgen(c, [(-44, 116), (-26, 76), (26, 76), (44, 116)], dogru(0, 76, 0, 116, '8d7ba6', '2f2444'))
    cokgen(c, [(-15, 78), (-11, -52), (11, -52), (15, 78)], dogru(-15, 0, 15, 0, 'b8a8d0', '5a4a78', '2a2040'))
    for y in (50, 18, -14): cokgen(c, [(-20, y), (20, y), (20, y + 9), (-20, y + 9)], 'ff6ae0', 4)
    yuvarlak(c, 0, -74, 28, 'ffffff', 'ff7ae4', 'a01088')


def kartopu(c):
    yuvarlak(c, 0, 0, 100, 'ffffff', 'cfe6fb', '6f9ccc')
    for x, y, r in ((-40, -30, 18), (30, -50, 14), (46, 18, 20), (-14, 40, 17), (-62, 26, 11), (6, -8, 12)): yuvarlak(c, x, y, r, 'ffffff', 'b9d6f2', '8fb6de', 0)
    c.set_line_width(5); c.set_source_rgba(*renk('7fa9d6', 0.7)); c.arc(0, 0, 78, 0.3, 1.5); c.stroke(); c.arc(0, 0, 62, 3.4, 4.4); c.stroke()


def mermi_buz(c):        # Buzul Tankı'nın parçalı mermisi
    isima(c, 40, 118, '7fe0ff', 0.5)
    c.new_path(); c.move_to(-84, -46); c.line_to(20, -50); c.curve_to(66, -48, 98, -22, 106, 0); c.curve_to(98, 22, 66, 48, 20, 50); c.line_to(-84, 46); c.close_path()
    boya(c, dogru(0, -50, 0, 50, 'ffffff', '8cc8ee', '2c5a92'))
    for x, h in ((-70, 'ffcf3a'), (-6, 'ff5a3a')): cokgen(c, [(x, -48), (x + 16, -48), (x + 16, 48), (x, 48)], h, 3)
    parlak(c, 20, -26, 46, 5, 0.9, 0.06)


def kese(c):
    isima(c, 60, 116, 'ff7ac8', 0.5)
    yuvarlak(c, 0, 6, 88, 'ffe0f4', 'e05aa8', '6a1660')
    for x, y, r in ((-30, -8, 24), (28, 10, 28), (-8, 46, 20), (10, -44, 16)): yuvarlak(c, x, y, r, 'fff6b0', 'ffa03a', 'a8301a', 4)
    c.set_line_width(5); c.set_source_rgba(*renk('8a1f6a', 0.8))
    for a in (0.6, 2.4, 4.1): c.move_to(math.cos(a) * 86, 6 + math.sin(a) * 86); c.curve_to(math.cos(a + .4) * 60, math.sin(a + .4) * 60, math.cos(a - .3) * 40, math.sin(a - .3) * 40, math.cos(a) * 22, math.sin(a) * 22); c.stroke()
    parlak(c, -36, -46, 24, 10, 0.8)


def balon(c):
    g = cairo.RadialGradient(0, 0, 30, 0, 0, 98)
    for k, h, a in ((0, 'c8f4ff', 0.08), (0.7, '9fe6ff', 0.25), (1, 'e6fbff', 0.9)): g.add_color_stop_rgba(k, *renk(h, a))
    c.arc(0, 0, 98, 0, 7); c.set_source(g); c.fill_preserve(); c.set_line_width(5); c.set_source_rgba(*renk('123a66', 0.9)); c.stroke()
    c.set_line_width(9)
    for h, a, b in (('ffb8f0', 0.4, 1.3), ('fff3a0', 1.4, 2.0), ('a8ffd8', 2.1, 2.7)): c.new_path(); c.arc(0, 0, 80, a, b); c.set_source_rgba(*renk(h, 0.8)); c.stroke()
    parlak(c, -40, -46, 26, 12, 0.95); parlak(c, -62, -14, 7, 7, 0.8)


def torpido(c):
    egri(c, (-86, -20), (-104, -18, -114, -8, -118, 0), (-114, 8, -104, 18, -86, 20)); boya(c, 'e8fbff', 0)
    for s in (-1, 1): cokgen(c, [(-44, s * 26), (-92, s * 58), (-92, s * 22), (-70, s * 14)], dogru(0, -56, 0, 56, 'c8d070', '4f5a2a'), 6)
    c.new_path(); c.move_to(-86, -30); c.line_to(52, -34); c.curve_to(92, -30, 108, -14, 108, 0); c.curve_to(108, 14, 92, 30, 52, 34); c.line_to(-86, 30); c.close_path(); boya(c, dogru(0, -34, 0, 34, 'e6ecb0', '8b9a4a', '333c1e'))
    c.new_path(); c.move_to(58, -33); c.curve_to(92, -29, 107, -14, 107, 0); c.curve_to(107, 14, 92, 29, 58, 33); c.close_path(); boya(c, dogru(0, -33, 0, 33, 'ff9a7a', 'e0382a', '6a1016'), 5)
    parlak(c, -10, -18, 56, 4, 0.7, 0)


def top_(acik, orta, koyu, hale, ic=None):
    def f(c):
        isima(c, 50, 118, hale, 0.8); yuvarlak(c, 0, 0, 74, acik, orta, koyu)
        if ic: yuvarlak(c, 0, 0, 34, 'ffffff', ic, orta, 0)
        parlak(c, -28, -36, 20, 9)
    return f


def damla_(acik, orta, koyu, hale):
    def f(c):
        isima(c, 40, 114, hale, 0.55)
        c.new_path(); c.move_to(-104, 0); c.curve_to(-50, -12, -20, -58, 38, -58); c.arc(38, 0, 58, -math.pi / 2, math.pi / 2); c.curve_to(-20, 58, -50, 12, -104, 0); c.close_path()
        boya(c, dogru(0, -58, 0, 58, acik, orta, koyu)); parlak(c, 34, -28, 22, 9, 0.9, 0.1)
    return f


def buz_parca(c):
    isima(c, 30, 116, '8fe6ff', 0.55)
    cokgen(c, [(110, 0), (30, -34), (-60, -24), (-104, 0), (-60, 24), (30, 34)], dogru(0, -34, 0, 34, 'ffffff', '9fe0ff', '2f7ac0'))
    cokgen(c, [(110, 0), (30, -34), (-60, -24), (-30, -2)], 'f4fdff', 0); cokgen(c, [(110, 0), (-30, -2), (-60, 24), (30, 34)], '69b8ea', 0)


def kabuk(c):
    isima(c, 30, 114, 'ff7a3a', 0.5)
    egri(c, (108, 6), (50, -70, -50, -74, -100, -20), (-60, -30, -30, -10, -34, 36), (10, 20, 60, 14, 108, 6)); boya(c, dogru(0, -60, 0, 36, 'ffd0a0', 'f0602a', '7a1c1c'))
    parlak(c, 0, -36, 42, 6, 0.8, 0.15)


def ari(c):
    for s in (-1, 1):
        c.save(); c.translate(-6, -14); c.rotate(s * 0.55 - 1.57); egri(c, (0, 0), (30, -34, 92, -30, 98, 0), (92, 26, 30, 24, 0, 0)); boya(c, dogru(0, -30, 0, 30, 'ffffff', 'b8e4ff'), 5); c.restore()
    egri(c, (92, 12), (60, -40, -40, -46, -96, 20), (-40, 62, 60, 58, 92, 12)); boya(c, dogru(0, -36, 0, 56, 'ffe27a', 'f0941e', '7a3410'))
    for x in (-52, -16, 20): cokgen(c, [(x, -26), (x + 14, -28), (x + 14, 48), (x, 46)], '2a1a22', 0)
    yuvarlak(c, 66, 6, 17, 'ffd0d0', 'ff3b3b', '7a0a16', 4)


def kizil_yaprak(c):      # akçaağaç yaprağı, sapı solda
    isima(c, 30, 114, 'ff5a7a', 0.45)
    ust = [(-58, 6), (-66, 34), (-40, 34), (-52, 74), (-18, 58), (-6, 72), (18, 104), (30, 66), (52, 74), (50, 46), (74, 44), (68, 24), (108, 0)]
    cokgen(c, [(-58, 0)] + ust + [(x, -y) for x, y in reversed(ust[:-1])], dogru(-60, -90, 60, 90, 'ffc08a', 'ea3a48', '7a1032'))
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    for w, h in ((13, None), (6, 'ffd8a0')):
        c.set_line_width(w); c.set_source_rgba(*(KONTUR + (1,) if h is None else renk(h))); c.move_to(-108, 0); c.line_to(-58, 0); c.stroke()
    c.set_line_width(5); c.set_source_rgba(*renk('ffd8a0', 0.85))
    for x, y in ((92, 0), (16, 84), (16, -84), (-40, 58), (-40, -58)): c.move_to(-54, 0); c.line_to(x, y); c.stroke()


def goz_(c):
    isima(c, 60, 118, 'ff7ae0', 0.6); yuvarlak(c, 0, 0, 78, 'ffffff', 'ffe6f4', 'c890b8')
    yuvarlak(c, 22, 0, 40, 'ffb0f0', 'c03ad0', '5a1078', 4); yuvarlak(c, 30, 0, 18, '30104a', '1a0828', '0a0412', 0); parlak(c, 12, -18, 10, 6, 0.95)


SIRA = [('hucre', hucre), ('muhur', muhur), ('komur', komur), ('kaya', kaya), ('kristal', kristal),
        ('mayin', mayin), ('spor', spor), ('bomba', bomba), ('damla', damla), ('plazma', ok('d8ffff', '35e0ff', '0f6fb8', '35d8ff')),
        ('kor', ok('fff0b0', 'ff8a1e', 'b3210f', 'ff7a1e')), ('yaprak', yaprak), ('iz', cizgi_mermi), ('dil', dil_ucu), ('nisan', nisan),
        ('igne', ok('f6d8ff', 'b04bff', '4a129a', 'b45bff')), ('buz', ok('d6e4ff', '4f7bff', '1c2f9c', '4f7bff')),
        ('yumruk', yumruk), ('kiskac', kiskac), ('tohum', tohum), ('diken', diken), ('kok', kok), ('tumsek', tumsek), ('direk', direk),
        ('kartopu', kartopu), ('mermi_buz', mermi_buz), ('kese', kese), ('balon', balon), ('torpido', torpido),
        ('salya', damla_('f4ffb0', '9be02e', '2f6a1a', 'a8ff3a')), ('kirmizi', ok('ffe0d0', 'ff3b2e', '8a0a16', 'ff3b2e')),
        ('macenta', ok('ffe0fa', 'ff4ac8', '8a0f7a', 'ff4ac8')), ('altin', ok('fff8c8', 'ffc02e', 'a8641a', 'ffd23a')),
        ('beyin', top_('fff0fa', 'ff6ab0', '8a1a5a', 'ff6ab0', 'ffd0f0')), ('bal', damla_('fff0b8', 'ffa01e', '8a3a10', 'ffa82e')),
        ('buz_parca', buz_parca), ('kabuk', kabuk), ('murekkep', damla_('d0fff4', '2ec8b0', '0d4a5a', '3affd8')),
        ('mor', top_('f6e0ff', 'a04aff', '3a0d8a', 'b45bff', 'ffc8ff')), ('ari', ari), ('kizil_yaprak', kizil_yaprak),
        ('sari', ok('ffffe0', 'e8e02e', '7a7a1a', 'f0f03a')), ('goz', goz_), ('camur', damla_('d8c88a', '7a8a2e', '2f3a16', '9aa83a'))]

SATIR = (len(SIRA) + 4) // 5


def main():
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, B * 5, B * SATIR)
    for i, (_, f) in enumerate(SIRA):
        c = cairo.Context(s); c.rectangle(i % 5 * B, i // 5 * B, B, B); c.clip(); c.translate(i % 5 * B + B / 2, i // 5 * B + B / 2); c.scale(0.98, 0.98); f(c)
    a = np.frombuffer(s.get_data(), np.uint8).reshape(B * SATIR, B * 5, 4)[..., [2, 1, 0, 3]].astype(np.float32)
    k = np.maximum(a[..., 3:], 1) / 255
    a[..., :3] = np.minimum(255, a[..., :3] / k)
    im = Image.fromarray(a.astype(np.uint8), 'RGBA')
    im.save(os.path.join(KOK, 'assets/hd/hamle.png'))
    p = np.array(im.resize((32 * 5, 32 * SATIR), Image.LANCZOS))      # 8, 16 ve 32 bit görünümler: sert kenarlı piksel
    p[..., 3] = np.where(p[..., 3] > 150, 255, 0); p[p[..., 3] == 0] = 0
    Image.fromarray(p, 'RGBA').save(os.path.join(KOK, 'assets/v57/hamle_piksel.png'))


main()
