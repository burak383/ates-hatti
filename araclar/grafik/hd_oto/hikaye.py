"""Hikâye panellerinin HD sürümü. v545/kaynak/hikaye_*.png (2172x724) -> assets/hd/hikaye/<ad>.jpg + <ad>_m.png
Eski komando silinir, yerine kosu10 / komando / tirman05 atlaslarındaki yeni komando ışığa uydurularak konur.
Maske: R = MAVİ rolünün, G = KIZIL rolünün renklenen kumaş ve plakaları (game/sahne/zirh20.gdshader boyar)."""
import os, sys, glob
import numpy as np, cv2
KOK = os.path.dirname(os.path.abspath(__file__))+'/../../..'; SRC = KOK+'/araclar/grafik/v545/kaynak/hikaye_'; CIK = KOK+'/assets/hd/hikaye/'
os.makedirs(CIK, exist_ok=True)
AT = {n: cv2.cvtColor(cv2.imread(f'{KOK}/assets/hd/{n}.png', -1), cv2.COLOR_BGRA2RGBA) for n in ('kosu10', 'komando', 'tirman05')}
def fig(n, x0, y0, x1, y1):
    a = AT[n][y0:y1, x0:x1].copy(); k, l, st, _ = cv2.connectedComponentsWithStats((a[..., 3] > 40).astype(np.uint8)); b = 1+st[1:, 4].argmax(); m = cv2.dilate((l == b).astype(np.uint8), np.ones((3, 3), np.uint8)); a[m == 0] = 0
    ys, xs = np.nonzero(a[..., 3] > 40); return a[ys.min():ys.max()+1, xs.min():xs.max()+1]
P = {'nisan': fig('kosu10', 0, 640, 620, 1230), 'nisan2': fig('kosu10', 632, 640, 1250, 1230), 'diz': fig('komando', 960, 680, 1240, 930), 'dur': fig('komando', 30, 620, 285, 935), 'uzat': fig('tirman05', 5, 940, 300, 1245), 'kos': fig('kosu10', 0, 40, 620, 600)}
# panel: [ [rol, poz, eski kutu, ayak x (gövde ortası), ayak y, boy, ayna, parlaklık, ortam payı], ... ]
Y = {
 'lab_enkaz': [['M', 'nisan', (345, 180, 725, 640), 520, 612, 430, 0, .92, .34]],
 'karakol': [['M', 'uzat', (520, 215, 960, 670), 700, 655, 440, 0, .95, .28]],
 'buzul_verici': [['K', 'nisan', (300, 100, 875, 665), 580, 655, 560, 0, .92, .34]],
 'cati_enkaz': [['M', 'diz', (1140, 150, 1640, 690), 1385, 672, 500, 0, .78, .38]],
 'fabrika_enkaz': [['K', 'nisan2', (355, 215, 630, 710), 480, 700, 490, 0, .85, .32]],
 'ikili': [['M', 'nisan', (425, 45, 800, 665), 640, 640, 590, 1, .88, .32], ['K', 'nisan2', (770, 70, 1135, 610), 950, 612, 560, 0, .9, .32]],
 'kalinti_kesif': [['M', 'nisan2', (260, 295, 495, 655), 365, 645, 345, 0, .72, .42]],
 'magara_yumurta': [['K', 'dur', (430, 265, 690, 690), 560, 680, 420, 0, .62, .48]],
 'meteor_yagmuru': [['K', 'dur', (170, 220, 455, 665), 300, 655, 430, 0, .58, .46]],
 'rafineri_yangin': [['K', 'nisan', (350, 45, 850, 690), 560, 680, 620, 0, .92, .32]],
 'reaktor_sonu': [['K', 'dur', (260, 140, 540, 625), 395, 612, 465, 0, .8, .36]],
 'roket': [['K', 'nisan2', (320, 205, 695, 685), 460, 672, 460, 0, .9, .34]],
 'son2_safak': [['K', 'dur', (548, 218, 772, 645), 655, 630, 415, 0, .66, .4], ['M', 'dur', (340, 215, 560, 645), 450, 628, 415, 0, .66, .4]],
 'tohum_krater': [['M', 'nisan2', (240, 230, 510, 650), 350, 640, 410, 0, .62, .46]],
 'ana_gemi': [['M', 'nisan', (300, 450, 460, 675), 380, 665, 215, 0, .62, .48], ['K', 'nisan2', (445, 455, 595, 692), 515, 684, 215, 0, .62, .48]],
}
# yakın planlar: eski çizim kalır, yeni zırh renklerine geçer: [rol, kutu]
R = {'cekirdek_harita_pelerinli': [['K', (0, 270, 285, 724)], ['M', (285, 250, 710, 724)]], 'zihin_yuz_pelerinli': [['K', (0, 285, 315, 724)], ['M', (315, 262, 775, 724)]],
     'general_koltuk': [['M', (0, 0, 600, 724)]], 'gizli_dosya': [['M', (0, 0, 660, 724)]], 'terminal_magma': [['M', (0, 60, 1015, 724)]], 'son_safak': [['K', (195, 205, 505, 560)], ['M', (505, 175, 870, 560)]]}
def ayir(im, kutu):
    x0, y0, x1, y1 = kutu; h, w = im.shape[:2]; pad = 60; X0, Y0, X1, Y1 = max(0, x0-pad), max(0, y0-pad), min(w, x1+pad), min(h, y1+pad)
    a = cv2.cvtColor(im[Y0:Y1, X0:X1], cv2.COLOR_RGB2BGR); s = .5; k = cv2.resize(a, None, fx=s, fy=s, interpolation=cv2.INTER_AREA); m = np.zeros(k.shape[:2], np.uint8)
    cv2.grabCut(k, m, (int((x0-X0)*s), int((y0-Y0)*s), int((x1-x0)*s)-1, int((y1-y0)*s)-1), np.zeros((1, 65)), np.zeros((1, 65)), 6, cv2.GC_INIT_WITH_RECT)
    m = ((m == 1) | (m == 3)).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)); n, l, st, _ = cv2.connectedComponentsWithStats(m)
    if n > 1: m = np.isin(l, [i for i in range(1, n) if st[i, 4] > .004*st[1:, 4].max()]).astype(np.uint8)
    o = np.zeros((h, w), np.uint8); o[Y0:Y1, X0:X1] = cv2.resize(m, (X1-X0, Y1-Y0), interpolation=cv2.INTER_LINEAR); return o
DX = {'ikili': [(-700, -300), (700, 1100)]}
def doldur(im, mask, dxler=None):
    """Maskeyi yan bölgelerden örneklenen dokuyla kapatır: yumuşak taban + en uygun yatay kopya."""
    m = cv2.dilate(mask, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (45, 45))); h, w = m.shape; ys, xs = np.nonzero(m); x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max(); hal = cv2.dilate(m, np.ones((41, 41), np.uint8)) & (1-m); en = None
    for dx in ([d for a, b in dxler for d in range(a, b, 12)] if dxler else list(range(-(x1-x0)-260, -(x1-x0)-20, 12))+list(range((x1-x0)+20, (x1-x0)+320, 12))):
        for dy in (-24, 0, 24):
            if x0+dx-25 < 0 or x1+dx+25 >= w or y0+dy < 0 or y1+dy >= h: continue
            M = np.float32([[1, 0, -dx], [0, 1, -dy]]); t = cv2.warpAffine(im, M, (w, h), borderMode=cv2.BORDER_REFLECT); mt = cv2.warpAffine(m, M, (w, h)); f = np.abs(t.astype(np.int16)-im).sum(2)[hal > 0].mean()+300*(mt[m > 0].mean())
            if en is None or f < en[0]: en = (f, t)
    if en is None: return cv2.inpaint(im, m*255, 9, cv2.INPAINT_TELEA)
    y = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 5)[..., None]; s = im.copy(); s[m > 0] = en[1][m > 0]
    try: s = cv2.seamlessClone(en[1], im, m*255, (int((x0+x1)//2), int((y0+y1)//2)), cv2.NORMAL_CLONE)
    except cv2.error: pass
    return s
def kumas(p):
    p = p.astype(np.float32)/255; return np.clip((p[..., 0]-np.maximum(p[..., 1], p[..., 2])-.025)/.205, 0, 1)**1.0
def isle(ad, cik):
    im = cv2.cvtColor(cv2.imread(SRC+ad+'.png'), cv2.COLOR_BGR2RGB); h, w = im.shape[:2]; MM = np.zeros((h, w, 3), np.float32)
    if ad in Y:
        L = Y[ad]; eski = [ayir(im, q[2]) for q in L]; temiz = im
        if ad == 'ikili': cv2.circle(eski[1], (1079, 305), 60, 1, -1)
        for i, e in enumerate(eski): temiz = doldur(temiz, e, [DX[ad][1]] if ad in DX else None)
        o = temiz.astype(np.float32)
        for q in L:
            rol, poz, kutu, fx, fy, boy, ayna, par, ort = q; a = P[poz]; k = boy/a.shape[0]; a = cv2.resize(a, None, fx=k, fy=k, interpolation=cv2.INTER_AREA if k < 1 else cv2.INTER_CUBIC)
            if ayna: a = a[:, ::-1]
            ah, aw = a.shape[:2]; ys, xs = np.nonzero(a[int(ah*.8):, :, 3] > 90); mx = int((xs.min()+xs.max())/2) if poz != 'uzat' else int(aw*.62); X, YY = fx-mx, fy-ah
            x0, y0, x1, y1 = kutu; cev = temiz[max(0, y0-40):min(h, y1+20), max(0, x0-120):min(w, x1+120)].reshape(-1, 3).astype(np.float32).mean(0); amb = cev/max(cev.max(), 1)
            rgb = a[..., :3].astype(np.float32); al = cv2.GaussianBlur(a[..., 3], (0, 0), .7).astype(np.float32)/255; km = kumas(a)
            yv = np.linspace(0, 1, ah)[:, None, None]; rgb = np.clip((rgb-118)*1.28+104, 0, 255); rgb = rgb*par*(1-ort+ort*amb*1.25)*(1.06-.26*yv)
            # kenar ışığı: arka planın parlak rengi silüet kenarına vurur
            ken = np.clip(al-cv2.GaussianBlur(np.roll(al, (6, 9 if not ayna else -9), (0, 1)), (0, 0), 2.2), 0, 1)[..., None]; top = np.percentile(temiz[max(0, y0-60):y1, max(0, x0-200):min(w, x1+200)].reshape(-1, 3), 96, axis=0); rgb = rgb*(1-ken*.2)+top*ken*.26
            # yer gölgesi
            g = np.zeros((h, w), np.float32); cv2.ellipse(g, (int(fx), int(fy-6*k)), (int(boy*.33), max(4, int(boy*.035))), 0, 0, 360, 1, -1); o *= (1-.55*cv2.GaussianBlur(g, (0, 0), boy*.02))[..., None]
            sx0, sy0 = max(0, -X), max(0, -YY); dx0, dy0 = max(0, X), max(0, YY); dw, dh = min(aw-sx0, w-dx0), min(ah-sy0, h-dy0); S = np.s_[sy0:sy0+dh, sx0:sx0+dw]; D = np.s_[dy0:dy0+dh, dx0:dx0+dw]
            if ad == 'lab_enkaz':   # su yansıması
                yh = min(h-fy, 96); yn = rgb[::-1][:yh*2:2][:yh]; ya = al[::-1][:yh*2:2][:yh]*np.linspace(.42, 0, yh)[:, None]; o[fy:fy+yh, X:X+aw] = o[fy:fy+yh, X:X+aw]*(1-ya[..., None])+yn*np.array([.5, .9, .5])*ya[..., None]
            A = al[S][..., None]; o[D] = o[D]*(1-A)+np.clip(rgb[S], 0, 255)*A; MM[D] *= (1-A); MM[D][..., 0 if rol == 'M' else 1] = np.maximum(MM[D][..., 0 if rol == 'M' else 1], km[S]*al[S])
        if ad == 'karakol':   # çip elde kalsın
            c = np.s_[255:360, 872:972]; e = np.hypot(*(np.mgrid[-1:1:105j, -1:1:100j])); v = np.clip((1-e)*2.2, 0, 1)[..., None]; o[c] = o[c]*(1-v)+im[c]*v
        im = np.clip(o, 0, 255).astype(np.uint8)
    elif ad in R:
        f = im.astype(np.float32)
        for rol, kutu in R[ad]:
            m = ayir(im, kutu) if ad != 'general_koltuk' else None
            if m is None: m = np.zeros((h, w), np.uint8); m[:, :270] = 1
            if ad == 'terminal_magma': m[:] = 0; cv2.fillPoly(m, [np.array([(0, 300), (170, 290), (200, 130), (330, 70), (560, 90), (620, 330), (570, 440), (980, 420), (1010, 530), (700, 724), (0, 724)])], 1)
            mm = cv2.GaussianBlur(cv2.erode(m, np.ones((3, 3), np.uint8)).astype(np.float32), (0, 0), 1.5); r, g, b = [f[..., i]/255 for i in range(3)]
            mavi = np.clip((b-np.maximum(r, g*.86)-.02)/.12, 0, 1)*(1-np.clip((g-r*1.3-.35)/.2, 0, 1))*mm; l = (r*.25+g*.45+b*.30); gum = np.dstack([l*1.24, l*1.22, l*1.27])*255
            f = f*(1-mavi[..., None])+np.clip(gum, 0, 255)*mavi[..., None]; MM[..., 0 if rol == 'M' else 1] = np.maximum(MM[..., 0 if rol == 'M' else 1], np.clip((r-np.maximum(g, b)*1.25-.05)/.16, 0, 1)*(1-np.clip((g-b*1.5-.06)/.08, 0, 1))*mm)
        im = np.clip(f, 0, 255).astype(np.uint8)
    cw = round(h*406/144); x = (w-cw)//2 if cw <= w else 0
    if cw > w: ch = round(w*144/406); y = (h-ch)//2; im, MM = im[y:y+ch], MM[y:y+ch]
    else: im, MM = im[:, x:x+cw], MM[:, x:x+cw]
    f = im.astype(np.float32); v = f[..., 0:1]; gri = np.minimum(f[..., 1:2], f[..., 2:3])*.66     # varsayılan renkler resme işlenir
    for i, ton in enumerate((np.array([44, 129, 213]), np.array([250, 37, 42]))): f = f*(1-MM[..., i:i+1])+np.clip(ton/255*v*1.08+gri, 0, 255)*MM[..., i:i+1]
    im = f.clip(0, 255).astype(np.uint8)
    cv2.imwrite(CIK+cik+'.jpg', cv2.cvtColor(cv2.resize(im, (1624, 576), interpolation=cv2.INTER_AREA), cv2.COLOR_RGB2BGR), [cv2.IMWRITE_JPEG_QUALITY, 91])
    if MM.max() > 0: cv2.imwrite(CIK+cik+'_m.png', cv2.cvtColor(cv2.resize((MM*255).clip(0, 255).astype(np.uint8), (812, 288), interpolation=cv2.INTER_AREA), cv2.COLOR_RGB2BGR))
AD = {'karakol': 'karakol_safak', 'cekirdek_harita_pelerinli': 'cekirdek_harita', 'zihin_yuz_pelerinli': 'zihin_yuz'}
ATLA = {'10lu_alternatif', 'cekirdek_harita', 'cekirdek_patlama_a', 'zihin_yuz', 'karakol_taslak', 'orman_spor_b', 'cip'}
if __name__ == '__main__':
    for p in sorted(glob.glob(SRC+'*.png')):
        ad = os.path.basename(p)[7:-4]
        if ad in ATLA or (len(sys.argv) > 1 and ad not in sys.argv[1:]): continue
        isle(ad, AD.get(ad, ad)); print(ad, end=' ', flush=True)
    c = cv2.imread(SRC+'cip.png')[24:594, 32:1640]; cv2.imwrite(CIK+'cip.jpg', cv2.resize(c, (1624, 576), interpolation=cv2.INTER_CUBIC), [cv2.IMWRITE_JPEG_QUALITY, 92])
    e = cv2.imread(SRC+'cip.png'); cv2.rectangle(e, (826, 458), (1488, 534), (32, 24, 6), -1); cv2.rectangle(e, (826, 458), (1488, 534), (190, 170, 40), 4); cv2.imwrite(CIK+'cip_en.jpg', cv2.resize(e[24:594, 32:1640], (1624, 576), interpolation=cv2.INTER_CUBIC), [cv2.IMWRITE_JPEG_QUALITY, 92])
    for p in glob.glob(CIK+'*.jpg')+glob.glob(CIK+'*_m.png'):
        b = os.path.basename(p); open(p+'.import', 'w').write(f'[remap]\n\nimporter="image"\ntype="Image"\n\n[deps]\n\nsource_file="res://assets/hd/hikaye/{b}"\n\n[params]\n')
