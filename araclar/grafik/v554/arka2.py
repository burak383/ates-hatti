#!/usr/bin/env python3
"""v5.54: 2. asama (bolum 12-21) arka planlari. Kullanicinin cizdigi 10 sayfa
(kaynak/arka2/b12_dusus.png ... b21_kalp.png, 1672x941; ustte sahne, altta duz zemin rengi)
v5.52 (arkaplan_v552.py) yontemiyle oyuna kazinir:
  * tum resim 426x240'a alan ortalamasiyla kucultulur (BOX; oyunda nearest), 96 renk;
  * oynanabilirlik icin hafif koyulastirilir / doygunlugu kisilir (mermi ve dusman okunsun);
  * dikissiz tekrar: [resim | aynasi] = 852 genis serit. Ayna katlama noktasinda kenarlar
    birebir tuttugu icin dikis olmaz (v5.52'deki gibi bindirmeli harman yerine; resim kenarlari
    birbirinden cok farkli oldugu icin harman hayalet gorunuyordu);
  * ustte EKSTRA satir ayna uzantisi: dikey paralaks (kamera yukselince katman asagi kayar)
    ustte bosluk acmasin diye. tscn'de katman y=-EKSTRA.
Resimde yazi yok (kenarlar kontrol edildi); siyah/zemin dolgusu altta kalir, zemin karolari ortuyor.
Her katmana tek resim yeter (tek katman, derinlik ayrimi yok): hiz (0.08, 0.06).

Cikti: assets/<tema>/bg/arka2_v554.png (+ eski dosyalara DOKUNULMAZ; geri alma sabiti
ArkaPlan.ESKI_ARKA2_V554). Bolum sahnelerini (levels/bolumN.tscn) baglar: yeni dugum
'Arka2 V554' (metadata/yeni_v554) eklenir, degisen eski katmanlara metadata/eski_v554 yazilir.
Kalanlar (hareketli): 12 meteor (kayma), 19 kablo (dikey asansor akisi).
Kullanim (repo kokunden): python3 araclar/grafik/v554/arka2.py [uret] [bagla] [onizle]
"""
import os
import re
import sys

import numpy as np
from PIL import Image, ImageFilter

KOK = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
KAYNAK = os.path.join(KOK, 'araclar/grafik/v554/kaynak/arka2')
VIEW = (426, 240)
EKSTRA = 8
RENK = 96
HIZ = (0.08, 0.06)

# bolum -> (kaynak, tema, eski katmanlar (dugum adi), koyulasma rengi, guc, parlaklik, doygunluk)
LISTE = {
    12: ('b12_dusus.png', 'dusus', ['Dusus Gok', 'Dusus Dag', 'Dusus Orman'], (30, 12, 34), .16, .82, .92),
    13: ('b13_karantina.png', 'karantina', ['Karantina Gok', 'Karantina Uzak', 'Karantina Bina', 'Karantina Kovan'], (20, 12, 36), .20, .80, .90),
    14: ('b14_kanal.png', 'kanal', ['Kanal Duvar', 'Kanal Boru'], (30, 14, 28), .20, .74, .88),
    15: ('b15_batik.png', 'batik', ['Batik Su', 'Batik Kaya'], (6, 20, 44), .16, .84, .92),
    16: ('b16_magara.png', 'magara', ['Magara Bg', 'Magara Orta'], (24, 10, 36), .20, .80, .90),
    17: ('b17_yaban.png', 'yaban', ['Yaban Gok', 'Yaban Uzak', 'Yaban Orta'], (20, 12, 40), .20, .80, .90),
    18: ('b18_kalinti.png', 'kalinti', ['Kalinti Gok', 'Kalinti Uzak', 'Kalinti Kule', 'Kalinti Orta'], (30, 14, 38), .18, .82, .92),
    19: ('b19_asansor.png', 'asansor', ['Asansor Gok', 'Asansor Yildiz', 'Asansor Gezegen'], (14, 10, 40), .18, .82, .92),
    20: ('b20_anagemi.png', 'anagemi', ['Anagemi Duvar', 'Anagemi Yapi'], (26, 10, 36), .22, .78, .88),
    21: ('b21_kalp.png', 'kalp', ['Kalp Duvar', 'Kalp Damar', 'Kalp Yapi'], (36, 6, 24), .20, .80, .90),
}
YENI_AD = 'Arka2 V554'


def isle(bolum):
    ad, tema, _, renk, guc, par, doy = LISTE[bolum]
    im = Image.open(os.path.join(KAYNAK, ad)).convert('RGB')
    im = im.resize(VIEW, Image.BOX)
    a = np.asarray(im).astype(np.float32)
    # doygunluk kis, parlaklik kis, temaya dogru koyulastir
    g = a.mean(axis=2, keepdims=True)
    a = g + (a - g) * doy
    a = a * par
    a = a * (1 - guc) + np.array(renk, np.float32) * guc
    im = Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGB')
    im = im.quantize(colors=RENK, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB')
    a = np.asarray(im)
    ust = a[:EKSTRA][::-1]                       # ustte ayna uzantisi
    a = np.concatenate([ust, a], axis=0)
    a = np.concatenate([a, a[:, ::-1]], axis=1)  # yatay ayna: dikissiz tekrar
    out = np.dstack([a, np.full(a.shape[:2], 255, np.uint8)])
    yol = os.path.join(KOK, 'assets', tema, 'bg', 'arka2_v554.png')
    Image.fromarray(out, 'RGBA').save(yol)
    return yol


NODE_RE = r'\[node name="%s" type="Sprite2D" parent="ArkaPlan"[^\n]*\]\n'


def bagla(bolum):
    ad, tema, eskiler, *_ = LISTE[bolum]
    yol = os.path.join(KOK, 'levels', 'bolum%d.tscn' % bolum)
    s = open(yol, encoding='utf-8').read()
    if YENI_AD in s:
        return False
    kid = 'a2v554_%d' % bolum
    ext = '[ext_resource type="Texture2D" path="res://assets/%s/bg/arka2_v554.png" id="%s"]\n' % (tema, kid)
    # son ext_resource satirindan sonra ekle (sub_resource'lardan once olmali)
    i = [m.end() for m in re.finditer(r'\[ext_resource [^\n]*\]\n', s)][-1]
    s = s[:i] + ext + s[i:]
    dugum = ('[node name="%s" type="Sprite2D" parent="ArkaPlan"]\ntexture = ExtResource("%s")\n'
             'position = Vector2(0, -%d)\ncentered = false\nmetadata/hiz = Vector2(%s, %s)\n'
             'metadata/yeni_v554 = true\n\n') % (YENI_AD, kid, EKSTRA, HIZ[0], HIZ[1])
    m = re.search(NODE_RE % re.escape(eskiler[0]), s)
    s = s[:m.start()] + dugum + s[m.start():]
    for e in eskiler:
        m = re.search(NODE_RE % re.escape(e), s)
        # dugum govdesinin sonuna (bos satirdan once) isaret
        son = s.index('\n\n', m.end())
        s = s[:son] + '\nmetadata/eski_v554 = true' + s[son:]
    open(yol, 'w', encoding='utf-8').write(s)
    return True


if __name__ == '__main__':
    args = set(sys.argv[1:]) or {'uret', 'bagla'}
    for b in LISTE:
        if 'uret' in args:
            print(b, isle(b))
        if 'bagla' in args:
            print(b, 'baglandi' if bagla(b) else 'zaten bagli')
