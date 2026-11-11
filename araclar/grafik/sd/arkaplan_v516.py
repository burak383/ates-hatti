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


# ------------------------------------------------------------- 5 BUZUL ----
ONIZLE['buzul'] = [('kar', [('kar_gok', 0, 0), ('kar_dag', 52, .05), ('kar_kaya', 104, .14), ('kar_agac', 92, .3)]),
                   ('pist', [('pist_gok', 0, 0), ('pist_hangar', 84, .1)])]


def buzul(onizle=False):
    k = {}
    k['kar_gok'] = opak(K('b5_gok', 4), (0, 0, 1344, 757), (426, 240))
    k['kar_dag'] = saydam(K('b5_dag', 1), (0, 0, 1344, 446), (512, 170), zemin_tol=40, zemin=(255, 255, 255))
    k['kar_kaya'] = saydam(K('b5_kaya', 4), (0, 130, 1344, 498), (512, 140), zemin_tol=30, zemin=(255, 255, 255))
    k['kar_agac'] = saydam(K('b5_agac', 1), (0, 60, 1344, 543), (426, 153), zemin_tol=40)
    k['pist_gok'] = opak(K('b5_gok', 1), (0, 0, 1344, 757), (426, 240))
    ust = saydam(K('b5_hangar', 4), (820, 590, 1330, 750), (286 - 32, 90), zemin_tol=30, zemin=(255, 255, 255), tum_kenar=True)
    k['pist_hangar'] = bosluklu([(ust, 20), (ust.transpose(Image.FLIP_LEFT_RIGHT).crop((0, 0, 150, 90)), 270)], (426, 90))
    yaz('buzul', k, onizle)


if __name__ == '__main__':
    globals()[sys.argv[1]](len(sys.argv) > 2)
