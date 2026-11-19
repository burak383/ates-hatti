"""v5.31: bölüm 1-4 ara patronları (Kaya, Tırpan, Demir Komiser, Ağır Muhafız)
yeni SD çizimleriyle ve iskeletli animasyonla.

Kullanım (bu klasörden, `sd/`):
    python3 ara_v531.py            # temel çizimler + şeritler + hasarlı haller + iskelet.json
    python3 ara_v531.py kutu DIZIN # ayrıca parça kutularını resim üzerinde çizer

Çıktı: assets/v57/patron/<kaya|tirpan|komiser|muhafiz>/ altında
 - Idle/Walk/Attack/Death + eski adlı şeritler (Attack2, Attack3, Prepare, Run,
   Jump, Fall, Aim, Ates, WalkAttack...). İskeletli oynatmada yalnız Idle'ın ilk
   karesi örgü olarak kullanılır; öbürleri `--iskeletsiz` yedeği içindir.
 - iskelet.json (kemikler + hareket; aşağıdaki tablolardan üretilir)
 - hasarlı klasörler: komiser/hasar_t, muhafiz/hasar_c | hasar_t | hasar_tc
Kaynaklar ana adaylardır; yedekler (yalnız ana aday işe yaramazsa):
 Kaya ...930820238 (2-4), Tırpan ...373023447 (3-4), Muhafız ...637055708 (3-4).

Koordinatlar: BOYUT/PARCALAR/KEMIK tabloları resmin kendi pikselindedir (sol üst
0,0); kareye `cerceve()` ofsetiyle taşınır. Hedef: oyunda KAT = 1.0.
"""
import json
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage
from sd_isle import isle, DIS
from serit_yap import karart, kutulari_ciz, hasar_yap

K = 'kaynak/2026-11-19_'
A = '../../../assets/v57/patron/'

# ad: (kaynak, hedef yükseklik [oyun pikseli], ayna, tol, zemine boyanacak kutular)
LISTE = {
    'kaya': (K + '09-39-04-sd_xl_base_1.0_0.9vae-930820238 (4-4).png', 86, False, 10,
             [(660, 630, 900, 900)]),     # sağ alttaki ayrı yeşil balçık topu silinir
    'tirpan': (K + '09-41-50-sd_xl_base_1.0_0.9vae-1087957647 (3-4).png', 124, False, 10, []),
    'komiser': (K + '09-42-46-sd_xl_base_1.0_0.9vae-1592780692 (2-4).png', 110, False, 10, []),
    'muhafiz': (K + '09-44-37-sd_xl_base_1.0_0.9vae-1647691110 (3-4).png', 120, False, 10, []),
}
# (F kare boyu, gövde merkezi x [resimde]) -> çapa (F//2, F-1), resim alt-ortada
CERCEVE = {'kaya': (104, 35), 'tirpan': (144, 44), 'komiser': (128, 34), 'muhafiz': (200, 62)}

# parça kutuları ve namlu / nokta (resmin koordinatlarında): (ad, (x, y, w, h), (nx, ny))
PARCALAR = {
    'kaya': [('EL', (58, 16, 14, 22), (68, 28))],
    'tirpan': [('KOL', (58, 52, 32, 56), (80, 100))],
    'komiser': [('TUFEK', (38, 17, 48, 28), (85, 30))],
    'muhafiz': [('TOP', (96, 26, 61, 58), (156, 38)), ('CEKIRDEK', (0, 26, 36, 36), (14, 44))],
}

# eski adlı şeritler (yedek oynatma için) ve kare sayıları
ADLAR = {
    'kaya': {'Idle': 4, 'Walk': 6, 'Run': 6, 'Attack': 6, 'Attack2': 6, 'Attack3': 6, 'Prepare': 4,
             'Jump': 6, 'Fall': 3, 'Death': 7},
    'tirpan': {'Idle': 4, 'Walk': 6, 'Attack': 6, 'Attack2': 6, 'Attack3': 6, 'Prepare': 4, 'Prepare2': 4,
               'Prepare3': 4, 'Jump': 6, 'Fall': 3, 'WalkAttack': 6, 'Death': 7},
    'komiser': {'Idle': 1, 'Aim': 1, 'Run': 10, 'Prepare2': 1, 'Jump': 1, 'Fall': 1, 'Walk': 10, 'Attack': 1,
                'Death': 7},
    'muhafiz': {'Idle': 1, 'Ates': 2, 'Prepare': 1, 'Prepare2': 1, 'Jump': 1, 'Walk': 6, 'Attack': 2,
                'Death': 7},
}


# ------------------------------------------------------------------ iskelet --

def kem(ad, ebeveyn, konum, aci, uzunluk, etki, bas_ofset=0, agirlik=1.0):
    d = {'ad': ad, 'ebeveyn': ebeveyn, 'konum': list(konum), 'aci': aci, 'uzunluk': uzunluk, 'etki': etki}
    if bas_ofset:
        d['bas_ofset'] = bas_ofset
    if agirlik != 1.0:
        d['agirlik'] = agirlik
    return d


def t(**k):
    return k


def A_(rot=None, f=1, faz=0.0, **k):
    """yürüme adım fazıyla sinüs"""
    d = {'f': f, 'k': 'a'}
    if faz:
        d['faz'] = faz
    if rot is not None:
        d['rot'] = rot
    d.update(k)
    return d


# --- KAYA (resim 72x88) ---
KAYA_KEMIK = [
    kem('kalca', '', (32, 54), 0, 30, 14, -14),
    kem('govde', 'kalca', (32, 50), -90, 30, 20),
    kem('bas', 'govde', (35, 18), -90, 14, 10),
    kem('kol_s', 'govde', (14, 26), 100, 22, 12),
    kem('yumruk_s', 'kol_s', (10, 48), 85, 20, 10),
    kem('kol_r', 'govde', (48, 28), 0, 12, 11),
    kem('yumruk_r', 'kol_r', (58, 26), 0, 14, 10),
    kem('bacak_s', 'kalca', (21, 54), 95, 31, 12, 4),
    kem('bacak_r', 'kalca', (46, 54), 85, 31, 12, 4),
]
KAYA_HAREKET = {
    'bekle': {
        'kalca': [t(sy=0.01, f=0.45), t(y=0.7, f=0.45, faz=0.25)],
        'govde': [t(sy=0.02, f=0.45, faz=0.1), t(rot=0.9, f=0.22)],
        'bas': [t(rot=2.0, f=0.3, faz=0.2), t(y=-0.8, f=0.45, faz=0.3)],
        'kol_s': t(rot=3.0, f=0.45, faz=0.15), 'kol_r': t(rot=-2.5, f=0.45, faz=0.15),
        'yumruk_s': t(rot=4.0, f=0.6, faz=0.3), 'yumruk_r': t(rot=-4.0, f=0.6, faz=0.3)},
    'yuru': {
        'kalca': [A_(y=2.6, f=2), A_(rot=2.0), t(sy=0.006, f=0.45)],
        'govde': [A_(rot=-1.8, faz=0.25), t(sy=0.014, f=0.45)],
        'bas': A_(rot=1.5, f=2, faz=0.3),
        'bacak_s': [A_(rot=20.0), A_(y=2.5, faz=0.25)],
        'bacak_r': [A_(rot=20.0, faz=0.5), A_(y=2.5, faz=0.75)],
        'kol_s': A_(rot=12.0, faz=0.5), 'kol_r': A_(rot=5.0),
        'yumruk_s': A_(rot=6.0, faz=0.65), 'yumruk_r': A_(rot=4.0, faz=0.15)},
    'hava': {'kalca': t(sy=0.05), 'bacak_s': t(rot=15.0), 'bacak_r': t(rot=-15.0),
             'kol_s': t(rot=28.0), 'kol_r': t(rot=-26.0)},
    # hazırlık: çömelip yumruğu geriye çeker (atış, sıçrama, hücum öncesi)
    'hazirla': {
        'kalca': [t(y=4.0), t(sy=-0.05)], 'govde': t(rot=-7.0), 'bas': t(rot=-4.0),
        'kol_r': t(rot=-52.0), 'yumruk_r': t(rot=-24.0), 'kol_s': t(rot=14.0),
        'bacak_s': t(rot=8.0), 'bacak_r': t(rot=-8.0)},
    # Attack: sıçrama inişinde yere çakılma
    'saldiri': {
        'kalca': [t(y=3.0), t(sy=-0.06)], 'govde': [t(rot=6.0), t(sy=-0.03)], 'bas': t(rot=7.0),
        'kol_s': t(rot=-28.0), 'kol_r': t(rot=30.0), 'yumruk_r': t(rot=10.0),
        'bacak_s': t(rot=-6.0), 'bacak_r': t(rot=6.0)},
    # Attack2: yumruk
    'saldiri2': {
        'kalca': [t(rot=4.0, x=5.0), t(y=1.5)], 'govde': [t(rot=9.0), t(x=3.0)], 'bas': t(rot=6.0, x=3.0),
        'kol_r': [t(x=9.0), t(rot=4.0)], 'yumruk_r': t(x=6.0), 'kol_s': t(rot=-26.0),
        'bacak_r': t(rot=-6.0, x=3.0)},
    # Attack3: balçık topu fırlatma
    'saldiri3': {
        'kalca': t(rot=3.0, x=3.0), 'govde': t(rot=9.0), 'bas': t(rot=6.0),
        'kol_r': t(rot=42.0), 'yumruk_r': t(rot=28.0), 'kol_s': t(rot=-14.0)},
    'isabet': {
        'kalca': [t(y=1.6, sy=-0.05, sx=0.03)], 'govde': t(rot=-4.0), 'bas': t(rot=-7.0, x=-2.0),
        'kol_s': t(rot=7.0), 'kol_r': t(rot=-7.0)},
    'olum': {
        'kalca': [t(y=18.0, sy=-0.1, rot=14.0), t(rot=5.0, f=3.0, k='y')],
        'govde': [t(rot=22.0), t(rot=6.0, f=3.4, faz=0.3, k='y')],
        'bas': [t(rot=26.0, y=7.0), t(rot=10.0, f=2.7, k='y')],
        'kol_s': [t(rot=38.0), t(rot=8.0, f=3.0, k='y')], 'kol_r': [t(rot=-50.0), t(rot=8.0, f=3.2, faz=0.4, k='y')],
        'bacak_s': t(sy=-0.3, y=-9.0, rot=12.0), 'bacak_r': t(sy=-0.3, y=-9.0, rot=-12.0)},
}
KAYA_AYAR = {'izgara': 4, 'adim_px': 52, 'adim_taban': 0.8, 'olum_sure': 1.5, 'isabet_itis': 30,
             'saldiri_hazirlik': 0.12, 'saldiri_vurus': 0.07, 'saldiri_tut': 0.15}

# --- TIRPAN (resim 89x126) ---
TIRPAN_KEMIK = [
    kem('kalca', '', (46, 74), 0, 32, 14, -16),
    kem('govde', 'kalca', (46, 70), -90, 40, 22),
    kem('bas', 'govde', (52, 38), -90, 12, 10),
    kem('anten_s', 'govde', (36, 20), -90, 10, 7),
    kem('kilic_s', 'anten_s', (36, 10), -50, 14, 7),
    kem('anten_r', 'govde', (73, 26), -90, 12, 7),
    kem('kilic_r', 'anten_r', (74, 14), -150, 22, 8),
    kem('kol_s', 'govde', (30, 42), 160, 24, 11),
    kem('pens_s', 'kol_s', (8, 52), 85, 26, 11),
    kem('kol_r', 'govde', (66, 56), 50, 26, 12),
    kem('pens_r', 'kol_r', (80, 76), 95, 24, 8),
    kem('bacak_s', 'kalca', (34, 76), 100, 48, 12, 0, 1.5),
    kem('bacak_r', 'kalca', (56, 80), 75, 44, 12, 0, 2.0),
]
TIRPAN_HAREKET = {
    'bekle': {
        'kalca': [t(sy=0.008, f=0.4), t(y=0.6, f=0.4, faz=0.25)],
        'govde': [t(sy=0.014, f=0.4, faz=0.1), t(rot=0.8, f=0.2)],
        'bas': t(rot=1.6, f=0.3, faz=0.2),
        'kilic_s': t(rot=6.0, f=0.35), 'kilic_r': t(rot=-6.0, f=0.35, faz=0.3),
        'anten_s': t(rot=2.0, f=0.35, faz=0.2), 'anten_r': t(rot=-2.0, f=0.35, faz=0.5),
        'kol_s': t(rot=2.5, f=0.4, faz=0.15), 'kol_r': t(rot=-2.5, f=0.4, faz=0.15),
        'pens_s': t(rot=3.0, f=0.5, faz=0.3), 'pens_r': t(rot=-3.0, f=0.5, faz=0.3)},
    'yuru': {
        'kalca': [A_(y=2.0, f=2), A_(rot=1.8), t(sy=0.006, f=0.45)],
        'govde': [A_(rot=-1.4, faz=0.25), t(sy=0.012, f=0.45)],
        'bacak_s': [A_(rot=16.0), A_(y=2.5, faz=0.25)],
        'bacak_r': [A_(rot=16.0, faz=0.5), A_(y=2.5, faz=0.75)],
        'kol_s': A_(rot=8.0, faz=0.5), 'kol_r': A_(rot=8.0),
        'kilic_s': A_(rot=7.0, f=2), 'kilic_r': A_(rot=-7.0, f=2, faz=0.25)},
    'yuru2': {   # WalkAttack: yürürken tırpan koluyla savurur
        'kol_r': A_(rot=42.0, f=1, faz=0.1), 'pens_r': A_(rot=18.0, f=1, faz=0.25),
        'kilic_r': A_(rot=-14.0, f=1, faz=0.4), 'govde': A_(rot=3.0, f=1, faz=0.1)},
    'hava': {'kalca': t(sy=0.05), 'bacak_s': t(rot=12.0), 'bacak_r': t(rot=-12.0),
             'kol_s': t(rot=18.0), 'kol_r': t(rot=-22.0), 'kilic_s': t(rot=10.0), 'kilic_r': t(rot=-10.0)},
    # Prepare: tırpan kolu başın üstüne kalkar
    'hazirla': {
        'kol_r': t(rot=-72.0), 'pens_r': t(rot=-14.0), 'kilic_r': t(rot=-22.0), 'anten_r': t(rot=-8.0),
        'kol_s': t(rot=22.0), 'govde': t(rot=-5.0), 'kalca': t(y=2.0)},
    # Prepare2: sıçrama öncesi çömelme
    'hazirla2': {
        'kalca': [t(y=9.0), t(sy=-0.1)], 'govde': t(rot=-3.0), 'bacak_s': [t(sy=-0.2), t(rot=-9.0)],
        'bacak_r': [t(sy=-0.2), t(rot=9.0)], 'kol_s': t(rot=14.0), 'kol_r': t(rot=-14.0),
        'kilic_s': t(rot=-8.0), 'kilic_r': t(rot=8.0)},
    # Prepare3: iki kol havada (kristal yağmuru öncesi)
    'hazirla3': {
        'kol_s': t(rot=48.0), 'pens_s': t(rot=14.0), 'kol_r': t(rot=-70.0), 'pens_r': t(rot=-14.0),
        'govde': t(rot=-3.0), 'kalca': t(y=2.0), 'kilic_s': t(rot=-14.0), 'kilic_r': t(rot=14.0)},
    # Attack: süpürme (kol yukarıdan öne-aşağı)
    'saldiri': {
        'kol_r': t(rot=30.0), 'pens_r': t(rot=12.0), 'kilic_r': t(rot=10.0), 'govde': t(rot=8.0),
        'kalca': t(x=3.0, y=2.0), 'kol_s': t(rot=-12.0)},
    # Attack3: iki kol yere çakılır
    'saldiri3': {
        'kol_s': t(rot=-28.0), 'pens_s': t(rot=-8.0), 'kol_r': t(rot=32.0), 'pens_r': t(rot=14.0),
        'govde': t(rot=6.0), 'kalca': [t(y=4.0), t(sy=-0.04)]},
    'isabet': {
        'kalca': t(y=1.6, sy=-0.05, sx=0.03), 'govde': t(rot=-3.0), 'bas': t(rot=-5.0, x=-2.0),
        'kol_s': t(rot=6.0), 'kol_r': t(rot=-6.0)},
    'olum': {
        'kalca': [t(y=26.0, sy=-0.12, rot=10.0), t(rot=4.0, f=3.0, k='y')],
        'govde': [t(rot=18.0), t(rot=5.0, f=3.4, faz=0.3, k='y')],
        'bas': [t(rot=22.0, y=6.0), t(rot=8.0, f=2.7, k='y')],
        'kol_s': [t(rot=30.0), t(rot=8.0, f=3.0, k='y')], 'kol_r': [t(rot=-34.0), t(rot=8.0, f=3.2, faz=0.4, k='y')],
        'bacak_s': t(sy=-0.35, y=-10.0, rot=14.0), 'bacak_r': t(sy=-0.35, y=-10.0, rot=-14.0),
        'kilic_s': t(rot=30.0), 'kilic_r': t(rot=-30.0)},
}
TIRPAN_AYAR = {'izgara': 4, 'adim_px': 46, 'adim_taban': 0.7, 'olum_sure': 1.6, 'isabet_itis': 24,
               'saldiri_hazirlik': 0.1, 'saldiri_vurus': 0.07, 'saldiri_tut': 0.2}

# --- KOMISER (resim 86x111) ---
KOMISER_KEMIK = [
    kem('kalca', '', (32, 50), 0, 26, 14, -12),
    kem('govde', 'kalca', (32, 48), -90, 34, 20),
    kem('bas', 'govde', (35, 14), -90, 12, 9),
    kem('sirt', 'govde', (12, 20), 90, 18, 12),
    kem('tufek', 'govde', (38, 31), 0, 48, 13),
    kem('kol_s', 'govde', (26, 42), 180, 22, 8),
    kem('bacak_s', 'kalca', (24, 52), 92, 52, 8),
    kem('bacak_r', 'kalca', (37, 52), 88, 40, 7),
]
KOMISER_HAREKET = {
    'bekle': {
        'kalca': [t(sy=0.008, f=0.5), t(y=0.6, f=0.5, faz=0.25)],
        'govde': [t(sy=0.014, f=0.5, faz=0.1), t(rot=0.7, f=0.25)],
        'bas': [t(rot=1.2, f=0.3, faz=0.2), t(y=-0.5, f=0.5, faz=0.3)],
        'tufek': [t(rot=-1.6, f=0.5, faz=0.2), t(y=0.6, f=0.5, faz=0.45)],
        'sirt': t(rot=1.2, f=0.4, faz=0.2), 'kol_s': t(rot=2.0, f=0.5, faz=0.2)},
    'yuru': {
        'kalca': [A_(y=2.4, f=2), A_(rot=1.8), t(sy=0.006, f=0.45)],
        'govde': [A_(rot=-1.2, faz=0.25), t(rot=3.0)],
        'bas': A_(rot=1.2, f=2, faz=0.3), 'tufek': [A_(y=1.0, f=2, faz=0.2), A_(rot=1.5, f=2)],
        'sirt': A_(rot=2.0, f=2, faz=0.4),
        'bacak_s': [A_(rot=8.0), A_(y=1.8, faz=0.25)],
        'bacak_r': [A_(rot=8.0, faz=0.5), A_(y=1.8, faz=0.75)],
        'kol_s': A_(rot=9.0, faz=0.5)},
    'hava': {'kalca': t(sy=0.04), 'bacak_s': t(rot=10.0), 'bacak_r': t(rot=-10.0), 'kol_s': t(rot=-14.0),
             'tufek': t(rot=-3.0)},
    # nişan: tüfek hafifçe kalkar, gövde geriye yaslanır
    'nisan': {'tufek': [t(rot=-3.5), t(x=1.0)], 'govde': t(rot=-2.0), 'bas': t(rot=-1.5)},
    # Prepare2: koşu / sıçrama öncesi öne eğilip çömelme
    'hazirla2': {
        'kalca': [t(y=3.5), t(sy=-0.05)], 'govde': t(rot=7.0), 'bas': t(rot=3.0),
        'bacak_s': t(rot=-8.0), 'bacak_r': t(rot=8.0), 'tufek': t(rot=3.0)},
    'saldiri': {'tufek': t(rot=-4.0, x=-3.0), 'govde': t(rot=-3.0), 'kalca': t(x=-2.0)},
    'isabet': {
        'kalca': t(y=1.6, sy=-0.05, sx=0.03), 'govde': t(rot=-4.0), 'bas': t(rot=-6.0, x=-2.0),
        'tufek': t(rot=3.0)},
    'olum': {
        'kalca': [t(y=16.0, sy=-0.1, rot=12.0), t(rot=5.0, f=3.0, k='y')],
        'govde': [t(rot=20.0), t(rot=6.0, f=3.4, faz=0.3, k='y')],
        'bas': [t(rot=26.0, y=6.0), t(rot=9.0, f=2.7, k='y')],
        'tufek': [t(rot=-30.0), t(rot=8.0, f=3.2, faz=0.4, k='y')], 'sirt': t(rot=18.0),
        'kol_s': [t(rot=34.0), t(rot=8.0, f=3.0, k='y')],
        'bacak_s': t(sy=-0.3, y=-8.0, rot=12.0), 'bacak_r': t(sy=-0.3, y=-8.0, rot=-12.0)},
}
KOMISER_AYAR = {'izgara': 4, 'adim_px': 50, 'adim_taban': 0.8, 'olum_sure': 1.5, 'isabet_itis': 26,
                'saldiri_hazirlik': 0.1, 'saldiri_vurus': 0.06, 'saldiri_tut': 0.1}

# --- MUHAFIZ (resim 157x121) ---
MUHAFIZ_KEMIK = [
    kem('kalca', '', (50, 84), 0, 90, 16, -40),
    kem('govde', 'kalca', (50, 80), -90, 60, 34),
    kem('top_ust', 'govde', (96, 38), 0, 56, 10),
    kem('top_alt', 'govde', (92, 68), 0, 62, 14),
    kem('cekirdek', 'govde', (14, 44), 90, 12, 14),
    kem('bacak_s', 'kalca', (30, 84), 90, 34, 14),
    kem('bacak_r', 'kalca', (74, 86), 90, 32, 14),
]
MUHAFIZ_HAREKET = {
    'bekle': {
        'kalca': [t(sy=0.008, f=0.4), t(y=0.5, f=0.4, faz=0.25)],
        'govde': [t(sy=0.012, f=0.4, faz=0.1), t(rot=0.5, f=0.2)],
        'top_ust': t(rot=0.9, f=0.35, faz=0.2), 'top_alt': t(rot=-0.9, f=0.3, faz=0.5),
        'cekirdek': [t(sx=0.04, sy=0.04, f=0.8)]},
    'yuru': {
        'kalca': [A_(y=2.8, f=2), A_(rot=1.6), t(sy=0.006, f=0.45)],
        'govde': [A_(rot=-1.0, faz=0.25), t(sy=0.01, f=0.45)],
        'top_ust': A_(rot=1.2, f=2, faz=0.3), 'top_alt': A_(rot=-1.2, f=2, faz=0.3),
        'cekirdek': t(sx=0.05, sy=0.05, f=1.4),
        'bacak_s': [A_(rot=11.0), A_(y=3.0, faz=0.25)],
        'bacak_r': [A_(rot=11.0, faz=0.5), A_(y=3.0, faz=0.75)]},
    'hava': {'kalca': t(sy=0.03), 'bacak_s': t(rot=10.0), 'bacak_r': t(rot=-10.0),
             'top_ust': t(rot=-2.0), 'top_alt': t(rot=2.0)},
    # nişan (Ates): namlular hafifçe kalkar, gövde geriye çöker
    'nisan': {'top_ust': [t(rot=-3.5), t(x=-1.5)], 'top_alt': [t(rot=-2.5), t(x=-1.5)],
              'govde': t(rot=-1.2), 'kalca': t(x=-1.5)},
    # Prepare: sıçrama / hücum öncesi çöküp siper alma
    'hazirla': {'kalca': [t(y=6.0), t(sy=-0.07)], 'govde': t(rot=1.5),
                'bacak_s': [t(sy=-0.12), t(rot=-5.0)], 'bacak_r': [t(sy=-0.12), t(rot=5.0)],
                'top_ust': t(rot=3.5), 'top_alt': t(rot=3.0)},
    'saldiri': {'top_ust': t(rot=-3.0, x=-2.0), 'top_alt': t(rot=-2.0, x=-2.0), 'kalca': t(x=-2.0)},
    'isabet': {'kalca': t(y=1.4, sy=-0.04, sx=0.02), 'govde': t(rot=-1.6), 'top_ust': t(rot=2.0),
               'top_alt': t(rot=-2.0)},
    'olum': {
        'kalca': [t(y=24.0, sy=-0.12, rot=8.0), t(rot=3.0, f=3.0, k='y')],
        'govde': [t(rot=8.0), t(rot=3.0, f=3.4, faz=0.3, k='y')],
        'top_ust': [t(rot=14.0, y=8.0), t(rot=3.0, f=2.7, k='y')], 'top_alt': [t(rot=10.0, y=6.0), t(rot=3.0, f=2.9, k='y')],
        'cekirdek': t(sx=-0.3, sy=-0.3),
        'bacak_s': t(sy=-0.35, y=-10.0, rot=9.0), 'bacak_r': t(sy=-0.35, y=-10.0, rot=-9.0)},
}
MUHAFIZ_AYAR = {'izgara': 4, 'adim_px': 56, 'adim_taban': 0.9, 'olum_sure': 1.7, 'isabet_itis': 14,
                'saldiri_hazirlik': 0.1, 'saldiri_vurus': 0.06, 'saldiri_tut': 0.1}

ISKELET = {
    'kaya': (KAYA_KEMIK, KAYA_HAREKET, KAYA_AYAR, 'Kaya'),
    'tirpan': (TIRPAN_KEMIK, TIRPAN_HAREKET, TIRPAN_AYAR, 'Tırpan'),
    'komiser': (KOMISER_KEMIK, KOMISER_HAREKET, KOMISER_AYAR, 'Demir Komiser'),
    'muhafiz': (MUHAFIZ_KEMIK, MUHAFIZ_HAREKET, MUHAFIZ_AYAR, 'Ağır Muhafız'),
}


def iskelet_yaz(ad, o):
    kemik, hareket, ayar, baslik = ISKELET[ad]
    kl = []
    for k in kemik:
        d = dict(k)
        d['konum'] = [k['konum'][0] + o[0], k['konum'][1] + o[1]]
        kl.append(d)
    j = {'_aciklama': '%s: iskeletli animasyon (game/iskelet_serit.gd); ara_v531.py uretir. Konumlar kare '
                      'resmindeki px; aci 0=sag 90=asagi.' % baslik,
         'kare_ad': 'Idle', 'kare_i': 0}
    j.update(ayar)
    j['kemikler'] = kl
    j['hareket'] = hareket
    yol = A + ad + '/iskelet.json'
    with open(yol, 'w') as f:
        json.dump(j, f, ensure_ascii=False, indent=1)
    return yol


# ------------------------------------------------------------------- resim --

def temel(ad):
    kaynak, h, ayna, tol, boya = LISTE[ad]
    src = kaynak
    if boya:
        a = np.array(Image.open(kaynak).convert('RGB'))
        for (x0, y0, x1, y1) in boya:
            a[y0:y1, x0:x1] = a[5, 5]
        src = '/tmp/_ara_v531_%s.png' % ad
        Image.fromarray(a).save(src)
    cik = ad + '.png'
    isle(src, cik, 200, ayna, renk=48, tol=tol, golgeli=True)
    g = max(16, int(round(200 * (h / float(Image.open(cik).height)))))
    isle(src, cik, g, ayna, renk=48, tol=tol, golgeli=True)
    return Image.open(cik).convert('RGBA')


def cerceve(ad, art):
    F, gx = CERCEVE[ad]
    w, h = art.size
    capa = (F // 2, F - 1)
    o = (F // 2 - gx, F - 1 - h)
    assert o[0] >= 0 and o[0] + w <= F, (ad, o, w, F)
    return F, capa, o


def kare_resmi(art, F, o):
    f = Image.new('RGBA', (F, F), (0, 0, 0, 0))
    f.alpha_composite(art, o)
    return f


def sirala(f, n):
    s = Image.new('RGBA', (f.width * n, f.height), (0, 0, 0, 0))
    for i in range(n):
        s.alpha_composite(f, (i * f.width, 0))
    return s


def seritleri_yaz(klasor, f, adlar_kare):
    """f: Idle'ın ilk karesi (RGBA F x F). adlar_kare: {ad: kare sayısı}."""
    os.makedirs(klasor, exist_ok=True)
    F = f.width
    for ad, n in adlar_kare.items():
        if ad == 'Death':
            s = Image.new('RGBA', (F * 7, F), (0, 0, 0, 0))
            for i in range(7):
                k = karart(f, 1.0 - i * 0.09, 1.0 if i < 4 else 1.0 - (i - 3) * 0.25)
                s.alpha_composite(k, (i * F + [0, 2, -2, 3, -3, 1, 0][i], min(i * 2, 12)))
            s.save(os.path.join(klasor, 'Death.png'))
        else:
            sirala(f, n).save(os.path.join(klasor, ad + '.png'))


# ------------------------------------------------------------ hasarlı haller --

def sil(art, kutular, kor=None, tohum=3):
    """Kutulardaki pikselleri siler (x0, y0, x1, y1; x1/y1 dahil değil); kalan
    şeklin kesik kenarına koyu dış çizgi çeker, `kor` ise kenarda kızgın pikseller."""
    import random
    rnd = random.Random(tohum)
    a = np.array(art)
    m = np.zeros(a.shape[:2], bool)
    for (x0, y0, x1, y1) in kutular:
        m[y0:y1, x0:x1] = True
    silinen = m & (a[..., 3] > 0)
    a[m] = 0
    kalan = a[..., 3] > 0
    kenar = ndimage.binary_dilation(silinen, structure=[[0, 1, 0], [1, 1, 1], [0, 1, 0]]) & kalan
    a[kenar] = list(DIS) + [255]
    if kor:
        ys, xs = np.nonzero(ndimage.binary_erosion(kalan) & ndimage.binary_dilation(kenar, iterations=2))
        for _ in range(kor):
            i = rnd.randrange(len(xs))
            a[ys[i], xs[i]] = [255, 150, 60, 255]
    return Image.fromarray(a, 'RGBA')


def hasarli(ad, art, **kw):
    """Parçası kopmuş hal: önce `sil`, sonra kararma / çatlak (hasar_yap)."""
    gecici = '/tmp/_ara_v531_hasar_%s.png' % ad
    art.save(gecici)
    sondur = kw.get('sondur', ())
    kizart = kw.get('kizart', ())
    catlak = kw.get('catlak', 6)
    cik = gecici + '.out.png'
    hasar_yap(gecici, cik, sondur=sondur, kizart=kizart, catlak=catlak, tohum=kw.get('tohum', 1))
    return Image.open(cik).convert('RGBA')


def hasar_komiser(art):
    """hasar_t: tüfek yok (eller boş, kesik namlu kıvılcımı)."""
    k = sil(art, [(47, 12, 90, 47)], kor=6)
    return hasarli('komiser', k, sondur=[(36, 24, 16, 20)], catlak=4)


def hasar_muhafiz(art, top, cek):
    k = art
    if top:
        k = sil(k, [(99, 24, 160, 53), (96, 54, 160, 88)], kor=7)
        k = hasarli('muhafiz_t', k, sondur=[(88, 24, 14, 24), (86, 54, 14, 32)], catlak=4, tohum=2)
    if cek:
        k = hasarli('muhafiz_c', k, sondur=[(0, 24, 36, 40)], catlak=8, tohum=5)
    return k


def hepsi(kutu_dizin=None):
    sonuc = {}
    for ad in LISTE:
        art = temel(ad)
        F, capa, o = cerceve(ad, art)
        f = kare_resmi(art, F, o)
        seritleri_yaz(A + ad, f, ADLAR[ad])
        iskelet_yaz(ad, o)
        sonuc[ad] = (art, F, capa, o)
        print(ad, 'boy', art.size, 'F', F, 'capa', capa, 'ofset', o)
    # hasarlı haller
    art, F, capa, o = sonuc['komiser']
    h = hasar_komiser(art)
    h.save('komiser_hasar_t.png')
    seritleri_yaz(A + 'komiser/hasar_t', kare_resmi(h, F, o), ADLAR['komiser'])
    art, F, capa, o = sonuc['muhafiz']
    for ek, top, cek in (('t', True, False), ('c', False, True), ('tc', True, True)):
        h = hasar_muhafiz(art, top, cek)
        h.save('muhafiz_hasar_%s.png' % ek)
        seritleri_yaz(A + 'muhafiz/hasar_' + ek, kare_resmi(h, F, o), ADLAR['muhafiz'])
    # parça kutuları: betiğe yazılacak değerler
    for ad, (art, F, capa, o) in sonuc.items():
        gx = CERCEVE[ad][1]
        h = art.height
        for n, k, m in PARCALAR[ad]:
            print('  %s %s: ayaga gore Rect2(%d, %d, %d, %d) nokta (%d, %d) | kare Rect2(%d, %d, %d, %d)' % (
                ad, n, k[0] - gx, k[1] - h, k[2], k[3], m[0] - gx, m[1] - h,
                k[0] + o[0], k[1] + o[1], k[2], k[3]))
        if kutu_dizin:
            kutulari_ciz(ad + '.png', kutu_dizin + '/kk_' + ad + '.png', F, o,
                         [(n[:4], (k[0] + o[0], k[1] + o[1], k[2], k[3]), (m[0] + o[0], m[1] + o[1]))
                          for n, k, m in PARCALAR[ad]], capa)
    return sonuc


if __name__ == '__main__':
    if len(sys.argv) > 2 and sys.argv[1] == 'kutu':
        os.makedirs(sys.argv[2], exist_ok=True)
        hepsi(sys.argv[2])
    else:
        hepsi()
