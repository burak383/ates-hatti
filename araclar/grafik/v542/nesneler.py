"""v5.42: kullanicinin cizdirdigi NESNE sayfalarini (kaynak/*.png, saf siyah zemin) oyuna kazir.
Ortak yontem kutup.py'de (v5.41 orumcek.py ile ayni: alan ortalamasi + ortak palet + tam piksel capa).

  dronlar.png        -> dron_s_0..5 / dron_k_0..5 / dron_a_0..5        (assets/v57/sprite + capalar.json)
  sandik.png         -> sandik_dus_0..5 / sandik_ini_0..3 / sandik_ac_0..5
  tank.png           -> arac_h_0..5, arac_hasar_0..3, arac_yik_0..7 (govde), arac_kule_0..9, arac_namlu
  siper.png          -> siper_a_0..3 (saglam, delikli, catlak, yikik)
  gecis_araclari.png -> assets/gecis/helikopter2.png, kamyon2.png (+ kamyon2_on, kamyon2_kapak),
                        tekne2.png (+ tekne2_on), mekik2.png
Eski gorseller SILINMEZ; her nesnede koddaki bir ESKI_* sabiti eskiyi geri acar.

    python3 nesneler.py [dron sandik tank siper gecis]     # yazar (varsayilan: hepsi)
    python3 nesneler.py --kontak DIZIN [adlar]             # kontak sayfalari (kaynak <-> oyun), yazmaz
"""
import sys

from kutup import *   # noqa: F401,F403

ISLER = {}


def is_(ad):
    def d(f):
        ISLER[ad] = f
        return f
    return d


# =============================================================== DRON ===============================
DRON_OLCEK = 0.105      # ~190 px (pervane dahil) -> ~20 px, yukseklik ~16 px (oyuncu basi boyu)


@is_("dron")
def dron():
    B = yukle("dronlar.png")
    M = maske_yap(B)
    sat = [(a, b) for a, b in araliklar(M.sum(1), 14)]
    assert len(sat) == 3
    kareler, adlar, kaynak = [], [], []
    for r, (a, b) in enumerate(sat):
        cols = araliklar(M[a:b + 1].sum(0), 12)
        assert len(cols) == 6, cols
        for i, (c0, c1) in enumerate(cols):
            rgb, m, x0, y0 = yama(B, M, c0, c1, a, b)
            # capa: pervane gobegi (ust %30 kutusunun x ortasi), govdenin dikey ortasi
            ys, xs = np.nonzero(m)
            h = ys.max() - ys.min()
            ust = ys < ys.min() + 0.3 * h
            cx = (xs[ust].min() + xs[ust].max()) / 2.0
            cy = ys.min() + 0.58 * h
            kareler.append((rgb, m, (cx, cy)))
            adlar.append("dron_%s_%d" % ("ska"[r], i))
            kaynak.append(Image.fromarray(B[a - 6:b + 7, c0 - 6:c1 + 7].astype(np.uint8)))
    sonuc, pal = toplu(kareler, [DRON_OLCEK] * len(kareler), 36)
    return [(ad, k, cp, kaynak[i], DRON_OLCEK) for i, (ad, (k, cp)) in enumerate(zip(adlar, sonuc))]


def gol_temizle(rgb, m, parlak=45, yaricap=3):
    """Zemin golgesi gibi cok koyu, govdeye bitisik olmayan lekeleri atar: parlak cekirdegin yaricap
    kadar genislemesi disindaki maske piksellerini siler (koyu anahat korunur)."""
    p = ndimage.binary_opening(rgb.max(2) > parlak, structure=np.ones((2, 2)))
    return m & ndimage.binary_dilation(p, iterations=yaricap)


# =============================================================== SANDIK =============================
# Kaynakta satir basina sandik boyu farkli (paraşütte kucuk, acilista buyuk): sandik gövdesi her satirda
# ~24 px olacak sekilde satira ozgu olcek.
SANDIK_OLCEK = [0.247, 0.212, 0.167]


def silah_sil(B):
    """Son karedeki (acik sandik + altin isik) cizili silahi siler: notr (gri / siyah) silah pikselleri
    siyaha (saydam) doner, etrafindaki isik huzmeleri kalir; oyun kendi silah ikonunu cizer."""
    B = B.copy()
    x0, x1, y0, y1 = 1240, 1400, 835, 905
    sub = B[y0:y1, x0:x1]
    notr = (sub.max(2) - sub.min(2) < 60) & (sub.max(2) > 6)
    notr = ndimage.binary_dilation(notr, iterations=2)
    sub[notr] = 0
    B[y0:y1, x0:x1] = sub
    return B


@is_("sandik")
def sandik():
    B = silah_sil(yukle("sandik.png"))
    M0 = maske_yap(B)
    sat = araliklar(M0.sum(1), 14)
    assert len(sat) == 3
    beklenen = [6, 4, 6]
    kareler, adlar, olcekler, kaynak = [], [], [], []
    for r, (a, b) in enumerate(sat):
        cols = araliklar(M0[a:b + 1].sum(0), 12)
        assert len(cols) == beklenen[r], (r, cols)
        for i, (c0, c1) in enumerate(cols):
            rgb, m, x0, y0 = yama(B, M0, c0, c1, a, b)
            m = gol_temizle(rgb, m)
            ys, xs = np.nonzero(m)
            alt = ys.max()
            if r == 1:    # paraşüt kubbesinin ortasi (sandik altinda toz var: simetrik degil)
                ust = ys < ys.min() + 110
                cx = (xs[ust].min() + xs[ust].max()) / 2.0
            else:         # sandigin taban satirlari
                ta = ys > alt - 40
                cx = (xs[ta].min() + xs[ta].max()) / 2.0
            kareler.append((rgb, m, (cx, alt + 1.0)))
            adlar.append(["sandik_dus_%d", "sandik_ini_%d", "sandik_ac_%d"][r] % i)
            olcekler.append(SANDIK_OLCEK[r])
            kaynak.append(Image.fromarray(B[a - 6:b + 7, c0 - 6:c1 + 7].astype(np.uint8)))
    sonuc, pal = toplu(kareler, olcekler, 40)
    return [(ad, k, cp, kaynak[i], olcekler[i]) for i, (ad, (k, cp)) in enumerate(zip(adlar, sonuc))]


# =============================================================== SIPER ==============================
SIPER_OLCEK = 0.10       # ~416 px -> ~42 px genis, ~24 px yuksek


@is_("siper")
def siper():
    B = yukle("siper.png")
    M = maske_yap(B)
    sat = araliklar(M.sum(1), 14)
    assert len(sat) == 1
    a, b = sat[0]
    cols = araliklar(M[a:b + 1].sum(0), 20)
    assert len(cols) == 4, cols
    kareler, kaynak = [], []
    for i, (c0, c1) in enumerate(cols):
        rgb, m, x0, y0 = yama(B, M, c0, c1, a, b)
        ys, xs = np.nonzero(m)
        alt = ys.max()
        ta = ys > alt - 25
        cx = (xs[ta].min() + xs[ta].max()) / 2.0      # ayak plakalarinin ortasi
        kareler.append((rgb, m, (cx, alt + 1.0)))
        kaynak.append(Image.fromarray(B[a - 6:b + 7, c0 - 6:c1 + 7].astype(np.uint8)))
    sonuc, pal = toplu(kareler, [SIPER_OLCEK] * 4, 40)
    return [("siper_a_%d" % i, k, cp, kaynak[i], SIPER_OLCEK) for i, (k, cp) in enumerate(sonuc)]


# =============================================================== TANK ===============================
TANK_OLCEK = 0.28        # tank govdesi 170 px -> ~48 px (eski arac_govde 48 px)
TANK_KES = 63            # kule / govde kesme cizgisi: zeminden yukari (kaynak px); kare basina yeniden bulunur
NAMLU_X = 54             # namlunun mantlet yuzu: govde merkezinden saga (kaynak px)
NAMLU_Y = (70, 100)      # namlu bandi: zeminden yukari (kaynak px)
ALEV_KES = [454, 675, 923, 1162]   # satir 2, kare 2-5: namlu agzi frenin sag kenari (kaynak mutlak x)


def tank_kes(rgb, m):
    """(zemin_y, merkez_x, kesme_y) kaynak yamasinda."""
    ys, xs = np.nonzero(m)
    zemin = ys.max()
    ta = ys > zemin - 45
    ax = (xs[ta].min() + xs[ta].max()) / 2.0
    lo, hi = int(zemin - TANK_KES - 14), int(zemin - TANK_KES + 10)
    x0, x1 = int(ax - 50), int(ax + 40)
    sat = rgb[lo:hi, x0:x1].sum(2).mean(1)
    kes = lo + int(np.argmin(sat))
    return zemin, ax, kes


@is_("tank")
def tank():
    B = yukle("tank.png")
    M = maske_yap(B)
    sat = araliklar(M.sum(1), 14)
    assert len(sat) == 4, sat
    hucre = [araliklar(M[sat[0][0]:sat[0][1] + 1].sum(0), 12),
             esit_sutunlar(M, sat[1][0], sat[1][1], 6),
             araliklar(M[sat[2][0]:sat[2][1] + 1].sum(0), 12),
             esit_sutunlar(M, sat[3][0], sat[3][1], 8)]
    assert len(hucre[0]) == 6 and len(hucre[2]) == 4, (hucre[0], hucre[2])
    kareler, adlar, kaynak, bilgi = [], [], [], []

    def ekle(ad, rgb, m, capa, src):
        kareler.append((rgb, m, capa))
        adlar.append(ad)
        kaynak.append(src)

    for r in (0, 2):
        for i, (c0, c1) in enumerate(hucre[r]):
            a, b = sat[r]
            rgb, m, x0, y0 = yama(B, M, c0, c1, a, b)
            zemin, ax, kes = tank_kes(rgb, m)
            yy = np.arange(m.shape[0])[:, None] * np.ones((1, m.shape[1]), int)
            xx = np.ones((m.shape[0], 1), int) * np.arange(m.shape[1])[None, :]
            ust = yy <= kes
            bant = (yy >= zemin - NAMLU_Y[1]) & (yy <= zemin - NAMLU_Y[0])
            namlu = m & bant & (xx >= ax + NAMLU_X - 4) & ust
            kule = m & ust & ~(bant & (xx >= ax + NAMLU_X))
            govde = m & ~ust
            src = Image.fromarray(B[a - 6:b + 7, c0 - 6:c1 + 7].astype(np.uint8))
            capa = (ax, zemin + 1.0)
            pre = ["arac_h_%d", "arac_hasar_%d"][r // 2] % i
            ekle(pre, rgb, govde, capa, src)
            ekle(["arac_kule_%d", "arac_hasar_kule_%d"][r // 2] % i, rgb, kule, capa, src)
            if r == 0 and i == 0:
                # namlu: mantlet yuzunde (NAMLU_X, bant ortasi) donen dikdortgen; capa = kok
                cy = zemin - (NAMLU_Y[0] + NAMLU_Y[1]) / 2.0
                ekle("arac_namlu", rgb, namlu, (ax + NAMLU_X, cy), src)
                bilgi.append(("namlu_capa_ground", zemin - cy))
    # top atisi: namlu alevi / dumani (satir 2, kare 2-5): frenin sagi
    a, b = sat[1]
    for k in range(4):
        c0, c1 = hucre[1][k + 1]
        rgb, m, x0, y0 = yama(B, M, c0, c1, a, b)
        zemin = np.nonzero(m)[0].max()
        cx = ALEV_KES[k] - x0
        yy, xx = np.mgrid[0:m.shape[0], 0:m.shape[1]]
        bant = (yy >= zemin - 150) & (yy <= zemin - 40)
        al = m & (xx > cx) & bant
        ys, xs = np.nonzero(al)
        cy = zemin - (NAMLU_Y[0] + NAMLU_Y[1]) / 2.0 - 3     # namlu hizasi (frende ~1-3 px sapma)
        ekle("arac_alev_%d" % k, rgb, al, (cx, cy), Image.fromarray(B[a - 6:b + 7, c0 - 6:c1 + 7].astype(np.uint8)))
    # patlama + enkaz (satir 4, 8 kare): tum tank tek parca
    a, b = sat[3]
    for i, (c0, c1) in enumerate(hucre[3]):
        rgb, m, x0, y0 = yama(B, M, c0, c1, a, b)
        ys, xs = np.nonzero(m)
        zemin = ys.max()
        ta = ys > zemin - 30
        ax = (xs[ta].min() + xs[ta].max()) / 2.0
        ekle("arac_yik_%d" % i, rgb, m, (ax, zemin + 1.0), Image.fromarray(B[a - 6:b + 7, c0 - 6:c1 + 7].astype(np.uint8)))
    sonuc, pal = toplu(kareler, [TANK_OLCEK] * len(kareler), 48, ara=1)
    return [(ad, k, cp, kaynak[i], TANK_OLCEK) for i, (ad, (k, cp)) in enumerate(zip(adlar, sonuc))]


# =============================================================== GECIS ARACLARI =====================
HELI_OLCEK = 0.30        # rotor + govde ~235 px -> ~71 px (eski helikopter karesi 72x34)
MEKIK_OLCEK = 0.29       # ~300 px -> ~88 px (eski mekik karesi 88x34)
KAMYON_OLCEK = 0.37      # ~306 px -> ~113 px (eski kamyon 114 px, kare 120x64)
TEKNE_OLCEK = 0.47       # govde ~297 px -> ~140 px (eski tekne 150 px)
KAMYON_KARE = (120, 64)  # kare boyu: ayak (tekerlek alti) kare altina oturur
YAN_BOLGE = (37, 222, 363, 422)   # kamyon kasa yan korkuluk bolgesi: (x0, x1, y0, y1) kaynak, kare 0'a gore ayarlanir
TEKNE_KUPESTE = (70, 190, 653, 671)   # tekne: kic guverte alcak duvar + korkuluk (kaynak mutlak x0,x1,y0,y1); koltuklar bu bolgenin ardinda


def sutun_hucre(M, a, b, n):
    c = araliklar(M[a:b + 1].sum(0), 12)
    return c if len(c) == n else esit_sutunlar(M, a, b, n)


def sheet(items, W=None, H=None, ax=None, ay=None, dy=0):
    """items: [(RGBA, capa)] -> tek serit (hframes). Capa kare icinde (ax, ay) noktasina oturur.
    W, H verilmezse en genis olcuye gore; dy: capanin kare merkezinden asagi kaymasi."""
    up = max(c[1] for _, c in items)
    dn = max(a.shape[0] - c[1] for a, c in items)
    lf = max(c[0] for _, c in items)
    rt = max(a.shape[1] - c[0] for a, c in items)
    if W is None:
        W = 2 * max(lf, rt)
        H = 2 * max(up - dy, dn + dy)
        ax, ay = W // 2, H // 2 + dy
    assert lf <= ax and rt <= W - ax and up <= ay and dn <= H - ay, ("sigmiyor", W, H, ax, ay, lf, rt, up, dn)
    out = np.zeros((H, W * len(items), 4), np.uint8)
    for i, (a, c) in enumerate(items):
        ox, oy = i * W + ax - c[0], ay - c[1]
        out[oy:oy + a.shape[0], ox:ox + a.shape[1]] = a
    return out, (W, H)


@is_("gecis")
def gecis():
    B = yukle("gecis_araclari.png")
    M = maske_yap(B)
    sat = araliklar(M.sum(1), 14)
    assert len(sat) == 4, sat
    kareler, adlar, kaynak, olc = [], [], [], []

    def ekle(ad, rgb, m, capa, src, o):
        kareler.append((rgb, m, capa))
        adlar.append(ad)
        kaynak.append(src)
        olc.append(o)

    def kay(a, b, c0, c1):
        return Image.fromarray(B[a - 6:b + 7, c0 - 6:c1 + 7].astype(np.uint8))

    # --- helikopter (6): rotor bulaniklasir; capa = govde (alt %65) kutusunun merkezi
    a, b = sat[0]
    for i, (c0, c1) in enumerate(sutun_hucre(M, a, b, 6)):
        rgb, m, x0, y0 = yama(B, M, c0, c1, a, b)
        ys, xs = np.nonzero(m)
        alt = ys > ys.min() + 0.35 * (ys.max() - ys.min())
        cx = (xs[alt].min() + xs[alt].max()) / 2.0
        cy = (ys[alt].min() + ys.max()) / 2.0
        ekle("heli_%d" % i, rgb, m, (cx, cy), kay(a, b, c0, c1), HELI_OLCEK)
    # --- kamyon (4): govde ust kenari + sol kenar ile hizala (gövde sallanmasi tekerlegi oynatmaz)
    a, b = sat[1]
    kam = []
    for i, (c0, c1) in enumerate(sutun_hucre(M, a, b, 4)):
        rgb, m, x0, y0 = yama(B, M, c0, c1, a, b)
        ys, xs = np.nonzero(m)
        sol, ust, alt = xs.min(), ys.min(), ys.max()
        kam.append((rgb, m, sol, ust, alt, x0, y0, (c0, c1)))
    h0 = kam[0][4] - kam[0][3]
    w0 = (kam[0][1].any(0).nonzero()[0].max() - kam[0][2])
    for i, (rgb, m, sol, ust, alt, x0, y0, (c0, c1)) in enumerate(kam):
        capa = (sol + w0 / 2.0, ust + h0 + 1.0)
        ekle("kamyon_%d" % i, rgb, m, capa, kay(a, b, c0, c1), KAMYON_OLCEK)
        if i == 0:
            # yan korkuluk (on katman): bolgedeki parlak cubuk / direk pikselleri (karanlik bosluklar kasa icini gosterir)
            rx0, rx1, ry0, ry1 = YAN_BOLGE
            yy, xx = np.mgrid[0:m.shape[0], 0:m.shape[1]]
            bolge = (xx >= rx0 - x0) & (xx <= rx1 - x0) & (yy >= ry0 - y0) & (yy <= ry1 - y0)
            bar = bolge & m & (rgb.max(2) > 62)
            bar = ndimage.binary_closing(bar, structure=np.ones((2, 2))) & bolge
            ekle("kamyon_on", rgb, bar, capa, kay(a, b, c0, c1), KAMYON_OLCEK)
    # --- tekne (4): yesil govde kutusu (kopuk disinda), omurga = waterline
    a, b = sat[2]
    tek = []
    for i, (c0, c1) in enumerate(sutun_hucre(M, a, b, 4)):
        rgb, m, x0, y0 = yama(B, M, c0, c1, a, b)
        yesil = m & (rgb[:, :, 1] > rgb[:, :, 2] + 12) & (rgb[:, :, 1] > rgb[:, :, 0] - 5) & (rgb.max(2) > 60)
        yesil = ndimage.binary_opening(yesil, structure=np.ones((3, 3)))
        ys, xs = np.nonzero(yesil)
        tek.append((rgb, m, xs.min(), xs.max(), ys.max(), x0, y0, (c0, c1)))
    for i, (rgb, m, sol, sag, alt, x0, y0, (c0, c1)) in enumerate(tek):
        capa = ((sol + sag) / 2.0, alt + 1.0)
        ekle("tekne_%d" % i, rgb, m, capa, kay(a, b, c0, c1), TEKNE_OLCEK)
        if i == 0:
            rx0, rx1, ry0, ry1 = TEKNE_KUPESTE
            yy, xx = np.mgrid[0:m.shape[0], 0:m.shape[1]]
            bolge = (xx >= rx0 - x0) & (xx <= rx1 - x0) & (yy >= ry0 - y0) & (yy <= ry1 - y0)
            ekle("tekne_on", rgb, bolge & m, capa, kay(a, b, c0, c1), TEKNE_OLCEK)
    # --- mekik (4): burun kenari sabit; capa = govdenin merkezi (alev solda)
    a, b = sat[3]
    mek = []
    for i, (c0, c1) in enumerate(sutun_hucre(M, a, b, 4)):
        rgb, m, x0, y0 = yama(B, M, c0, c1, a, b)
        ys, xs = np.nonzero(m)
        mek.append((rgb, m, xs.max(), ys, xs, x0, y0, (c0, c1)))
    w0 = None
    for i, (rgb, m, sag, ys, xs, x0, y0, (c0, c1)) in enumerate(mek):
        if w0 is None:
            w0 = xs.max() - xs.min()
        sagpx = xs > sag - 0.6 * w0
        cy = (ys[sagpx].min() + ys[sagpx].max()) / 2.0
        ekle("mekik_%d" % i, rgb, m, (sag - w0 / 2.0, cy), kay(a, b, c0, c1), MEKIK_OLCEK)
    sonuc, pal = toplu(kareler, olc, 56, ara=1)
    return [(ad, k, cp, kaynak[i], olc[i]) for i, (ad, (k, cp)) in enumerate(zip(adlar, sonuc))]


def kapak_uret(kam_pal):
    """Kaynakta ayri arka kapak yok: eski kamyon_kapak (5 kare, 40x46) geometrisi korunur, renkleri yeni
    kamyonun zeytin tonlarina eslenir (parlaklik siralamasi)."""
    eski = np.array(Image.open(os.path.join(KOK, "assets/gecis/kamyon_kapak.png")).convert("RGBA"))
    op = eski[:, :, 3] > 0
    px = eski[op][:, :3].astype(float)
    lum = px @ np.array([0.3, 0.59, 0.11])
    zeytin = [c for c in kam_pal if c[1] > c[2] + 12 and c[1] >= c[0] - 6 and 30 < max(c) < 170]
    zeytin.sort(key=lambda c: c[0] * .3 + c[1] * .59 + c[2] * .11)
    zeytin = np.array(zeytin, float)
    out = eski.copy()
    yeni = np.zeros_like(px)
    for k in range(len(px)):
        l = lum[k]
        if l < 38:
            yeni[k] = px[k]
        elif px[k][0] > px[k][2] + 60 and px[k][1] > 100 and px[k][2] < 80:
            yeni[k] = px[k]          # turuncu serit varsa korunur
        else:
            t = np.clip((l - 38) / (170 - 38), 0, 1)
            yeni[k] = zeytin[min(len(zeytin) - 1, int(t * len(zeytin)))]
    out[op, :3] = yeni.astype(np.uint8)
    return out


def gecis_yaz():
    ogeler = gecis()
    by = {a: (k, cp) for (a, k, cp, _s, _o) in ogeler}
    GECIS_DIR_ = GECIS_DIR
    # helikopter / mekik: kare merkezinde capa
    heli, (hw, hh) = sheet([by["heli_%d" % i] for i in range(6)])
    yaz_png(os.path.join(GECIS_DIR_, "helikopter2.png"), heli)
    mek, (mw, mh) = sheet([by["mekik_%d" % i] for i in range(4)])
    yaz_png(os.path.join(GECIS_DIR_, "mekik2.png"), mek)
    # kamyon: kare 120x64, capa (ortada, altta) = (60, 64)
    kam, kz = sheet([by["kamyon_%d" % i] for i in range(4)], W=KAMYON_KARE[0], H=KAMYON_KARE[1], ax=60, ay=64)
    yaz_png(os.path.join(GECIS_DIR_, "kamyon2.png"), kam)
    # yan korkuluk: tek parca; kirpilir, merkezi kamyon merkezine (60, 32) gore
    on, cp = by["kamyon_on"]
    onk, cpk = kirp(on, cp)
    yaz_png(os.path.join(GECIS_DIR_, "kamyon2_on.png"), onk)
    on_rel = (onk.shape[1] / 2.0 - cpk[0] + 0.0 - 0.0, 0.0)
    ex = onk.shape[1] / 2.0 - cpk[0]       # merkez - capa (capa x = kamyon merkezi)
    ey = onk.shape[0] / 2.0 - cpk[1]       # capa y = kamyon alti: merkez + 32 gore
    print("kamyon on_rel = Vector2(%.1f, %.1f)  (kamyon merkezine gore; kare 120x64)" % (ex, ey + 32.0))
    cks = [kapak for kapak in [kapak_uret(palet_cikar([k for k, _ in [by["kamyon_0"]]], 24))]]
    yaz_png(os.path.join(GECIS_DIR_, "kamyon2_kapak.png"), cks[0])
    # tekne: 4 kare, omurga (waterline) kare merkezinin 20 px altinda
    tek, (tw, th) = sheet([by["tekne_%d" % i] for i in range(4)], dy=20)
    yaz_png(os.path.join(GECIS_DIR_, "tekne2.png"), tek)
    on, cp = by["tekne_on"]
    onk, cpk = kirp(on, cp)
    yaz_png(os.path.join(GECIS_DIR_, "tekne2_on.png"), onk)
    ex = onk.shape[1] / 2.0 - cpk[0]
    ey = onk.shape[0] / 2.0 - cpk[1]
    print("tekne on_rel = Vector2(%.1f, %.1f)  (tekne merkezine gore; kare %dx%d, omurga +20)" % (ex, ey + 20.0, tw, th))
    print("heli kare %dx%d, mekik kare %dx%d, kamyon kare %s, tekne kare %dx%d" % (hw, hh, mw, mh, kz, tw, th))


# =============================================================== yaz / kontak =======================
def yaz(adlar):
    capalar = capalar_oku()
    if "gecis" in adlar:
        gecis_yaz()
        adlar = [a for a in adlar if a != "gecis"]
    for ad in adlar:
        for (anahtar, a, cp, _s, _o) in ISLER[ad]():
            capa_yaz(capalar, anahtar, a, cp)
            print("yazildi %-18s %3dx%-3d capa %s" % (anahtar, a.shape[1], a.shape[0], cp))
    capalar_kaydet(capalar)


def kontak(dizin, adlar):
    for ad in adlar:
        ogeler = ISLER[ad]()
        sut = 6
        kontak_sayfa(dizin, "kontak_" + ad, [(s, k, cp) for (_a, k, cp, s, _o) in ogeler], Z=4, sut=sut,
                     olcek=ogeler[0][4])
        print("kontak:", ad, len(ogeler))


if __name__ == "__main__":
    a = sys.argv[1:]
    if a and a[0] == "--kontak":
        kontak(a[1], a[2:] or list(ISLER))
    else:
        yaz(a or list(ISLER))
