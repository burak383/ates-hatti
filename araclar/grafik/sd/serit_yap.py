"""v5.7: tek bir SD sprite'ından patron şeritleri (Idle, Walk, Attack; 6'şar
kare) üretir: kare kare hafif salınım, Attack'ta namlu parlaması.

    from serit_yap import serit_yap
    serit_yap('tank.png', 'assets/v57/patron/buzul_tanki', F=240, ofset=(12, 83),
              namlular=[(226, 145)], ucan=False)
"""
import os
from PIL import Image, ImageDraw


def serit_yap(kaynak, klasor, F, ofset, namlular=(), ucan=False, sabit=False):
    os.makedirs(klasor, exist_ok=True)
    art = Image.open(kaynak).convert('RGBA')
    for anim in ('Idle', 'Walk', 'Attack'):
        s = Image.new('RGBA', (F * 6, F), (0, 0, 0, 0))
        for i in range(6):
            dy = 0 if sabit else ([0, -1, -2, -1, 0, 1][i] if ucan else (1 if (i // 2) % 2 else 0))
            f = Image.new('RGBA', (F, F), (0, 0, 0, 0))
            f.alpha_composite(art, (ofset[0], ofset[1] + dy))
            if anim == 'Attack' and i % 3 == 0:
                d = ImageDraw.Draw(f)
                for (mx, my) in namlular:
                    d.ellipse((mx - 5, my - 5 + dy, mx + 5, my + 5 + dy), fill=(255, 214, 110, 255))
                    d.ellipse((mx - 2, my - 2 + dy, mx + 2, my + 2 + dy), fill=(255, 255, 255, 255))
            s.alpha_composite(f, (i * F, 0))
        s.save(os.path.join(klasor, anim + '.png'))
    # v5.9: ölüm şeridi (7 kare): sarsılarak kararır, son karelerde söner
    s = Image.new('RGBA', (F * 7, F), (0, 0, 0, 0))
    for i in range(7):
        f = Image.new('RGBA', (F, F), (0, 0, 0, 0))
        k = karart(art, 1.0 - i * 0.09, 1.0 if i < 4 else 1.0 - (i - 3) * 0.25)
        f.alpha_composite(k, (ofset[0] + [0, 2, -2, 3, -3, 1, 0][i], ofset[1] + i * 2))
        s.alpha_composite(f, (i * F, 0))
    s.save(os.path.join(klasor, 'Death.png'))
    print('şerit', klasor)


def karart(art, parlak, alfa=1.0):
    import numpy as np
    a = np.asarray(art).astype(np.float32)
    a[:, :, :3] *= parlak
    a[:, :, 3] *= alfa
    return Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGBA')


def _elips(H, W, kutu):
    import numpy as np
    x, y, w, h = kutu
    yy, xx = np.mgrid[0:H, 0:W]
    cx, cy = x + w / 2.0, y + h / 2.0
    return ((xx - cx) / (w / 2.0)) ** 2 + ((yy - cy) / (h / 2.0)) ** 2


def hasar_yap(kaynak, cikis, sondur=(), parlat=(), kizart=(), catlak=8, tohum=1):
    """Hasarlı hali (kutular kaynak resmin koordinatlarında, elips olarak):
    `sondur` kömür karası, `kizart` yanık et (koyu kırmızı, kenarı yumuşak),
    `parlat` içindeki koyu yarıklar akkor parlar; gövdeye çatlaklar."""
    import random
    import numpy as np
    from scipy import ndimage
    rnd = random.Random(tohum)
    art = Image.open(kaynak).convert('RGBA')
    a = np.asarray(art).astype(np.float32)
    H, W = a.shape[:2]
    dolu = a[:, :, 3] > 0
    gurultu = np.random.RandomState(tohum).rand(H, W) * 0.35
    for kutu in sondur:
        m = (_elips(H, W, kutu) + gurultu * 0.5) < 1.0
        a[m, :3] = a[m, :3] * 0.2 + np.array([16, 12, 14]) * 0.8
    for kutu in kizart:
        e = _elips(H, W, kutu) + gurultu
        g = np.clip((1.15 - e) * 2.5, 0, 0.7)[:, :, None]
        a[:, :, :3] = a[:, :, :3] * (1 - g) + (a[:, :, :3] * np.array([0.45, 0.22, 0.24])) * g
    for kutu in parlat:
        m = _elips(H, W, kutu) < 1.0
        l = a[:, :, :3].mean(axis=2) / 255.0
        yarik = m & (l < 0.42) & dolu
        e = np.clip(_elips(H, W, kutu), 0, 1)
        renk = np.stack([np.full_like(e, 255), 235 - 110 * e, 170 - 140 * e], axis=2)
        a[yarik, :3] = renk[yarik]
    out = Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGBA')
    d = ImageDraw.Draw(out)
    ic = ndimage.binary_erosion(dolu, iterations=4)
    ys, xs = np.nonzero(ic)
    for _ in range(catlak):
        i = rnd.randrange(len(xs))
        x, y = int(xs[i]), int(ys[i])
        for _ in range(rnd.randint(4, 8)):
            nx, ny = x + rnd.randint(-6, 6), y + rnd.randint(-6, 6)
            if 0 <= nx < W and 0 <= ny < H and ic[ny, nx]:
                d.line((x, y, nx, ny), fill=(14, 10, 14, 255))
                if rnd.random() < 0.4:
                    d.point((nx + 1, ny), fill=(255, 150, 60, 255))
                x, y = nx, ny
    out.save(cikis)


def parlat_goz(kaynak, cikis, kutular, renk=(255, 50, 40)):
    """Gözlerdeki kırmızımsı pikselleri parlatır (ortası açık)."""
    import numpy as np
    art = Image.open(kaynak).convert('RGBA')
    a = np.asarray(art).astype(np.float32)
    H, W = a.shape[:2]
    for kutu in kutular:
        e = _elips(H, W, kutu)
        m = (e < 1.0) & (a[:, :, 0] > a[:, :, 1] + 25) & (a[:, :, 3] > 0)
        t = np.clip(1.0 - e, 0, 1)[:, :, None]
        hedef = np.array(renk, np.float32) * (1 - t) + np.array([255, 230, 210], np.float32) * t
        a[m, :3] = hedef[m]
    Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGBA').save(cikis)


def kutulari_ciz(kaynak, cikis, F, ofset, kutular, capa):
    art = Image.open(kaynak).convert('RGBA')
    f = Image.new('RGBA', (F, F), (40, 90, 80, 255))
    f.alpha_composite(art, ofset)
    d = ImageDraw.Draw(f)
    for ad, (x, y, w, h), (mx, my) in kutular:
        d.rectangle((x, y, x + w, y + h), outline=(255, 60, 60, 255))
        d.ellipse((mx - 2, my - 2, mx + 2, my + 2), fill=(255, 255, 0, 255))
        d.text((x, y - 10), ad, fill=(255, 255, 255, 255))
    d.line((capa[0] - 6, capa[1], capa[0] + 6, capa[1]), fill=(0, 255, 255, 255))
    d.line((capa[0], capa[1] - 6, capa[0], capa[1] + 6), fill=(0, 255, 255, 255))
    f.resize((F * 2, F * 2), Image.NEAREST).save(cikis)


def yuruyen_serit(kaynak, klasor, F, ofset, namlular=(), bacak=0.38, adim=3, kare=8):
    """Yürüyen patronlar için: Idle (nefes), Walk (bacaklar sırayla kalkar:
    resmin alt `bacak` kısmı ortadan ikiye bölünür, yarılar sırayla öne/yukarı
    oynar, gövde hafifçe iner-kalkar), Attack (namlu parlaması), Death."""
    import math
    os.makedirs(klasor, exist_ok=True)
    art = Image.open(kaynak).convert('RGBA')
    W, H = art.size
    ky = int(H * (1 - bacak))
    govde = art.crop((0, 0, W, ky))
    arka = art.crop((0, ky, W // 2, H))
    on = art.crop((W // 2, ky, W, H))

    def kare_ciz(f, dg, da, do):
        # da/do: (dx, dy) arka ve ön bacak; dg: gövde dy
        f.alpha_composite(arka, (ofset[0] + da[0], ofset[1] + ky + da[1]))
        f.alpha_composite(on, (ofset[0] + W // 2 + do[0], ofset[1] + ky + do[1]))
        f.alpha_composite(govde, (ofset[0], ofset[1] + dg))

    # Idle: 4 kare nefes
    s = Image.new('RGBA', (F * 4, F), (0, 0, 0, 0))
    for i in range(4):
        f = Image.new('RGBA', (F, F), (0, 0, 0, 0))
        kare_ciz(f, [0, 0, 1, 1][i], (0, 0), (0, 0))
        s.alpha_composite(f, (i * F, 0))
    s.save(os.path.join(klasor, 'Idle.png'))
    # Walk
    s = Image.new('RGBA', (F * kare, F), (0, 0, 0, 0))
    for i in range(kare):
        p = 2 * math.pi * i / kare
        sn = math.sin(p)
        da = (int(round(-adim * sn)), -int(round(max(0.0, -sn) * adim)))
        do = (int(round(adim * sn)), -int(round(max(0.0, sn) * adim)))
        dg = int(round(abs(math.cos(p))))  # basınca iner
        f = Image.new('RGBA', (F, F), (0, 0, 0, 0))
        kare_ciz(f, dg, da, do)
        s.alpha_composite(f, (i * F, 0))
    s.save(os.path.join(klasor, 'Walk.png'))
    # Attack: 2 kare (ikincide parlama)
    s = Image.new('RGBA', (F * 2, F), (0, 0, 0, 0))
    for i in range(2):
        f = Image.new('RGBA', (F, F), (0, 0, 0, 0))
        kare_ciz(f, 0, (0, 0), (0, 0))
        if i == 1:
            d = ImageDraw.Draw(f)
            for (mx, my) in namlular:
                d.ellipse((mx - 5, my - 5, mx + 5, my + 5), fill=(255, 214, 110, 255))
                d.ellipse((mx - 2, my - 2, mx + 2, my + 2), fill=(255, 255, 255, 255))
        s.alpha_composite(f, (i * F, 0))
    s.save(os.path.join(klasor, 'Attack.png'))
    # Death
    s = Image.new('RGBA', (F * 7, F), (0, 0, 0, 0))
    for i in range(7):
        f = Image.new('RGBA', (F, F), (0, 0, 0, 0))
        k = karart(art, 1.0 - i * 0.09, 1.0 if i < 4 else 1.0 - (i - 3) * 0.25)
        f.alpha_composite(k, (ofset[0] + [0, 2, -2, 3, -3, 1, 0][i] + 3, ofset[1] + min(i * 2, F - ofset[1] - H)))
        s.alpha_composite(f, (i * F, 0))
    s.save(os.path.join(klasor, 'Death.png'))
    print('yürüyen şerit', klasor)


def renklendir(kaynak, cikis, renk, guc=0.65, parlak=None, koru=()):
    """Gri resmi bir renge boyar (ışık korunur); `koru` kutuları
    (parlak çekirdek, göz) olduğu gibi kalır; `parlak` onları başka renge çevirir."""
    import numpy as np
    a = np.asarray(Image.open(kaynak).convert('RGBA')).astype(np.float32)
    l = a[:, :, :3].mean(axis=2, keepdims=True) / 255.0
    hedef = np.clip(l * np.array(renk, np.float32) * 1.6, 0, 255)
    yeni = a.copy()
    yeni[:, :, :3] = a[:, :, :3] * (1 - guc) + hedef * guc
    H, W = a.shape[:2]
    for kutu in koru:
        m = _elips(H, W, kutu) < 1.0
        if parlak is None:
            yeni[m] = a[m]
        else:
            ll = a[:, :, :3].max(axis=2) / 255.0
            pr = np.clip(ll[:, :, None] * np.array(parlak, np.float32) * 1.3, 0, 255)
            mm = m & (ll > 0.45)
            yeni[mm, :3] = pr[mm]
    Image.fromarray(yeni.clip(0, 255).astype('uint8'), 'RGBA').save(cikis)


def kukla_serit(kaynak, klasor, F, ofset, kol_sol, kol_sag, omuz, kalca, orta, namlu=None,
                kol_aci=8.0, bacak=3, saldiri_aci=15.0, kol_sag_tam=None, el_alt=None):
    """v5.11: kesme kukla. Resim kollar (omuz çizgisinin altında, kol_sol'un
    solu / kol_sag'ın sağı), bacaklar (kalça çizgisinin altında, orta'dan iki
    yana) ve gövde diye bölünür; kollar omuzdan, bacaklar kalçadan döner.
    Idle 4 (nefes, kollar hafif sallanır), Walk 8 (bacaklar sırayla kalkar,
    kollar ters sallanır, gövde her adımda iner), Attack 3 (öndeki - sağdaki -
    kol kalkar, son karede namlu parlar), Death 7."""
    import math
    import numpy as np
    os.makedirs(klasor, exist_ok=True)
    art = Image.open(kaynak).convert('RGBA')
    W, H = art.size
    a = np.asarray(art)
    yy, xx = np.mgrid[0:H, 0:W]
    # kollar el_alt'a kadar iner (altındaki pikseller bacaklara kalır)
    ea = el_alt if el_alt is not None else kalca + 12
    m_kol_s = (yy >= omuz) & (yy < ea) & (xx < kol_sol) if kol_sol is not None else np.zeros((H, W), bool)
    m_kol_g = (yy >= omuz) & (yy < ea) & (xx > kol_sag) if kol_sag is not None else np.zeros((H, W), bool)
    if kol_sag_tam is not None:  # bu sütundan sağı (ör. elde tutulan zıpkın) baştan aşağı kola ait
        m_kol_g |= xx >= kol_sag_tam
    ks = kol_sol if kol_sol is not None else 0
    kg = kol_sag if kol_sag is not None else W
    m_bac = (yy >= kalca) & ~m_kol_s & ~m_kol_g
    m_bac_s = m_bac & (xx < orta)
    m_bac_g = m_bac & (xx >= orta)
    m_gov = ~(m_kol_s | m_kol_g | m_bac)

    def parca(m):
        b = a.copy()
        b[~m] = 0
        return Image.fromarray(b, 'RGBA')

    P = {'ks': parca(m_kol_s), 'kg': parca(m_kol_g), 'bs': parca(m_bac_s), 'bg': parca(m_bac_g), 'g': parca(m_gov)}
    piv = {'ks': (ks, omuz + 4), 'kg': (kg, omuz + 4), 'bs': ((ks + orta) // 2, kalca), 'bg': ((orta + kg) // 2, kalca)}

    def don(ad, aci):
        if abs(aci) < 0.3:
            return P[ad]
        return P[ad].rotate(aci, resample=Image.NEAREST, center=piv[ad])

    def nokta_don(p, ad, aci):
        cx, cy = piv[ad]
        r = math.radians(aci)
        dx, dy = p[0] - cx, p[1] - cy
        # PIL'de pozitif açı saat yönünün tersi (y aşağı)
        return (cx + dx * math.cos(r) + dy * math.sin(r), cy - dx * math.sin(r) + dy * math.cos(r))

    def kare(g_dy=0, ks_a=0.0, kg_a=0.0, bs=(0, 0, 0.0), bg=(0, 0, 0.0), g_dx=0):
        f = Image.new('RGBA', (F, F), (0, 0, 0, 0))
        ox, oy = ofset
        for ad, (dx, dy, aci) in (('bs', bs), ('bg', bg)):
            f.alpha_composite(don(ad, aci), (ox + dx, oy + dy))
        f.alpha_composite(P['g'], (ox + g_dx, oy + g_dy))
        f.alpha_composite(don('ks', ks_a), (ox + g_dx, oy + g_dy))
        f.alpha_composite(don('kg', kg_a), (ox + g_dx, oy + g_dy))
        return f

    def kaydet(ad, kareler):
        s = Image.new('RGBA', (F * len(kareler), F), (0, 0, 0, 0))
        for i, f in enumerate(kareler):
            s.alpha_composite(f, (i * F, 0))
        s.save(os.path.join(klasor, ad + '.png'))

    # Idle
    kaydet('Idle', [kare(g_dy=[0, 0, 1, 1][i], ks_a=-[0, 1, 2, 1][i], kg_a=[0, 1, 2, 1][i]) for i in range(4)])
    # Walk
    w = []
    for i in range(8):
        s = math.sin(2 * math.pi * i / 8)
        w.append(kare(g_dy=int(round(2 * (1 - abs(s)))),
                      ks_a=kol_aci * s, kg_a=kol_aci * s,
                      bs=(0, -int(round(bacak * max(0.0, s))), -3.0 * max(0.0, s)),
                      bg=(0, -int(round(bacak * max(0.0, -s))), 3.0 * max(0.0, -s))))
    kaydet('Walk', w)
    # Attack: öndeki (sağdaki) kol kalkar
    at = []
    for i, k in enumerate([0.35, 1.0, 1.0]):
        f = kare(g_dx=1 if i else 0, kg_a=saldiri_aci * k, ks_a=-3.0 * k)
        if i == 2 and namlu is not None:
            mx, my = namlu
            if kol_sag is not None and mx > kol_sag and my >= omuz:
                mx, my = nokta_don((mx, my), 'kg', saldiri_aci)
            mx, my = int(mx + ofset[0] + 1), int(my + ofset[1])
            d = ImageDraw.Draw(f)
            d.ellipse((mx - 5, my - 5, mx + 5, my + 5), fill=(255, 214, 110, 255))
            d.ellipse((mx - 2, my - 2, mx + 2, my + 2), fill=(255, 255, 255, 255))
        at.append(f)
    kaydet('Attack', at)
    # Death
    s = Image.new('RGBA', (F * 7, F), (0, 0, 0, 0))
    for i in range(7):
        f = Image.new('RGBA', (F, F), (0, 0, 0, 0))
        k = karart(art, 1.0 - i * 0.09, 1.0 if i < 4 else 1.0 - (i - 3) * 0.25)
        f.alpha_composite(k, (ofset[0] + [0, 2, -2, 3, -3, 1, 0][i] + 3, ofset[1] + min(i * 2, F - ofset[1] - H)))
        s.alpha_composite(f, (i * F, 0))
    s.save(os.path.join(klasor, 'Death.png'))
    print('kukla şerit', klasor)
