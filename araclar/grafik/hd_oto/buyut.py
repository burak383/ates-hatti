"""Büyük özgün çizimi olmayan karelerin HD sürümleri (Real-ESRGAN, bkz. sr.py). uret.py'den sonra çalıştırılır.
python3 buyut.py kare   -> assets/hd/oto (oto.json'a eklenir; taret, lazer, efekt, dron, tekne, kulübe...)
python3 buyut.py serit  -> assets/hd/serit/<klasör>/<ad>.webp (kare animasyonlu patronlar, 3 kat; game/serit.gd)
python3 buyut.py karo   -> assets/hd/karo/<tema>.webp (karo sayfaları, 4 kat; oyun/dunya/maske64.gdshader)
python3 buyut.py mermi  -> mermi parıltıları
python3 buyut.py iki DOSYA...  -> 4K geçişi: yukarıdakilerin çıktısını yerinde 2 kat büyütür
python3 buyut.py ufuk ESKI -> assets/hd/ufuk/NN.jpg (2x3 hücreli eski ufuk atlaslarından, 1920x960)"""
import glob, json, os, sys
import cv2, numpy as np
sys.dont_write_bytecode = True; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sr
R = os.path.dirname(os.path.abspath(__file__))+'/../../../assets/'
oku = lambda p: (lambda a: a if a.ndim == 3 and a.shape[2] == 4 else np.dstack([a[..., :3], np.full(a.shape[:2], 255, np.uint8)]))(cv2.imread(R+p, -1))
def ice(yol, tur='Image'):   # Image olarak içe aktarılır; oyun ölçüsü set_size_override ile verilir
    b = yol.replace('\\', '/').split('assets/')[-1]; open(yol+'.import', 'w').write(f'[remap]\n\nimporter="image"\ntype="{tur}"\n\n[deps]\n\nsource_file="res://assets/{b}"\n\n[params]\n')
def kenar(a, y=6):           # saydam yerlere komşu renk taşınır: süzgeçte koyu kenar olmasın
    m = (a[..., 3] < 110).astype(np.uint8); return a[..., :3] if not m.any() else np.zeros_like(a[..., :3]) if m.all() else cv2.inpaint(a[..., :3], m, y, cv2.INPAINT_TELEA)
def buyut(m, a):
    """BGRA -> 4 kat BGRA."""
    h, w = a.shape[:2]; p = 8; b = cv2.copyMakeBorder(a, p, p, p, p, cv2.BORDER_CONSTANT, value=(0, 0, 0, 0)) if a[..., 3].min() < 200 else cv2.copyMakeBorder(a, p, p, p, p, cv2.BORDER_REPLICATE)
    c = sr.buyut(m, kenar(b)[..., ::-1].copy())[..., ::-1]; al = cv2.resize(b[..., 3].astype(np.float32), None, fx=4, fy=4, interpolation=cv2.INTER_CUBIC)
    if ((a[..., 3] > 20) & (a[..., 3] < 235)).mean() < .02*(a[..., 3] > 0).mean()+1e-6: al = np.clip((al-92)/72, 0, 1)*255   # sert kenarlı piksel çizim
    return np.dstack([c, np.clip(al, 0, 255).astype(np.uint8)])[p*4:-p*4, p*4:-p*4]
def kare():
    m = sr.model('RealESRGAN_x4plus_anime_6B'); T = json.load(open(R+'hd/oto/oto.json')); S = json.load(open(R+'sprites.json')); at = oku('sprites.png'); n = 0; is_ = {}
    for d in ('v542/efekt', 'v554/taret', 'v57/sprite'):
        c = json.load(open(R+d+'/capalar.json'))
        for k in c:
            if (d != 'v57/sprite' or k.startswith(('dron_s_', 'sicrayan_olum_', 'ytaret_'))) and os.path.exists(f'{R}{d}/{k}.png'): is_[k] = (oku(f'{d}/{k}.png'), c[k][0], c[k][1])
    for k, v in S.items():
        if k.split('_')[0] in ('dusen', 'siren', 'uzayli') or k in ('akbaba_roket_0', 'akbaba_roket_1') or k[:5] in ('e_02_', 'e_12_', 'e_13_', 'e_14_', 'e_29_', 'e_2a_', 'e_2b_', 'e_2c_', 'e_2d_', 'e_2e_', 'e_2f_', 'e_30_'):
            is_.setdefault(k, (at[v[1]:v[1]+v[3], v[0]:v[0]+v[2]], v[4], v[5]))
    for k, y in (('nehir_kulube', 'v53/kulube.png'), ('nehir_kutuk', 'v53/kutuk.png'), ('nehir_dusman_botu_0', 'v57/dusman_botu_0.png'), ('nehir_dusman_botu_1', 'v57/dusman_botu_1.png')): is_[k] = (oku(y), 0, 0)
    for k, (a, x, y) in is_.items():
        if k in T: continue      # elle çizilmiş HD kare varsa dokunma
        cv2.imwrite(f'{R}hd/oto/{k}.png', buyut(m, a)); ice(f'{R}hd/oto/{k}.png'); T[k] = [x, y, a.shape[1], a.shape[0]]; n += 1
    json.dump(dict(sorted(T.items())), open(R+'hd/oto/oto.json', 'w'), separators=(',', ':')); print(n, 'kare', len(T))
def serit():
    m = sr.model('RealESRGAN_x4plus_anime_6B')
    for d in ('v554/patron/kaya', 'v554/patron/tirpan', 'v554/patron/zehir_tanki', 'v543/patron/kale'):
        o = f'{R}hd/serit/{os.path.basename(d)}'; os.makedirs(o, exist_ok=True)
        for f in sorted(glob.glob(f'{R}{d}/*.png')):
            a = cv2.imread(f, -1); h, w = a.shape[:2]; c = np.zeros((h*3, w*3, 4), np.uint8)
            for x in range(0, w, h):
                p = a[:, x:x+h]; ys, xs = np.nonzero(p[..., 3] > 8)
                if not len(ys): continue
                y0, y1, x0, x1 = max(ys.min()-2, 0), min(ys.max()+3, h), max(xs.min()-2, 0), min(xs.max()+3, h); b = buyut(m, p[y0:y1, x0:x1])
                c[y0*3:y1*3, (x+x0)*3:(x+x1)*3] = cv2.resize(b, ((x1-x0)*3, (y1-y0)*3), interpolation=cv2.INTER_AREA)
            y = f'{o}/{os.path.basename(f)[:-4]}.webp'; cv2.imwrite(y, c, [cv2.IMWRITE_WEBP_QUALITY, 92]); ice(y); print(y[-30:], flush=True)
def karo():
    m = sr.model('RealESRGAN_x4plus_anime_6B'); os.makedirs(R+'hd/karo', exist_ok=True)
    for f in ['tiles.png']+sorted(os.path.relpath(x, R) for x in glob.glob(R+'*/tiles.png')+glob.glob(R+'v554/zemin/*/tiles_*.png')):
        a = oku(f); h, w = a.shape[:2]; o = np.zeros((h*4, w*4, 4), np.uint8); gor = {}
        for y in range(0, h, 16):
            for x in range(0, w, 16):
                k = a[y:y+16, x:x+16]
                if not (k[..., 3] > 8).any(): continue
                b = k.tobytes()
                if b not in gor:   # kendi tekrarıyla çevrilir: yan yana gelince dikiş görünmez
                    q = np.tile(k, (3, 3, 1))[6:42, 6:42]; dolu = k[..., 3].min() > 200; r = buyut(m, q) if dolu else buyut(m, cv2.copyMakeBorder(k, 10, 10, 10, 10, cv2.BORDER_REPLICATE)); gor[b] = r[40:104, 40:104]
                o[y*4:y*4+64, x*4:x*4+64] = gor[b]
        ad = f[:-4].replace('/', '_'); cv2.imwrite(f'{R}hd/karo/{ad}.webp', o, [cv2.IMWRITE_WEBP_QUALITY, 95]); ice(f'{R}hd/karo/{ad}.webp'); print(ad, len(gor), flush=True)
    for t in ('demir', 'cekirdek'):   # 256x256 döşenen büyük duvar dokusu
        a = np.tile(oku(f'{t}/duvar_doku.png'), (3, 3, 1))[240:528, 240:528]; y = f'{R}hd/karo/{t}_duvar_doku.webp'; cv2.imwrite(y, buyut(m, a)[64:1088, 64:1088, :3], [cv2.IMWRITE_WEBP_QUALITY, 92]); ice(y)
def ufuk(eski):
    m = sr.model('realesr-general-x4v3'); bul = lambda x: cv2.GaussianBlur(x, (0, 0), 6); os.makedirs(R+'hd/ufuk', exist_ok=True)
    for n in range(21):
        A = cv2.imread(f'{eski}/ufuk{1+n//6}.png'); h, w = A.shape[0]//3, A.shape[1]//2; i = n % 6; c = A[i//2*h:(i//2+1)*h, i % 2*w:(i % 2+1)*w]
        b = sr.buyut(m, c[..., ::-1].copy())[..., ::-1].astype(np.float32); k = cv2.resize(c, (w*4, h*4), interpolation=cv2.INTER_CUBIC).astype(np.float32); o = b+.45*(k-bul(k)-(b-bul(b)))   # ince doku kaybolmasın
        cv2.imwrite(f'{R}hd/ufuk/{n+1:02d}.jpg', np.clip(cv2.resize(o, (1920, round(1920*h/w)), interpolation=cv2.INTER_AREA), 0, 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90])
def mermi():
    """assets/mermi -> assets/hd/oto/mermi_<ad>.png (8 kat, yumuşak hâleli)."""
    T = json.load(open(R+'hd/oto/oto.json'))
    for f in sorted(glob.glob(R+'mermi/*.png')):
        a = cv2.imread(f, -1).astype(np.float32); ad = 'mermi_'+os.path.basename(f)[:-4]; h, w = a.shape[:2]; q = np.dstack([a[..., :3]*a[..., 3:]/255, a[..., 3:]])
        q = cv2.GaussianBlur(cv2.resize(cv2.copyMakeBorder(q, 1, 1, 1, 1, cv2.BORDER_CONSTANT), None, fx=8, fy=8, interpolation=cv2.INTER_CUBIC), (0, 0), 4.2).clip(0, 255)[8:-8, 8:-8]
        x, y = np.meshgrid(np.arange(w*8), np.arange(h*8)); k = np.clip(np.minimum(np.minimum(x, w*8-1-x), np.minimum(y, h*8-1-y))/7, 0, 1); al = ((q[..., 3:]-26)*1.113).clip(0, 255)*k[..., None]
        cv2.imwrite(f'{R}hd/oto/{ad}.png', np.dstack([(q[..., :3]*255/np.maximum(q[..., 3:], 1)).clip(0, 255), al]).astype(np.uint8)); ice(f'{R}hd/oto/{ad}.png'); T[ad] = [0, 0, w, h]
    json.dump(dict(sorted(T.items())), open(R+'hd/oto/oto.json', 'w'), separators=(',', ':'))
def duz(al, s=3.2):   # sert kenarlı saydamlıkta piksel basamakları yuvarlanır; duman ve ışık olduğu gibi kalır
    if ((al > 30) & (al < 225)).sum() > .22*(al > 30).sum(): return al
    return np.clip((cv2.GaussianBlur(al.astype(np.float32), (0, 0), s)-128)*2.6+128, 0, 255).astype(np.uint8)
def iki(*yollar):
    """4K (ekran 426x240 birim, 9 kat) için ikinci geçiş: dosyayı yerinde 2 kat büyütür. Her dosyaya bir kez uygulanır."""
    m = sr.model('realesr-animevideov3')
    def cift(a, kat=2):   # BGRA -> kat x
        h, w = a.shape[:2]; c = cv2.resize(sr.buyut(m, kenar(a)[..., ::-1].copy())[..., ::-1], (round(w*kat), round(h*kat)), interpolation=cv2.INTER_AREA)
        return np.dstack([c, duz(cv2.resize(a[..., 3], (round(w*kat), round(h*kat)), interpolation=cv2.INTER_CUBIC))])
    for y in yollar:
        a = cv2.imread(y, -1); a = a if a.shape[2] == 4 else np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]); h, w = a.shape[:2]
        if '/karo/' in y and 'duvar_doku' not in y:   # karo karo, kendi tekrarıyla
            o = np.zeros((h*2, w*2, 4), np.uint8); gor = {}
            for r in range(0, h, 64):
                for x in range(0, w, 64):
                    k = a[r:r+64, x:x+64]; b = k.tobytes()
                    if not (k[..., 3] > 8).any(): continue
                    if b not in gor: gor[b] = cift(np.tile(k, (3, 3, 1))[52:140, 52:140] if k[..., 3].min() > 200 else cv2.copyMakeBorder(k, 12, 12, 12, 12, cv2.BORDER_REPLICATE))[24:152, 24:152]
                    o[r*2:r*2+128, x*2:x*2+128] = gor[b]
        elif a[..., 3].min() < 255:
            o = np.zeros((h*2, w*2, 4), np.uint8); n, _, st, _ = cv2.connectedComponentsWithStats(cv2.dilate((a[..., 3] > 4).astype(np.uint8), np.ones((25, 25), np.uint8)))
            for x, r, g, u, _ in st[1:]: v = cift(a[r:r+u, x:x+g]); t = o[r*2:(r+u)*2, x*2:(x+g)*2]; t[:] = np.where(v[..., 3:] >= t[..., 3:], v, t)
        else:                                          # tam ekran resimler: 4K genişlik, ince doku korunur
            kat = 4608/1920 if '/ufuk/' in y else 2 if 'doku' in y else 3840/w; o = cift(a, kat)[..., :3].astype(np.float32); c = cv2.resize(a[..., :3], o.shape[1::-1], interpolation=cv2.INTER_CUBIC).astype(np.float32); f = lambda i: i-cv2.GaussianBlur(i, (0, 0), 3); o = np.clip(o+.35*(f(c)-f(o)), 0, 255).astype(np.uint8)
        cv2.imwrite(y, o, {'webp': [cv2.IMWRITE_WEBP_QUALITY, 90], 'jpg': [cv2.IMWRITE_JPEG_QUALITY, 90]}.get(y.rsplit('.', 1)[1], [])); print(y, o.shape, flush=True)
if __name__ == '__main__': globals()[sys.argv[1]](*sys.argv[2:])
