"""Düşen eşyalar (oyun/mekanik/dusen_esya.gd): sağlık çantası, kask, kredi -> assets/hd/esya.webp. Hücre 20 birim, 16 piksel/birim.

   python3 araclar/grafik/hd_oto/esya.py"""
import math
import os

import cairocffi as cairo
import cv2
import numpy as np

K, H = 16, 20
CIKTI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'assets', 'hd', 'esya.webp')
KOYU = '#120c18'


def renk(s, a=1.0):
    return tuple(int(s[i:i + 2], 16) / 255 for i in (1, 3, 5)) + (a,)


class Tuval:
    def __init__(s):
        s.f = cairo.ImageSurface(cairo.FORMAT_ARGB32, H * K, H * K)
        s.c = cairo.Context(s.f)
        s.c.scale(K, K)
        s.c.set_line_join(cairo.LINE_JOIN_ROUND)
        s.c.set_line_cap(cairo.LINE_CAP_ROUND)

    def yol(s, *p, kapa=True):
        s.c.new_path()
        s.c.move_to(*p[0])
        for q in p[1:]:
            (s.c.line_to if len(q) == 2 else s.c.curve_to)(*q)
        if kapa:
            s.c.close_path()

    def kose(s, x, y, w, h, r):
        s.c.new_path()
        for cx, cy, a in ((x + w - r, y + r, -.5), (x + w - r, y + h - r, 0), (x + r, y + h - r, .5), (x + r, y + r, 1)):
            s.c.arc(cx, cy, r, a * math.pi, (a + .5) * math.pi)
        s.c.close_path()

    def dol(s, renkler, a, b, cizgi=0.0, r=None):
        g = cairo.RadialGradient(*a, 0, *b, r) if r else cairo.LinearGradient(*a, *b)
        for i, v in enumerate(renkler):
            g.add_color_stop_rgba(i / (len(renkler) - 1), *(renk(v) if isinstance(v, str) else renk(*v)))
        s.c.set_source(g)
        s.c.fill_preserve() if cizgi else s.c.fill()
        if cizgi:
            s.ciz(KOYU, cizgi)

    def ciz(s, v, kalin, a=1.0):
        s.c.set_source_rgba(*renk(v, a))
        s.c.set_line_width(kalin)
        s.c.stroke()

    def ver(s):
        a = np.frombuffer(bytes(s.f.get_data()), np.uint8).reshape(H * K, H * K, 4).astype(np.float32)
        a = a.copy()
        a[..., :3] = np.clip(a[..., :3] * 255 / np.maximum(a[..., 3:], 1), 0, 255)
        return a.astype(np.uint8)


def kalp(t, x, y, b):
    t.yol((x, y + .95 * b), (x - .35 * b, y + .6 * b, x - b, y + .2 * b, x - b, y - .3 * b), (x - b, y - .95 * b, x - .2 * b, y - 1.0 * b, x, y - .4 * b),
          (x + .2 * b, y - 1.0 * b, x + b, y - .95 * b, x + b, y - .3 * b), (x + b, y + .2 * b, x + .35 * b, y + .6 * b, x, y + .95 * b))


def saglik():
    t = Tuval()
    t.kose(7.2, 1.9, 5.6, 4, 1.3)
    t.ciz(KOYU, 2.3)
    t.kose(7.2, 1.9, 5.6, 4, 1.3)
    t.ciz('#d23a3e', 1.3)
    t.kose(1.6, 4.4, 16.8, 13.4, 2.2)
    t.dol(['#fbfdff', '#cdd6e4', '#8390a8'], (0, 4), (0, 18), .8)
    t.kose(2.4, 5.2, 15.2, 2.2, 1.1)
    t.dol([('#ffffff', .85), ('#ffffff', 0.0)], (0, 5), (0, 7.4))
    for x in (1.6, 15.2):
        for y in (4.4, 14.6):
            t.kose(x, y, 3.2, 3.2, .9)
            t.dol(['#ff7a70', '#c8262e', '#7c1220'], (x, y), (x + 3, y + 3.2), .5)
            t.c.arc(x + 1.6, y + 1.6, .42, 0, 7)
            t.dol(['#ffe0d8', '#8c2a30'], (x + 1, y + 1), (x + 2, y + 2.2))
    t.c.arc(10, 11.2, 4.7, 0, 7)
    t.dol(['#ffffff', '#e6ecf5'], (0, 6.5), (0, 16), .55)
    kalp(t, 10, 11.5, 3.2)
    t.dol(['#ff6a66', '#e0232e', '#96101f'], (0, 8), (0, 15), .45)
    t.yol((8.0, 10.6), (8.0, 9.7, 8.7, 9.4, 9.1, 9.7), kapa=False)
    t.ciz('#ffd6d0', .55, .9)
    return t.ver()


def kask():
    t = Tuval()
    for s in (-1, 1):
        t.kose(10 + s * 7.6 - 1.4, 8.2, 2.8, 5, 1.2)
        t.dol(['#f05a50', '#a01c28'], (0, 8), (0, 13), .6)
    t.yol((2.6, 10.6), (2.6, 4.4, 6.2, 1.6, 10, 1.6), (13.8, 1.6, 17.4, 4.4, 17.4, 10.6), (17.4, 14.6, 15.2, 17.2, 12.6, 18.2), (7.4, 18.2), (4.8, 17.2, 2.6, 14.6, 2.6, 10.6))
    t.dol(['#6fb0ff', '#2a62d8', '#122a78'], (7, 1.6), (12, 18), .8)
    t.c.save()
    t.yol((2.9, 10.6), (2.9, 4.6, 6.4, 1.9, 10, 1.9), (13.6, 1.9, 17.1, 4.6, 17.1, 10.6))
    t.c.clip()
    for x, w, r in ((6.9, 6.2, ['#ff5a50', '#c01c2a']), (8.6, 2.8, ['#ffffff', '#c6d0e0'])):
        t.yol((x, 1), (x + w, 1), (x + w + .5, 9), (x - .5, 9))
        t.dol(r, (0, 1.6), (0, 8.5))
    t.c.restore()
    t.yol((4.6, 5.8), (5.2, 4.2, 6.0, 3.4, 6.5, 3.1), kapa=False)
    t.ciz('#d6eaff', .8, .85)
    t.yol((3.9, 9.6), (3.9, 7.6, 6.5, 7.0, 10, 7.0), (13.5, 7.0, 16.1, 7.6, 16.1, 9.6), (16.1, 12.4, 14, 13.8, 12.2, 13.8), (7.8, 13.8), (6, 13.8, 3.9, 12.4, 3.9, 9.6))
    t.dol(['#3c4a66', '#0c1120', '#05070e'], (0, 7), (0, 14), .7)
    t.yol((5.2, 9.7), (5.4, 8.5, 7.4, 8.1, 9, 8.0), (8.2, 9.2, 7.6, 10.6, 7.3, 11.9), (6, 11.7, 5.1, 10.8, 5.2, 9.7))
    t.dol([('#a8d4ff', .95), ('#4c7cc0', .15)], (5, 8), (8, 12))
    t.kose(7.6, 14.2, 4.8, 3.2, .9)
    t.dol(['#eef3fa', '#8f9bb0'], (0, 14), (0, 17.4), .5)
    for x in (9, 10, 11):
        t.yol((x, 15), (x, 16.6), kapa=False)
        t.ciz('#2a3040', .4)
    return t.ver()


def kredi():
    t = Tuval()
    def sekiz(r, y=10.0):
        return [(10 + r * math.cos((i + .5) * math.pi / 4), y + r * math.sin((i + .5) * math.pi / 4)) for i in range(8)]
    t.yol(*sekiz(8.7, 10.9))                              # kalınlık
    t.dol(['#a85c0c', '#5a2c06'], (0, 6), (0, 19), .8)
    t.yol(*sekiz(8.7, 9.6))
    t.dol(['#fff0a8', '#ffc83a', '#d88a12'], (4, 2), (15, 18), .7)
    t.yol(*sekiz(6.9, 9.6))
    t.dol(['#c47a10', '#f0aa28', '#ffd65c'], (4, 3), (15, 17), .35)
    p = sekiz(6.2, 9.6)
    t.yol(*p)
    t.dol(['#ffe27a', '#f7b42c', '#d98c14'], (5, 4), (14, 16))
    # damga: çift ok
    for i, dy in enumerate((-2.1, 1.5)):
        for ton, k, kay in (('#8a4a08', 1.9, .35), ('#fff3b8', 1.5, 0)):
            t.yol((6.9, 10.7 + dy + kay), (10, 7.9 + dy + kay), (13.1, 10.7 + dy + kay), kapa=False)
            t.ciz(ton, k)
    t.yol((3.6, 8.2), (6.4, 3.2), kapa=False)
    t.ciz('#ffffff', .7, .9)
    t.c.arc(7.6, 2.75, .4, 0, 7)
    t.dol(['#ffffff', '#ffffff'], (0, 0), (1, 1))
    return t.ver()


if __name__ == '__main__':
    o = np.hstack([saglik(), kask(), kredi()])
    cv2.imwrite(CIKTI, o, [cv2.IMWRITE_WEBP_QUALITY, 96])
    from kahraman_atlas import HD, ice_aktar
    ice_aktar(CIKTI, HD + 'menu/asker.webp.import')
