"""v5.16: açık hava bölümlerinin arka planları (5, 6, 7-8, 9, 12, 13, 17, 18).
Kaynaklar: kaynak/2026-11-11_* (SDXL + pixel-art-xl). Her tema bir tarif
listesi: (hedef dosya, tür, kaynak adı, sıra 1-4, kesim kutusu, boyut, ek).
Çalıştır:  python3 arkaplan_v516.py buzul      (katmanları yazar)
           python3 arkaplan_v516.py buzul onizle (yazmadan önizleme PNG'si)
Eski katmanlar ilk yazışta <tema>/bg/eski/ altına alınır."""
import os, sys, shutil
import numpy as np
from PIL import Image
from arkaplan import opak, saydam, _yerlestir

A = '../../../assets/'
SEED = {}
for l in open(os.path.join(os.path.dirname(__file__), 'kaynak_v516.txt')):
    t, s, ad = l.split()
    SEED[ad] = 'kaynak/2026-11-11_%s-sd_xl_base_1.0_0.9vae-%s (%%d-4).png' % (t, s)


def K(ad, i):
    return SEED[ad] % i


def bosluklu(parcalar, boyut):
    """Saydam parçaları (PIL, x) bir şeride dizer."""
    c = Image.new('RGBA', boyut, (0, 0, 0, 0))
    for p, x in parcalar:
        c.alpha_composite(p, (x, boyut[1] - p.height))
    return c


def ton(im, renk, guc):
    a = np.asarray(im.convert('RGBA')).astype(np.float32)
    a[..., :3] = a[..., :3] * (1 - guc) + np.array(renk, np.float32) * guc
    return Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGBA')


TARIF = {}
ONIZLE = {}     # tema -> [(bölge adı, [(dosya, y), ...])]


def yaz(tema, kayit, onizle=False):
    d = A + tema + '/bg/'
    out = {}
    for ad, im in kayit.items():
        out[ad] = im
        if not onizle:
            os.makedirs(d + 'eski', exist_ok=True)
            if os.path.exists(d + ad + '.png') and not os.path.exists(d + 'eski/' + ad + '.png'):
                shutil.copy(d + ad + '.png', d + 'eski/' + ad + '.png')
            im.save(d + ad + '.png')
    # önizleme: her bölge 426x240, kamera 0 ve 300 px ileride
    W, H = 426, 240
    bolgeler = ONIZLE[tema]
    sayfa = Image.new('RGB', (W * 2 + 4, (H + 4) * len(bolgeler)), (255, 0, 255))
    for bi, (bad, katmanlar) in enumerate(bolgeler):
        for ki, camx in enumerate((0, 300)):
            c = Image.new('RGBA', (W, H), (0, 0, 0, 255))
            for ad, y, hiz in katmanlar:
                im = out.get(ad) or Image.open(d + ad + '.png').convert('RGBA')
                kay = int(camx * hiz) % im.width
                for x in range(-kay, W, im.width):
                    c.alpha_composite(im, (x, y))
            sayfa.paste(c.convert('RGB'), (ki * (W + 4), bi * (H + 4)))
    sayfa = sayfa.resize((sayfa.width * 2, sayfa.height * 2), Image.NEAREST)
    sayfa.save('/tmp/claude-0/-home-claude/c5bf1095-5bb8-53fa-acbe-7ba80bd1342c/scratchpad/onizle_%s.png' % tema)


def bos(boyut):
    return Image.new('RGBA', boyut, (0, 0, 0, 0))


def kucuk(im, oran):
    return im.resize((max(1, int(im.width * oran)), max(1, int(im.height * oran))), Image.NEAREST)


def beyaz_sil(im, esik=222):
    """Kesimden artan beyaz kırıntıları (yaprak arası, kenar) saydam yapar."""
    a = np.asarray(im.convert('RGBA')).copy()
    m = (a[..., :3].min(axis=2) > esik)
    a[m, 3] = 0
    return Image.fromarray(a, 'RGBA')


B = (255, 255, 255)
GECE = (40, 50, 110)
TAM = (0, 0, 1344, 757)

# ------------------------------------------------------------- 5 BUZUL ----
ONIZLE['buzul'] = [('kar', [('kar_gok', 0, 0), ('kar_dag', 52, .05), ('kar_kaya', 104, .14), ('kar_agac', 92, .3)]),
                   ('pist', [('pist_gok', 0, 0), ('pist_hangar', 84, .1)])]


def buzul(onizle=False):
    k = {}
    k['kar_gok'] = opak(K('b5_gok', 3), TAM, (426, 240))
    k['kar_dag'] = ton(saydam(K('b5_dag', 2), (0, 0, 1344, 610), (512, 170), zemin_tol=60), GECE, .38)
    k['kar_kaya'] = ton(saydam(K('b5_kaya', 2), (0, 125, 1344, 492), (512, 140), zemin_tol=30, zemin=B), GECE, .3)
    ag = saydam(K('b5_agac', 1), (0, 180, 1344, 663), (298, 107), zemin_tol=40)
    k['kar_agac'] = ton(_yerlestir(ag, (298, 153)), GECE, .45)
    k['pist_gok'] = opak(K('b5_gok', 2), TAM, (426, 240))
    us = saydam(K('b5_hangar', 4), (300, 420, 1130, 745), (230 - 32, 90), zemin_tol=30, zemin=B, tum_kenar=True)
    k['pist_hangar'] = ton(bosluklu([(us, 60)], (426, 90)), GECE, .25)
    yaz('buzul', k, onizle)


# --------------------------------------------------------------- 6 ÇÖL ----
ONIZLE['col'] = [('col', [('col_gok', 0, 0), ('col_kaya', 40, .12)]),
                 ('rafineri', [('rafineri_gok', 0, 0), ('rafineri_kule', 52, .16)]),
                 ('avlu', [('avlu_gok', 0, 0), ('avlu_kaya', 40, .12)])]
GUNBATIMI = (200, 90, 60)


def col(onizle=False):
    k = {}
    k['col_gok'] = opak(K('b6_gok', 2), TAM, (426, 240))
    k['col_kaya'] = ton(saydam(K('b6_kaya', 4), (0, 100, 1344, 562), (512, 176), zemin_tol=30, zemin=B), GUNBATIMI, .3)
    k['rafineri_gok'] = opak(K('b6_gok', 4), TAM, (426, 240))
    kule = saydam(K('b6_rafineri', 2), (60, 40, 1280, 760), (254 - 32, 150), zemin_tol=30, zemin=B, tum_kenar=True)
    k['rafineri_kule'] = ton(bosluklu([(kule, 90)], (426, 150)), GUNBATIMI, .3)
    k['avlu_gok'] = opak(K('b6_gok', 3), TAM, (426, 240))
    k['avlu_kaya'] = k['col_kaya'].transpose(Image.FLIP_LEFT_RIGHT)
    yaz('col', k, onizle)


# ------------------------------------------------------- 7-8 ORMAN --------
ONIZLE['orman'] = [('orman', [('orman_gok', 0, 0), ('orman_uzak', 0, .1), ('orman_orta', 0, .25)]),
                   ('bataklik', [('bataklik_gok', 0, 0), ('bataklik_harabe', 64, .12)])]
SIS = (110, 170, 140)


def orman(onizle=False):
    k = {}
    k['orman_gok'] = opak(K('b7_orman_gok', 3), TAM, (426, 240))
    k['orman_uzak'] = bos((176, 240))
    k['orman_orta'] = ton(beyaz_sil(saydam(K('b7_orman_agac', 3), TAM, (426, 240), zemin_tol=30, zemin=B, tum_kenar=True)), SIS, .3)
    k['bataklik_gok'] = opak(K('b7_bataklik_gok', 1), TAM, (426, 240))
    k['bataklik_harabe'] = ton(saydam(K('b7_harabe', 2), (0, 0, 1344, 760), (311, 176), zemin_tol=30, zemin=B, tum_kenar=True), (90, 130, 115), .4)
    yaz('orman', k, onizle)


# -------------------------------------------------------------- 9 TREN ----
ONIZLE['tren'] = [('tren', [('tren_gok', 0, 0), ('tren_bulut_uzak', 6, 0), ('tren_bulut', 22, 0), ('tren_tepe', 80, 0)])]


def tren(onizle=False):
    k = {}
    k['tren_gok'] = opak(K('b9_gok', 4), TAM, (426, 240))
    k['tren_bulut_uzak'] = bos((512, 70))
    k['tren_bulut'] = bos((512, 90))
    yaz('tren', k, onizle)


# ------------------------------------------------------------ 12 DÜŞÜŞ ----
ONIZLE['dusus'] = [('dusus', [('dusus_gok', 0, 0), ('dusus_dag', 100, .06), ('dusus_orman', 126, .15)])]


def dusus(onizle=False):
    k = {}
    k['dusus_gok'] = opak(K('b12_gok', 1), TAM, (426, 240))
    dag = saydam(K('b12_dag', 2), (60, 100, 1300, 620), (262 - 32, 110), zemin_tol=30, zemin=B, tum_kenar=True)
    k['dusus_dag'] = ton(bosluklu([(dag, 140)], (512, 110)), (30, 30, 50), .3)
    k['dusus_orman'] = beyaz_sil(saydam(K('b12_orman', 3), (0, 235, 1344, 550), (512, 120), zemin_tol=30, zemin=B, tum_kenar=True))
    yaz('dusus', k, onizle)


# -------------------------------------------------------- 13 KARANTİNA ----
ONIZLE['karantina'] = [('karantina', [('karantina_gok', 0, 0), ('karantina_uzak', 98, .06), ('karantina_bina', 96, .15), ('karantina_kovan', 92, .15)])]


def karantina(onizle=False):
    k = {}
    k['karantina_gok'] = opak(K('b13_gok', 2), TAM, (426, 240))
    k['karantina_uzak'] = ton(saydam(K('b13_uzak', 3), (0, 40, 1344, 488), (426, 142), zemin_tol=30, zemin=B, tum_kenar=True), (50, 40, 80), .45)
    k['karantina_bina'] = ton(saydam(K('b13_bina', 2), (0, 30, 1344, 700), (301, 150), zemin_tol=30, zemin=B, tum_kenar=True), (40, 35, 70), .3)
    yaz('karantina', k, onizle)


# ------------------------------------------------------------ 17 YABAN ----
ONIZLE['yaban'] = [('yaban', [('yaban_gok', 0, .04), ('yaban_uzak', 0, .12), ('yaban_orta', 0, .25)])]


def yaban(onizle=False):
    k = {}
    k['yaban_gok'] = opak(K('b17_gok', 2), TAM, (426, 240))
    k['yaban_uzak'] = bos((576, 240))
    ag = beyaz_sil(saydam(K('b17_agac', 1), TAM, (256, 144), zemin_tol=30, zemin=B, tum_kenar=True))
    k['yaban_orta'] = ton(_yerlestir(ag, (256, 240)), (30, 30, 80), .5)
    yaz('yaban', k, onizle)


# ---------------------------------------------------------- 18 KALINTI ----
ONIZLE['kalinti'] = [('kalinti', [('kalinti_gok', 0, 0), ('kalinti_uzak', 70, .05), ('kalinti_kule', 80, .1), ('kalinti_orta', 92, .18)])]


def kalinti(onizle=False):
    k = {}
    k['kalinti_gok'] = opak(K('b18_gok', 2), TAM, (426, 240))
    pir = saydam(K('b18_uzak', 2), (0, 140, 1344, 400), (512, 99), zemin_tol=30, zemin=B, tum_kenar=True)
    k['kalinti_uzak'] = ton(_yerlestir(pir, (512, 182), alt_bosluk=50), (150, 100, 140), .35)
    kule = beyaz_sil(saydam(K('b18_kule', 2), (30, 20, 1310, 620), (256 - 32, 120), zemin_tol=30, zemin=B, tum_kenar=True))
    k['kalinti_kule'] = ton(bosluklu([(kule, 40)], (520, 160)), (150, 100, 140), .35)
    k['kalinti_orta'] = bos((256, 182))
    yaz('kalinti', k, onizle)


# ======================= v5.17: iç mekân bölümleri =========================
def koyu(im, renk, guc):
    return ton(im, renk, guc)


def dikey_dikissiz(im, bindirme=32):
    """Dikeyde de tekrar eden katman (yukarı-aşağı kayan duvarlar)."""
    from arkaplan import _dikissiz
    a = np.asarray(im.convert('RGBA'))
    b = _dikissiz(np.ascontiguousarray(a.transpose(1, 0, 2)), bindirme)
    return Image.fromarray(np.ascontiguousarray(b.transpose(1, 0, 2)), 'RGBA')


# ------------------------------------------------------------- 2 DEMİR ----
ONIZLE['demir'] = [('demir', [('gok', -84, 0), ('1', -84, .04), ('2', -84, .1), ('3', -84, .18), ('4', -84, .27), ('5', -84, .36)])]


def demir(onizle=False):
    """DENENDİ, KULLANILMIYOR (v5.14'teki gibi): 2. bölümde arka plan yalnız
    üstte ince bir şeritte görünüyor, yeni duvar fark yaratmadı; eski
    katmanlar duruyor. Çalıştırma."""
    k = {}
    k['3'] = koyu(opak(K('b2_fabrika', 3), TAM, (576, 324)), (20, 16, 50), .45)
    k['4'] = bos((576, 324))
    k['5'] = bos((576, 324))
    yaz('demir', k, onizle)


# ------------------------------------------------------------- 3 MAGMA ----
ONIZLE['magma'] = [('reaktor', [('reaktor_doku', 0, .15), ('reaktor_isik', 120, 0)])]


def magma(onizle=False):
    k = {}
    d = opak(K('b3_reaktor', 4), (0, 0, 1344, 757), (432, 288 + 32))
    k['reaktor_doku'] = koyu(dikey_dikissiz(d), (30, 6, 6), .62)
    yaz('magma', k, onizle)


# -------------------------------------------------------------- 10 UZAY ---
ONIZLE['uzay'] = [('ic', [('ic_duvar', 0, .2)])]


def uzay(onizle=False):
    k = {}
    k['ic_duvar'] = koyu(opak(K('b10_ic', 1), TAM, (426, 240)), (14, 18, 40), .45)
    yaz('uzay', k, onizle)


# ----------------------------------------------------------- 11 ÇEKİRDEK --
ONIZLE['cekirdek'] = [('koridor', [('koridor_duvar', 0, .12), ('koridor_yapi', 64, .25)])]


def cekirdek(onizle=False):
    k = {}
    k['koridor_duvar'] = koyu(opak(K('b11_koridor', 1), TAM, (426, 240)), (20, 6, 10), .4)
    k['koridor_yapi'] = bos((416, 176))
    yaz('cekirdek', k, onizle)


# -------------------------------------------------------------- 14 KANAL --
ONIZLE['kanal'] = [('kanal', [('kanal_duvar', 0, .2), ('kanal_boru', 10, .35)])]


def kanal(onizle=False):
    k = {}
    k['kanal_duvar'] = koyu(opak(K('b14_kanal', 4), TAM, (426, 240)), (10, 24, 16), .45)
    yaz('kanal', k, onizle)


# -------------------------------------------------------------- 15 BATIK --
ONIZLE['batik'] = [('batik', [('batik_su', 0, .05), ('batik_kaya', 0, .2)])]


def batik(onizle=False):
    k = {}
    k['batik_su'] = koyu(opak(K('b15_batik', 3), TAM, (426, 240)), (8, 24, 60), .35)
    yaz('batik', k, onizle)


# ------------------------------------------------------------- 16 MAĞARA --
ONIZLE['magara'] = [('magara', [('magara_bg', 0, .05), ('magara_orta', 64, .2)])]


def magara(onizle=False):
    k = {}
    k['magara_bg'] = koyu(opak(K('b16_magara', 3), TAM, (426, 240)), (30, 8, 50), .4)
    k['magara_orta'] = bos((272, 176))
    yaz('magara', k, onizle)


# ------------------------------------------------------------ 19 ASANSÖR --
ONIZLE['asansor'] = [('asansor', [('asansor_gok', 0, 0), ('asansor_yildiz', 0, .02), ('asansor_gezegen', 0, .05), ('asansor_kablo', 0, .3)])]


def asansor(onizle=False):
    k = {}
    k['asansor_gok'] = opak(K('b19_yorunge', 1), TAM, (426, 240))
    k['asansor_gezegen'] = bos((272, 240))
    yaz('asansor', k, onizle)


# ------------------------------------------------------------ 20 ANA GEMİ -
ONIZLE['anagemi'] = [('anagemi', [('anagemi_duvar', 0, .15), ('anagemi_yapi', 64, .3)])]


def anagemi(onizle=False):
    k = {}
    k['anagemi_duvar'] = koyu(opak(K('b20_anagemi', 1), TAM, (432, 240)), (24, 6, 40), .5)
    k['anagemi_yapi'] = bos((416, 176))
    yaz('anagemi', k, onizle)


# ---------------------------------------------------------- 21 KIZIL KALP --
ONIZLE['kalp'] = [('kalp', [('kalp_duvar', 0, .1), ('kalp_damar', 0, .2), ('kalp_yapi', 64, .3)])]


def kalp(onizle=False):
    """v5.18. "heart" kelimesi kart kalbi çizdiriyor; istem "flesh cavern
    inside a giant alien organism" (b21_et)."""
    k = {}
    k['kalp_duvar'] = koyu(opak(K('b21_et', 3), TAM, (426, 240)), (30, 4, 8), .2)
    k['kalp_yapi'] = bos((416, 176))
    yaz('kalp', k, onizle)


if __name__ == '__main__':
    globals()[sys.argv[1]](len(sys.argv) > 2)
