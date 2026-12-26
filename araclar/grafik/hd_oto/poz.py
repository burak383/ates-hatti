"""12.28: çizilmiş ana pozlardan patron pozu atlası (yalnız HD görünüm).

   python3 araclar/grafik/hd_oto/poz.py AD KLASOR

AD.json (bu klasördeki poz/ altında) her çizimin eklem noktalarını taşır; KLASOR içindeki 4096 piksellik sayfalar
(düz yeşil ya da pembe zeminli) kesilir. KLASOR'de olmayan sayfa poz/kaynak/ içindeki çizimden sr.py ile büyütülür. Çıktı: assets/hd/poz/AD.webp ve AD.json. Oyunda
game/poz_orgu.gd her pozu kendi eklemlerine bağlı bir örgü olarak çizer ve iki poz arasını eklemleri döndürerek doldurur.

Tablo: sayfalar (birim: oyun birimi / piksel, kat: çizimin tablo koordinatına oranı, ayna: sola bakan çizim çevrilir),
pozlar (x, taban: çapa; kutu: hücre; nokta: eklemler, L ve R resmin iki yanı; hedef: hasar parçalarının yeri; bitisik:
elleri gövdesinin önünde; namlu: atışın çıktığı kemik ya da hedefin sırası; resim: başka pozun çizimi), iskelet (insan biçimli olmayanın kemikleri), ek (gövde dışı kemikler: silah, anten), es (eski iskelet karesindeki
nokta -> dur çizimindeki yeri), dizi (oyundaki hareket adı -> [poz, geçiş, bekleme] sırası), dongu (başa dönen diziler), yuru.
sabit: ayaklar dur pozundaki yerinde kalır, çizim eklemlerinden oraya bükülür. sil: çizimden çıkarılacak çokgen. yok: çizimde
bulunmayan kemik. bolge: {kemik: çokgen} örgüde bu kemiğe ait yer. etki (pozda): örgü bu çizimde kemiklere bölünürken kullanılan genişlikler. otur: aci pozunda çizimin gövdesi bükülmez, bu kemikten yerine taşınır, yalnız bacaklar bükülür (yuksek: gövde o payda çizimin yüksekliğinde; havada: onlar da bükülmez; otur "yer": çizim olduğu yerde). al: otur'da yalnız bu kemikler çizimden alınır. yalniz: çizimin örgüsü yalnız bu kemiklere bağlanır. yerine (tabloda): {kemik: eş} 'al' çizimlerinde ayrı çizilmeyen kemik eşiyle birlikte gider. ton: false ise renk eşlenmez.
sert: {kemik: [yarıçap, yukarı kayma]} ekseni çevresinde bükülmeyen parça. govde: [[elipsler: merkez, yarıçap], çokgen, dirsek yüksekliği] ilk kemiğin sınırı (hücre eni 480 sayılır), dışı öteki kemiklerin. kati: örgü köşesi yalnız kendi kemiğiyle döner (true ya da kemik listesi). kopuk: [x, y] o çizimde kopuş çizgisi. ust: "aci"
pozunun belden yukarısı bu pozdan. Adının sonunda ~ olan dizi ve yuruyus, ilk parça koptuktan sonra oynar.

12.38: tek çizimden kesilmiş kukla. dur pozunun "katman" listesi çizimi alttan üste parçalara böler:
k: kemik (liste verilirse örgü bu kemiklere bükülür, tek ad ise parça bükülmeden döner), kes: sınır (çokgenler; [x, y, r] daire),
dol: üstteki parçanın ardında kalıp boyanacak yer, cikar: üstteki parçalar yerine yalnız burası boş sayılır,
kaynak: [dx, dy] başka hücreden al, kaydir: [dx, dy, ışık] kopya,
zemin gri: açık gri zeminli, sola bakan çizim (sağa çevrilir),
kopuk: 1 yalnız sağlamken, 2 yalnız ilk parça kopunca görünür. Öteki pozlar "aci" ile yazılır: kemik -> [derece, x, y, boy]
(dur çizimine göre; "temel" hepsine eklenir). ik: [baldır üstü, baldır altı, taban]: taban yerinde kalır, diz kendisi bükülür;
tabanın x, y değeri ayağı taşır. sis: boyuyla birlikte eni de büyüyen kemikler. kucult: [oran, merkez, noktalar, kemikler].
yuruyus: {genlik, kalkis, salla, egim, cok, burun, kay, ek, kol} sekiz adımı kendisi yazar. "--bak DOSYA.jpg" bütün pozları yan yana çizer (oyunsuz)."""
import json
import math
import os
import sys

import cv2
import numpy as np
from skimage.graph import MCP_Geometric

Y = os.path.dirname(os.path.abspath(__file__))
KOK = os.path.join(Y, '..', '..', '..')
# kemik, ebeveyn, baş noktası, uç noktası (+: yatay, hiç dönmez), düz mü (silah: açısı ebeveyne bağlı değil).
# * iki yan için çoğalır: kemikte s ve r, noktada L ve R.
INSAN = [['kalca', '', 'kalca', '+'], ['govde', 'kalca', 'kalca', 'boyun'], ['bas', 'govde', 'boyun', 'tepe'],
         ['kol_*', 'govde', '*omuz', '*dirsek'], ['yumruk_*', 'kol_*', '*dirsek', '*el'],
         ['bacak_*', 'kalca', '*kalca', '*diz'], ['ayak_*', 'bacak_*', '*diz', '*ayak']]
BIRIM = 8                 # piksel / oyun birimi (tabloda "piksel" varsa o)
PAY = 3                   # hücre kenarında boş birim
IZGARA = 3.0              # örgü aralığı (birim)


def ayikla(im, zemin):
    """Düz zemini saydamlığa çevirir, kenara sızan zemin rengini alır."""
    p = im.astype(np.float32)
    b, g, r = p[..., 0], p[..., 1], p[..., 2]
    fark = g - np.maximum(r, b) if zemin == 'yesil' else np.minimum(r, b) - g
    a = np.clip(1 - (fark - 28) / 150, 0, 1)
    a = np.where(fark < 28, 1, a)
    k = a[..., None]
    z = np.float32([0, 255, 0]) if zemin == 'yesil' else np.float32([255, 0, 255])
    renk = np.where(k > 0.03, (p - z * (1 - k)) / np.maximum(k, 0.03), 0)
    if zemin == 'yesil':
        renk[..., 1] = np.minimum(renk[..., 1], np.maximum(renk[..., 0], renk[..., 2]))
    else:
        s = np.maximum(renk[..., 1] + 40, 0)
        ust = np.minimum(renk[..., 0], renk[..., 2]) > s
        renk[..., 0] = np.where(ust & (a < 0.98), s, renk[..., 0])
        renk[..., 2] = np.where(ust & (a < 0.98), s, renk[..., 2])
    # yalnız en büyük parça kalsın (sayfadaki lekeler gitsin)
    n, et, ist, _ = cv2.connectedComponentsWithStats((a > 0.3).astype(np.uint8))
    if n > 2:
        tut = 1 + np.argmax(ist[1:, 4])
        a = a * cv2.dilate((et == tut).astype(np.float32), np.ones((9, 9)))
    return np.dstack([np.clip(renk, 0, 255), a * 255]).astype(np.uint8)


def gri_ayikla(im):
    """Düz açık gri zemin: kenardan taşarak bulunur; çizimin açık gri yerleri kalır."""
    k = cv2.resize(im, None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA).astype(np.float32)
    z = np.median(np.vstack([k[0], k[-1]]), axis=0)
    fark = np.linalg.norm(k - z, axis=2)
    n, et, ist, _ = cv2.connectedComponentsWithStats(((fark < 14) | (k.min(2) > 105) & (k[..., 1] > 185) & (k[..., 2] > 185)).astype(np.uint8), connectivity=4)      # zemin ve üstüne vuran ışık halesi
    dis = np.isin(et, [i for i in range(1, n) if ist[i, 4] > 2000 or ist[i, 4] > 40 and np.median(fark[et == i]) < 13]).astype(np.uint8)
    dis = cv2.resize(cv2.dilate(dis, np.ones((5, 5))), im.shape[1::-1])
    fark = np.linalg.norm(im.astype(np.float32) - z, axis=2)
    a = np.where(dis > 0, np.clip((fark - 8) / 170, 0, 1), 1)[..., None]
    renk = np.where(a > .03, (im - z * (1 - a)) / np.maximum(a, .03), 0)
    return np.dstack([renk.clip(0, 255), a * 255]).astype(np.uint8)


def bolgele(c, eklem, etki, kemik, yer, yok=(), kati=False, sert={}, bolge={}, govde=None):
    """Örgü köşelerinin kemikleri (harf dizisi). Uzaklık silüetin içinden ölçülür; koyu çizgi ve renk değişimi pahalıdır,
    böylece başın yanındaki el başa, bacağın önündeki kol bacağa karışmaz."""
    boy = np.float32(c.shape[1::-1]) / BIRIM
    w, h = np.ceil(boy * 2).astype(int)              # 1 birim = 2 piksel
    p = olcekle(c, w, h)
    lab = cv2.GaussianBlur(cv2.cvtColor(p[..., :3], cv2.COLOR_BGR2LAB).astype(np.float32), (0, 0), 0.8)
    isik = lab[..., 0]
    koyu = np.clip((cv2.GaussianBlur(isik, (0, 0), 6) - isik) / 60, 0, 1) + np.clip((45 - isik) / 45, 0, 1)
    renk = sum(np.hypot(cv2.Sobel(lab[..., k], cv2.CV_32F, 1, 0), cv2.Sobel(lab[..., k], cv2.CV_32F, 0, 1)) for k in (1, 2))
    yol = MCP_Geometric(np.where(p[..., 3] > 64, 1 + 14 * koyu + 0.015 * renk, 60))
    cizgi = [(np.float32(e[:2]) + (np.float32(e[2:]) - e[:2]) * np.linspace(0, 1, 160)[:, None] - yer) for e in eklem]
    uzak = []
    for i, ad in enumerate(kemik):
        q = cizgi[i]
        for j, el in enumerate(kemik):               # önkolun örttüğü yerdeki gizli kemik sayılmaz
            if el.startswith('yumruk') and i not in (j, kemik.index(el.replace('yumruk', 'kol'))) and not ad.startswith('mizrak'):
                g = q[np.linalg.norm(q[:, None] - cizgi[j][None], axis=2).min(1) > etki[j][0]]
                q = g if len(g) else q
        q = np.clip((q * 2).astype(int), 0, [w - 1, h - 1])
        uzak.append(yol.find_costs(list({(y, x) for x, y in q}))[0] / 2 - 0.8 * etki[i][0])
    for ad in yok:                                   # bu çizimde olmayan kemik
        uzak[kemik.index(ad)] = np.full((h, w), 1e9)
    en = np.argmin(uzak, 0)
    for ad, q in bolge.items():
        en[maske([[[2 * (x - yer[0]), 2 * (y - yer[1])] for x, y in q]], en.shape)] = kemik.index(ad)
    if govde:                                        # elle verilen gövde sınırının dışında kalan her yer kollarındır
        elips, cene, dirsek = govde
        f = w / 480
        m = np.zeros((h, w), np.uint8)
        for x, y, rx, ry in elips:
            cv2.ellipse(m, (int(x * f), int(y * f)), (int(rx * f), int(ry * f)), 0, 0, 360, 1, -1)
        cv2.fillPoly(m, [np.int32(np.float32(cene) * f)], 1)
        ks = [i for i, ad in enumerate(kemik) if ad not in yok and i]
        en = np.where(m > 0, 0, np.array(ks)[np.argmin([uzak[i] for i in ks], 0)])
        if dirsek:                                   # bu çizginin altında kıskacın iki ucu birlikte döner
            for i in ks:
                if kemik[i].startswith('kol'):
                    en[int(dirsek * f):][en[int(dirsek * f):] == i] = kemik.index('pence' + kemik[i][3:])
        bos = p[..., 3] <= 90                        # boş köşe en yakın parçayla gider
        _, et = cv2.distanceTransformWithLabels(bos.astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
        tab = np.zeros(et.max() + 1, int)
        tab[et[~bos]] = en[~bos]
        en = tab[et]
    nx, ny = np.ceil(boy / IZGARA).astype(int)
    x = np.clip(np.arange(nx + 1) * w / nx, 0, w - 1).astype(int)
    y = np.clip(np.arange(ny + 1) * h / ny, 0, h - 1).astype(int)
    harf = np.vectorize(lambda k: chr((65 if kati is True or kati and kemik[k] in kati else 97) + k))(en[np.ix_(y, x)])
    for ad, (yari, kay) in sert.items():             # tüfek gibi bükülmeyen parça: ekseninin çevresi hep onunla döner
        if ad in yok:
            continue
        a, u = np.float32(eklem[kemik.index(ad)][:2]) - yer, np.float32(eklem[kemik.index(ad)][2:]) - yer
        n = np.float32([u[1] - a[1], a[0] - u[0]]) / np.linalg.norm(u - a) * kay
        q = np.stack(np.meshgrid(x / 2, y / 2), -1) - a - n
        t = np.clip(q @ (u - a) / ((u - a) @ (u - a)), 0, 1.1)
        harf[np.linalg.norm(q - t[..., None] * (u - a), axis=-1) < yari] = chr(65 + kemik.index(ad))
    return ''.join(harf.ravel())


def olcekle(c, w, h):
    p = c.astype(np.float32)
    p[..., :3] *= p[..., 3:] / 255
    p = cv2.resize(p, (w, h), interpolation=cv2.INTER_AREA)
    p[..., :3] = np.where(p[..., 3:] > 0, p[..., :3] * 255 / np.maximum(p[..., 3:], 1), 0)
    return np.clip(p, 0, 255).astype(np.uint8)


def tonu(c):
    L = cv2.cvtColor(c[..., :3], cv2.COLOR_BGR2LAB).astype(np.float32)[c[..., 3] > 230]
    return L.mean(0), L.std(0)


def esle(c, ton):
    """Pozlar arası renk oynamasını giderir: ortalama ve kontrast ilk poza eşitlenir."""
    o, s = tonu(c)
    L = cv2.cvtColor(c[..., :3], cv2.COLOR_BGR2LAB).astype(np.float32)
    L = (L - o) * np.clip(ton[1] / s, 0.85, 1.15) + ton[0]
    return np.dstack([cv2.cvtColor(np.clip(L, 0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR), c[..., 3]])


def boya_tablosu(B):
    """Aynı gövdenin iki rengi (atlasın iki hücresi) üst üste gelir: hangi rengin neye döndüğü oradan öğrenilir."""
    im = cv2.imread(os.path.join(KOK, B['dosya']), -1)
    a, b = [im[y0:y1, x0:x1] for x0, y0, x1, y1 in (B['kaynak'], B['hedef'])]
    m = (a[..., 3] > 200) & (b[..., 3] > 200)
    n = 24
    top, say = np.zeros((n, n, n, 3), np.float32), np.zeros((n, n, n), np.float32)
    i = tuple((a[m][:, :3].astype(int) * (n - 1) + 127) // 255 for _ in range(1))[0]
    np.add.at(top, (i[:, 0], i[:, 1], i[:, 2]), b[m][:, :3].astype(np.float32))
    np.add.at(say, (i[:, 0], i[:, 1], i[:, 2]), 1)
    from scipy.ndimage import gaussian_filter as g
    son, ag = np.zeros_like(top), np.zeros_like(say)
    for s in (0.6, 1.5, 4, 10):               # görülen renk kendi değerini, görülmeyen komşusununkini alır
        w = g(say, s)
        t = np.stack([g(top[..., k], s) for k in range(3)], -1) / np.maximum(w, 1e-9)[..., None]
        kat = (1 - ag) * np.clip(w / 3, 0, 1)
        son += t * kat[..., None]
        ag += kat
    return son / np.maximum(ag, 1e-6)[..., None]


def boya(c, t):
    from scipy.ndimage import map_coordinates as mc
    q = c[..., :3].astype(np.float32).reshape(-1, 3).T / 255 * (t.shape[0] - 1)
    r = np.stack([mc(t[..., k], q, order=1) for k in range(3)], -1).reshape(c.shape[0], c.shape[1], 3)
    return np.dstack([np.clip(r, 0, 255).astype(np.uint8), c[..., 3]])


def sayfa_oku(ad, klasor):
    if ad.startswith('assets'):
        return cv2.imread(os.path.join(KOK, ad), -1)
    yol, kaynak = os.path.join(klasor, ad), os.path.join(Y, 'poz', 'kaynak', ad)
    if os.path.exists(yol):
        return cv2.imread(yol, -1)
    if os.path.exists(kaynak):                       # büyütülmüş hâliyle saklanan
        return cv2.imread(kaynak, -1)
    import sr
    im = sr.buyut(sr.model('RealESRGAN_x4plus_anime_6B'), cv2.imread(kaynak[:-4] + '.jpg')[..., ::-1])[..., ::-1]
    cv2.imwrite(yol, im)
    return im


def maske(sekil, boy):
    m = np.zeros(boy, np.uint8)
    for q in sekil:
        if not isinstance(q[0], list):
            cv2.circle(m, (int(q[0]), int(q[1])), int(q[2]), 255, -1)
        else:
            cv2.fillPoly(m, [np.int32(q)], 255)
    return m > 0


def katmanla(im, liste, kucuk, nokta, b, kx, ky, kemik, eklem, etki):
    """Çizimi parçalarına ayırır: [resim, birim dikdörtgeni, kemik haritası, ızgara, kopuk]. Resimler `im` ölçüsünde kesilir."""
    ust, son = np.zeros(im.shape[:2], bool), []
    for L in reversed(liste):
        dx, dy = L.get('kaynak', (0, 0))
        g = np.roll(im, (-dy, -dx), (0, 1)) if dx or dy else im
        kes = maske(L['kes'], ust.shape)
        kendi = kes & ~(maske(L['cikar'], ust.shape) if 'cikar' in L else ust & ('kaydir' not in L))
        dol = (kes & ~kendi & (g[..., 3] > 128)) | (maske(L.get('dol', []), ust.shape) & ~(kendi & (g[..., 3] > 128)))
        if 'kaydir' not in L and L.get('kopuk') != 2:
            ust |= kes & (g[..., 3] > 0)
        ys, xs = np.where((kendi & (g[..., 3] > 8)) | dol)
        x0, x1, y0, y1 = max(0, xs.min() - 8), xs.max() + 9, max(0, ys.min() - 8), ys.max() + 9
        c, m, d = g[y0:y1, x0:x1].copy(), kendi[y0:y1, x0:x1], dol[y0:y1, x0:x1]
        c[~m, 3] = 0
        if d.any():                     # örtülü yer kendi renginden sürer, kenarı da biraz koyulaşır
            bos = (c[..., 3] < 200)
            renk = cv2.inpaint(c[..., :3], (bos & cv2.dilate(d.astype(np.uint8), np.ones((9, 9))).astype(bool)).astype(np.uint8), 4, cv2.INPAINT_TELEA)
            c[..., :3] = np.where((d & bos)[..., None], renk * L.get('golge', 0.72), c[..., :3])
            c[..., 3] = np.maximum(c[..., 3], cv2.GaussianBlur(d.astype(np.float32) * 255, (0, 0), 1.0).astype(np.uint8))
        if 'kaydir' in L:
            x0, y0 = x0 + L['kaydir'][0], y0 + L['kaydir'][1]
            c[..., :3] = (c[..., :3] * L['kaydir'][2]).astype(np.uint8)
        ks = L['k'] if isinstance(L['k'], list) else [L['k']]
        x1, y1 = x0 + c.shape[1], y0 + c.shape[0]
        for s, merkez, _, adlar in kucuk:
            if ks[0] in adlar:
                mx, my = nokta[merkez]
                x0, x1, y0, y1 = mx + (x0 - mx) * s, mx + (x1 - mx) * s, my + (y0 - my) * s, my + (y1 - my) * s
        p0, p1 = b([x0, y0]), b([x1, y1])
        c = olcekle(c, max(1, round((p1[0] - p0[0]) * BIRIM)), max(1, round((p1[1] - p0[1]) * BIRIM)))
        c = cv2.copyMakeBorder(c, *[8] * 4, cv2.BORDER_CONSTANT, value=(0, 0, 0, 0))
        en, boy = c.shape[1] / BIRIM, c.shape[0] / BIRIM
        yer = [p0[0] - 8 / BIRIM, p0[1] - 8 / BIRIM, en, boy]
        ks = [kemik.index(k) for k in ks]
        kati = not isinstance(L['k'], list)
        nx, ny = (1, 1) if kati else np.ceil([en / IZGARA, boy / IZGARA]).astype(int)

        def yakin(x, y, ks=ks):         # birim noktalarına en yakın kemik
            q, u = np.stack([x, y], -1).astype(np.float32), []
            for k in ks:
                a, z = np.float32(eklem[k][:2]), np.float32(eklem[k][2:])
                t = np.clip(((q - a) @ (z - a)) / max(1e-3, (z - a) @ (z - a)), 0, 1)
                u.append(np.linalg.norm(q - a - t[..., None] * (z - a), axis=-1) / etki[k][0])
            return np.array(ks)[np.argmin(u, 0)]
        gx, gy = np.meshgrid(yer[0] + np.arange(nx + 1) * en / nx, yer[1] + np.arange(ny + 1) * boy / ny)
        harf = ''.join(chr((65 if kati else 97) + k) for k in yakin(gx, gy).ravel())
        son.append((c, yer, harf, [int(nx), int(ny)], L.get('kopuk', 0), yakin, kati))
    return son[::-1]


def don(v, d):
    c, s = math.cos(math.radians(d)), math.sin(math.radians(d))
    return np.array([v[0] * c - v[1] * s, v[0] * s + v[1] * c])


def kur_poz(E0, IS, kemik, T, aci):
    """aci tablosundan eklem noktaları. Tabanı bağlı bacakta diz, dinlenme pozundaki yönüne bükülür."""
    A = {}
    for t in (T.get('temel', {}), aci):
        for k, v in t.items():
            o = A.setdefault(k, [0, 0, 0, 1])
            for i, x in enumerate(v):
                o[i] = o[i] * x if i == 3 else o[i] + x
    E, dr, kat = [], [], []
    for i, (k, eb, _, _, duz) in enumerate(IS):
        r, x, y, boy = A.get(k, [0, 0, 0, 1])
        bas, uc = np.array(E0[i][:2]), np.array(E0[i][2:])
        if eb:
            p = kemik.index(eb)
            v = bas - np.array(E0[p][:2])
            y0 = np.array(E0[p][2:]) - E0[p][:2]
            y0 = y0 / np.linalg.norm(y0)
            boyuna = y0 * (v @ y0)
            v = boyuna * kat[p][0] + (v - boyuna) * kat[p][1]
            bas = np.array(E[p][:2]) + don(v, dr[p])
        dr.append(r + (0 if duz or not eb else dr[kemik.index(eb)]))
        kat.append((boy, boy if k in T.get('sis', []) else 1))
        bas = bas + [x, y]
        E.append([*bas, *(bas + don(uc - E0[i][:2], dr[i]) * boy)])
    for zincir in T.get('ik', []):
        u, a, t = [kemik.index(k) for k in zincir]
        H, D, B = [np.array(E0[i][:2]) for i in (u, a, t)]
        yon = np.sign((D - H)[0] * (B - H)[1] - (D - H)[1] * (B - H)[0])
        r, x, y, _ = A.get(zincir[2], [0, 0, 0, 1])
        kalca, hedef = np.array(E[u][:2]), B + [x, y]
        l1, l2 = np.linalg.norm(D - H), np.linalg.norm(B - D)
        d = np.linalg.norm(hedef - kalca)
        if d > l1 + l2 or d < abs(l1 - l2):
            print('  UZAK', zincir[2], round(d - l1 - l2, 1), aci)
        d = min(max(d, abs(l1 - l2) + 0.1), l1 + l2 - 0.02)
        ana = math.degrees(math.atan2(*(hedef - kalca)[::-1]))
        diz = kalca + don([l1, 0], ana - yon * math.degrees(math.acos((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d))))
        E[u], E[a] = [*kalca, *diz], [*diz, *hedef]
        E[t] = [*hedef, *(hedef + don(np.array(E0[t][2:]) - E0[t][:2], r))]
    return [[round(float(v), 2) for v in e] for e in E]


def oturt(C, H, kemik, ik, g, yuksek=0):
    """Çizim C bükülmeden durur: gövdesi `g` kemiğinden H pozunun yerine taşınır, tabanlar H'dekinin üstünde kendi
    yüksekliğinde kalır, dizler ona göre bükülür. yuksek: gövdenin çizimdeki yüksekliğinden alınan pay."""
    i = kemik.index(g)
    kay = np.array(H[i][:2]) - C[i][:2]
    kay[1] *= 1 - yuksek
    E = [[e[0] + kay[0], e[1] + kay[1], e[2] + kay[0], e[3] + kay[1]] for e in C]
    for zincir in ik:
        u, a, t = [kemik.index(k) for k in zincir]
        K, D, B = np.array(C[u][:2]), np.array(C[u][2:]), np.array(C[t][:2])
        yon = np.sign((D - K)[0] * (B - K)[1] - (D - K)[1] * (B - K)[0])
        l1, l2 = np.linalg.norm(D - K), np.linalg.norm(B - D)
        kalca, hedef = K + kay, np.array([H[t][0], C[t][1]])
        ara = np.linalg.norm(hedef - kalca)
        d = min(max(ara, abs(l1 - l2) + 0.1), l1 + l2 - 0.02)
        if abs(d - ara) > 1:
            print('  UZAK', zincir[2], round(ara - d, 1))
        diz = kalca + don([l1, 0], math.degrees(math.atan2(*(hedef - kalca)[::-1])) - yon * math.degrees(math.acos((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d))))
        E[u], E[a] = [*kalca, *diz], [*diz, *hedef]
        E[t] = [*hedef, *(hedef + np.array(C[t][2:]) - C[t][:2])]
    return [[round(float(v), 2) for v in e] for e in E]


def adimla(Y, ik):
    """Sekiz yürüyüş pozu: basan ayak gövdenin altında sabit hızla geriye gider (yerde kaymaz), öteki kalkıp öne geçer."""
    son, A, H = {}, Y['genlik'], Y['kalkis']
    for i in range(8):
        a = {k: list(v) for k, v in Y.get('ek', {}).items()}
        for j, z in enumerate(ik):
            p = (i / 8 + 0.5 * j) % 1
            u = (p - 0.5) * 2
            a[z[2]] = [0, A - 4 * A * p, 0] if p < 0.5 else [Y.get('burun', 18) * (1 - 1.6 * u) * math.sin(math.pi * u), -A + 2 * A * (3 * u * u - 2 * u ** 3), -H * math.sin(math.pi * u)]
            a[z[2]][1] += Y.get('kay', [0, 0])[j]
        w, c = math.sin(math.tau * i / 8), math.cos(2 * math.tau * i / 8)
        for k, v in {'kalca': [0, 0, Y['salla'] * c + Y.get('cok', 0)], 'govde': [Y['egim'] + 1.2 * w], **{k: [v * w] for k, v in Y.get('kol', {}).items()}}.items():
            o = a.setdefault(k, [0, 0, 0])
            a[k] = [x + y for x, y in zip(o + [0] * 3, v + [0] * 3)][:3]
        son[Y.get('ad', 'adim') + str(i)] = {'resim': Y.get('resim', ['dur'] * 8)[i], 'aci': a, **({'ust': Y['ust']} if 'ust' in Y else {})}
    return son


def bak(dosya, son, poz, kemik, IS, sis):
    """Pozların oyunsuz görüntüsü: katı parçalar tam, bükülen parçalar en yakın kemikle."""
    E0, kare, (ux, uy, ue, ub) = poz['dur']['eklem'], [], poz['dur']['yer']
    O, sec = 720 / (max(ue, ub) * 1.24), sys.argv[sys.argv.index('--bak') + 2:]      # dosyadan sonra poz adı verilirse yalnız onlar
    for pad, P in poz.items():
        if sec and pad not in sec:
            continue
        W = np.full((720, 720, 3), (92, 74, 62), np.uint8)
        for u, v, w, h, x, y, en, boy, harf, _, _, kop in poz['dur']['kat']:
            if kop == 2:
                continue
            k = max(set(harf), key=harf.count)
            k = ord(k) - (97 if k >= 'a' else 65)
            a, b_ = np.array(E0[k]), np.array(P['eklem'][k])
            d0, d1 = a[2:] - a[:2], b_[2:] - b_[:2]
            r = math.degrees(math.atan2(d1[1], d1[0]) - math.atan2(d0[1], d0[0]))
            s = np.linalg.norm(d1) / np.linalg.norm(d0) if kemik[k] in sis else 1
            n = [np.array([x, y]) + q for q in ([0, 0], [en, 0], [0, boy])]
            n = [(b_[:2] + don(q - a[:2], r) * s - [ux + ue / 2, uy + ub]) * O + [360, 640] for q in n]
            M = cv2.getAffineTransform(np.float32([[0, 0], [w, 0], [0, h]]), np.float32(n))
            c = cv2.warpAffine(son[v:v + h, u:u + w], M, (720, 720), flags=cv2.INTER_AREA)
            al = c[..., 3:].astype(np.float32) / 255
            W = (W * (1 - al) + c[..., :3] * al).astype(np.uint8)
        cv2.putText(W, pad, (8, 24), 0, 0.8, (255, 255, 255), 2)
        kare.append(cv2.resize(W, (360, 360), interpolation=cv2.INTER_AREA))
    n = 5
    kare += [np.zeros_like(kare[0])] * (-len(kare) % n)
    cv2.imwrite(dosya, np.vstack([np.hstack(kare[i:i + n]) for i in range(0, len(kare), n)]), [cv2.IMWRITE_JPEG_QUALITY, 82])


def main():
    ad, klasor = sys.argv[1:3]
    T = json.load(open(os.path.join(Y, 'poz', ad + '.json')))
    global BIRIM
    BIRIM = T.get('piksel', BIRIM)
    sayfa, hucre, poz, ton, es = {}, [], {}, None, []
    IS = []
    for k, eb, a, u, *duz in T.get('iskelet', INSAN) + T.get('ek', []):
        IS += [[k.replace('*', y), eb.replace('*', y), a, u, bool(duz and duz[0])] for y in ('sr' if '*' in k else ' ')]
    kemik = [k for k, *_ in IS]
    etki = [T['etki'][k[:-2] if k[-2:] in ('_s', '_r') and k not in T['etki'] else k] for k in kemik]
    tablo = boya_tablosu(T['boya']) if 'boya' in T else None
    ik, dizi, yuru = T.get('ik', []), T['dizi'], T.get('yuru', [])
    if 'yuruyus' in T:
        T['pozlar'].update(adimla(T['yuruyus'], ik))
        yuru = ['adim%d' % i for i in range(8)]
    if 'yuruyus~' in T:
        T['pozlar'].update(adimla({**T['yuruyus'], **T['yuruyus~'], 'ad': 'kadim'}, ik))
    for s, merkez, noktalar, _ in T.get('kucult', []):
        N = T['pozlar']['dur']['nokta']
        N.update({k: [N[merkez][i] + (N[k][i] - N[merkez][i]) * s for i in (0, 1)] for k in noktalar})
    for pad, P in T['pozlar'].items():
        if 'aci' in P:
            E = poz['dur']['eklem']
            if 'ust' in P:              # belden yukarısı başka pozdan: bacaklar dur ölçüsünde kalır
                U = poz[P['ust']]['eklem']
                kay = [E[0][0] - U[0][0], E[0][1] - U[0][1]]
                E = [e if k.split('_')[0] in ('kalca', 'bacak', 'ayak', 'taban') else [v + kay[i % 2] for i, v in enumerate(u)] for k, e, u in zip(kemik, E, U)]
            ad_ = P.get('resim', 'dur')
            poz[pad] = {'eklem': kur_poz(E, IS, kemik, T, P['aci']), 'hedef': poz['dur']['hedef'], 'resim': poz.get(ad_, {}).get('resim', ad_)}
            if P.get('bitisik', T['pozlar'].get(ad_, {}).get('bitisik')):
                poz[pad]['bitisik'] = True
            continue
        S = T['sayfalar'][P['sayfa']]
        kx, ky, cx, cy = S['birim'] * T.get('en', 1.0), S['birim'], P['x'], P['taban']
        ters = -1 if S.get('ayna', True) else 1

        def b(q):                       # sayfa noktası -> dinlenme karesinin birimi
            return [round(T['capa'][0] + ters * (q[0] - cx) * kx, 2), round(T['capa'][1] + (q[1] - cy) * ky, 2)]
        n = {k: b(v) for k, v in P['nokta'].items()}
        yan = {'s': 'R', 'r': 'L'} if ters < 0 else {'s': 'L', 'r': 'R'}      # dinlenme karesinin yanı -> resmin yanı
        n['+'] = [n[IS[0][2]][0] + 24, n[IS[0][2]][1]]
        E = [n[a.replace('*', yan.get(k[-1], ''))] + n[u.replace('*', yan.get(k[-1], ''))] for k, _, a, u, _ in IS]
        if pad == 'dur':
            es = [[*o, *b(q)] for o, q in T.get('es', [])]
        poz[pad] = {'eklem': E, 'hedef': [b(q) for q in P['hedef']]}
        poz[pad].update({k: P[k] for k in ('bitisik', 'namlu') if k in P})
        if 'kopuk' in P:
            poz[pad]['kopuk'] = b(P['kopuk'])
        if P.get('sabit'):              # ayaklar dur pozundaki yerinde durur; çizim kendi eklemleriyle saklanır
            hedefi, pad = pad, 'c_' + pad
            poz[pad] = {k: v for k, v in poz[hedefi].items()}
            E = [list(e) for e in E]
            for _, a, t in ik:
                a, t = kemik.index(a), kemik.index(t)
                y0 = poz['dur']['eklem'][t]
                E[t] = [y0[0], y0[1], y0[0] + E[t][2] - E[t][0], y0[1] + E[t][3] - E[t][1]]
                E[a][2:] = y0[:2]
            poz[hedefi].update(eklem=E, resim=pad)
        if 'resim' in P:
            poz[pad]['resim'] = P['resim']
            continue
        if S['dosya'] not in sayfa:
            sayfa[S['dosya']] = sayfa_oku(S['dosya'], klasor)
            if S.get('zemin') == 'gri':          # sola bakan tek çizim: çevrilir, tablo çevrilmiş resmin pikselidir
                sayfa[S['dosya']] = gri_ayikla(sayfa[S['dosya']])[:, ::-1].copy()
        im, kat = sayfa[S['dosya']], S['kat']
        if 'katman' in P:
            x0, y0, x1, y1 = P['kutu']           # kutu yalnız kesimi hızlandırır
            kay = lambda s: [[q[0] - x0, q[1] - y0, q[2]] if not isinstance(q[0], list) else [[x - x0, y - y0] for x, y in q] for q in s]
            ton = tonu(im[y0:y1, x0:x1])
            kaynak = im if any('kaynak' in L for L in P['katman']) else im[y0:y1, x0:x1]
            if kaynak is im:
                x0 = y0 = 0
            L = [{**L, **{k: kay(L[k]) for k in ('kes', 'dol', 'cikar') if k in L}} for L in P['katman']]
            N = {k: [v[0] - x0, v[1] - y0] for k, v in P['nokta'].items()}
            KT = katmanla(kaynak, L, T.get('kucult', []), N, lambda q: b([q[0] + x0, q[1] + y0]), kx, ky, kemik, E, etki)
            x = y = raf = gen = 0
            yer = []
            for c, *_ in sorted(KT, key=lambda v: -v[0].shape[0]):
                if x + c.shape[1] > 1400:
                    x, y, raf = 0, y + raf, 0
                yer.append((c, x, y))
                x, raf, gen = x + c.shape[1], max(raf, c.shape[0]), max(gen, x + c.shape[1])
            c = np.zeros((y + raf, gen, 4), np.uint8)
            for k, x, y in yer:
                c[y:y + k.shape[0], x:x + k.shape[1]] = k
            yer = {id(k): (x, y) for k, x, y in yer}
            poz[pad]['kat'] = [[*yer[id(k)], k.shape[1], k.shape[0], *[round(float(v), 3) for v in r], harf, *g, kop] for k, r, harf, g, kop, _, _ in KT]
            # bütün çizimin kemik haritası: noktalar (namlu, kutu) en üstteki parçaya bağlanır
            u0, v0 = [min(r[i] for _, r, *_ in KT) for i in (0, 1)]
            en, boy = [max(r[i] + r[i + 2] for _, r, *_ in KT) - o for i, o in ((0, u0), (1, v0))]
            nx, ny = math.ceil(en / IZGARA), math.ceil(boy / IZGARA)
            gx, gy = np.meshgrid(u0 + np.arange(nx + 1) * en / nx, v0 + np.arange(ny + 1) * boy / ny)
            harf, uzak = np.full(gx.shape, ' '), np.full(gx.shape, 1e9)
            for k, r, _, _, kop, yakin, kati in KT:
                if kop == 2:
                    continue
                dolu = cv2.distanceTransform((k[..., 3] < 128).astype(np.uint8), cv2.DIST_L2, 3) / BIRIM
                px, py = np.clip((gx - r[0]) * BIRIM, 0, k.shape[1] - 1).astype(int), np.clip((gy - r[1]) * BIRIM, 0, k.shape[0] - 1).astype(int)
                d = dolu[py, px] + np.hypot(gx - r[0] - px / BIRIM, gy - r[1] - py / BIRIM) * 1.01
                d = np.where(d < 0.5, 0, d)
                en_ = np.vectorize(lambda i: chr((65 if kati else 97) + i))(yakin(gx, gy))
                harf, uzak = np.where(d <= uzak, en_, harf), np.minimum(d, uzak)
            poz[pad].update(yer=[round(float(u0), 3), round(float(v0), 3), round(float(en), 3), round(float(boy), 3)], bolge=''.join(harf.ravel()))
            hucre.append((pad, c))
            continue
        x0, y0, x1, y1 = [int(v * kat) for v in P['kutu']]
        c = im[y0:y1, x0:x1]
        c = c if c.shape[2] == 4 else ayikla(c, S['zemin'])
        if 'sil' in P:                  # çizimden çıkarılan yer (kopmuş silah)
            m = maske([[[q[0] * kat - x0, q[1] * kat - y0] for q in p] for p in P['sil']], c.shape[:2])
            c[..., 3] = (c[..., 3] * (1 - cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.5))).astype(np.uint8)
            n_, et, ist, _ = cv2.connectedComponentsWithStats((c[..., 3] > 76).astype(np.uint8))
            c[(et > 0) & (et != 1 + np.argmax(ist[1:, 4]))] = 0
        ys, xs = np.where(c[..., 3] > 24)
        xa, xb, ya, yb = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        c = c[ya:yb, xa:xb]
        if ters < 0:
            c = c[:, ::-1]
        sol = b([(x0 + (xb if ters < 0 else xa)) / kat, (y0 + ya) / kat])
        w, h = round(c.shape[1] / kat * kx * BIRIM), round(c.shape[0] / kat * ky * BIRIM)
        c = olcekle(c, w, h)
        if tablo is not None and pad != 'dur':
            c = boya(c, tablo)
        ton = ton or tonu(c)            # ilk poz (dur) renk ölçüsüdür
        c = esle(c, ton) if P.get('ton', True) else c
        c = cv2.copyMakeBorder(c, *[PAY * BIRIM] * 4, cv2.BORDER_CONSTANT, value=(0, 0, 0, 0))
        poz[pad]['yer'] = [round(sol[0] - PAY, 3), round(sol[1] - PAY, 3)]
        poz[pad]['bolge'] = bolgele(c, poz[pad]['eklem'], [P.get('etki', {}).get(k.split('_')[0], e) for k, e in zip(kemik, etki)], kemik, np.float32(poz[pad]['yer']), [k for k in kemik if k not in P['yalniz']] if 'yalniz' in P else P.get('yok', ()), P.get('kati', False), T.get('sert', {}), {k: [b(v) for v in q] for k, q in P.get('bolge', {}).items()}, P.get('govde'))
        if 'govde' in P:                # kollar gövdeden ayrı: aradaki örgü erken kopar
            poz[pad]['yirt'] = 0.36
        hucre.append((pad, c))
    for pad, P in T['pozlar'].items():      # 'otur': çizim aci pozunun yerine oturur
        if 'otur' in P:
            C = poz[P['resim']]
            if 'al' in P:                   # yalnız sayılan kemikler çizimdeki duruşunu alır, ötekiler aci'daki yerinde
                i = kemik.index(P['otur'])
                kay = [poz[pad]['eklem'][i][j % 2] - C['eklem'][i][j % 2] for j in range(4)]
                if not C.get('kuruldu'):    # çizimde kullanılmayan kemik gövdeyle aynı dönüşümü alsın
                    C['kuruldu'] = True
                    C['eklem'] = [c if k in P['al'] else [round(v - u, 2) for v, u in zip(e, kay)] for k, c, e in zip(kemik, C['eklem'], poz[pad]['eklem'])]
                poz[pad].update(hedef=C['hedef'], eklem=[[round(v + u, 2) for v, u in zip(c, kay)] if k in P['al'] else e for k, c, e in zip(kemik, C['eklem'], poz[pad]['eklem'])])
                for k, y in T.get('yerine', {}).items():
                    for E in (C['eklem'], poz[pad]['eklem']):
                        E[kemik.index(k)] = list(E[kemik.index(y)])
                continue
            E = C['eklem'] if P['otur'] == 'yer' else oturt(C['eklem'], poz[pad]['eklem'], kemik, [] if P.get('havada') else ik, P['otur'], P.get('yuksek', 0))
            poz[pad].update(eklem=E, hedef=C['hedef'])
    # raf düzeni
    hucre.sort(key=lambda v: -v[1].shape[0])
    G, x, y, raf, yerler = 4096, 0, 0, 0, [[]]
    for pad, c in hucre:                    # sığmayan pozlar ikinci atlasa geçer: AD_2.webp
        h, w = c.shape[:2]
        if x + w > G:
            x, y, raf = 0, y + raf, 0
        if y + h > G:
            yerler.append([])
            x = y = raf = 0
        yerler[-1].append((pad, c, x, y))
        x, raf = x + w, max(raf, h)
    D = os.path.join(KOK, 'assets', 'hd', 'poz')
    os.makedirs(D, exist_ok=True)
    boylar = []
    for i, L in enumerate(yerler):
        son = np.zeros(((max(y + c.shape[0] for _, c, x, y in L) + 3) // 4 * 4, (max(x + c.shape[1] for _, c, x, y in L) + 3) // 4 * 4, 4), np.uint8)
        for pad, c, x, y in L:
            son[y:y + c.shape[0], x:x + c.shape[1]] = c
            poz[pad]['hucre'] = [x, y, c.shape[1], c.shape[0]]
            if i:
                poz[pad]['atlas'] = i
        boylar.append([son.shape[1], son.shape[0]])
        yol = os.path.join(D, ad + ('_%d' % (i + 1) if i else '') + '.webp')
        cv2.imwrite(yol, son, [cv2.IMWRITE_WEBP_QUALITY, 94])
        if not os.path.exists(yol + '.import'):      # sıkıştırma ve mip ayarı öteki atlaslarla aynı
            s = open(os.path.join(D, 'komiser.webp.import')).read()
            open(yol + '.import', 'w').write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n' + s[s.index('[params]'):])
    json.dump({'kemik': kemik, 'ebeveyn': [kemik.index(eb) if eb else -1 for _, eb, *_ in IS], 'etki': etki, 'izgara': IZGARA,
               'duz': [i for i, k in enumerate(IS) if k[4]], 'es': es, 'ayna': T.get('nokta_ayna', False),
               'birim': BIRIM, 'boy': boylar, 'pozlar': poz, 'dizi': dizi, 'yuru': yuru, 'dongu': T.get('dongu', []),
               **({k: T[k] for k in ('mekanik', 'kopuk') if k in T}), **({'ik': [[kemik.index(k) for k in z] for z in ik]} if ik else {}),
               **({'sis': [kemik.index(k) for k in T['sis']]} if 'sis' in T else {}), **({'adim': 4 * T['yuruyus']['genlik']} if 'yuruyus' in T else {}),
               **({'yuru~': ['kadim%d' % i for i in range(8)]} if 'yuruyus~' in T else {})},
              open(os.path.join(D, ad + '.json'), 'w'), ensure_ascii=False, separators=(',', ':'))
    if '--bak' in sys.argv:
        bak(sys.argv[sys.argv.index('--bak') + 1], son, poz, kemik, IS, T.get('sis', []))
    print(ad, boylar, {k: v.get('hucre') for k, v in poz.items()})


main()
