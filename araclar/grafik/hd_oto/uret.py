"""assets/hd/oto klasörünü ve oto.json tablosunu baştan üretir.
1) testler/_dok_dok.gd ile anahtarlar.txt karelerini /tmp/dump'a dök (keys.txt olarak kopyala)
2) python3 araclar/grafik/hd_oto/uret.py"""
import json, os, sys, glob
import numpy as np, cv2
from PIL import Image
sys.dont_write_bytecode = True; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import nesne, yaratik
KOK = os.path.dirname(os.path.abspath(__file__)); CIK = os.path.join(KOK, '../../../assets/hd/oto')
os.makedirs(CIK, exist_ok=True); [os.remove(f) for f in glob.glob(CIK+'/*')]
C = json.load(open('/tmp/dump/capa.json')); T = nesne.uret(CIK); T.update(yaratik.uret(CIK))
# Kalan piksel kareler dosya olarak büyütülmez: game/piksel_hd.gdshader ekranda yumuşatır.
# nehir: dal (arkada koyu ikinci kat), mayın, varil
D = np.asarray(Image.open(KOK+'/nano1215/dal_hd.png').convert('RGBA')); g, b = 82*8, 162*8
o = cv2.resize(D, (g, b), interpolation=cv2.INTER_AREA).astype(np.float32); ar = o[:, ::-1].copy(); ar[..., :3] *= .5; al = o[..., 3:4]/255; ab = ar[..., 3:4]/255
A = al+ab*(1-al); rgb = (o[..., :3]*al+ar[..., :3]*ab*(1-al))/np.maximum(A, 1e-3); s = np.zeros((168*8, g, 4), np.uint8); s[:b] = np.dstack([rgb, A*255]).clip(0, 255); s = Image.fromarray(s, 'RGBA')
ya = Image.open(KOK+'/nano1215/dal_hd.png').convert('RGBA').crop((215, 700, 370, 950)); r = np.random.default_rng(2); kes = np.asarray(s).copy(); kes[:, :14, 3] = 0; kes[:, -14:, 3] = 0; s = Image.fromarray(kes, 'RGBA')
for i in range(46):   # gövdenin kesik uçlarını yaprak öbekleri kapatır
    q = ya.resize((int(ya.width*.62), int(ya.height*.62)), 1).rotate(float(r.uniform(-75, 75)), expand=True, resample=Image.BICUBIC); sag = i % 2; x = int(r.uniform(-10, 60)); x = g-q.width-x if sag else x; s.alpha_composite(q, (max(0, min(g-q.width, x)), int(r.uniform(330, 560))))
s.save(CIK+'/nehir_dal.png'); T['nehir_dal'] = [0, 0, 82, 168]
Image.open(KOK+'/nano1215/mayin_nabiz_1_hd.png').resize((24*8, 24*8), 1).save(CIK+'/nehir_mayin.png'); T['nehir_mayin'] = [12, 12, 24, 24]
nesne.C['nehir_varil'] = [9, 11, 18, 22]; t = nesne.T('nehir_varil'); K = nesne.KOY
t.kut(1.6, 1.4, 14.8, 19.2, 2); t.dol([(120, 24, 24), (222, 62, 52), (240, 96, 78), (176, 38, 36), (96, 18, 22)], x0=1, x1=17, y1=0, kon=K)
for y in (1, 6.6, 14.2, 19.4): t.kut(1, y, 16, 1.7, .8); t.dol([(140, 30, 30), (255, 120, 100), (120, 24, 26)], x0=1, x1=17, y1=0, kon=K, kal=.45)
t.kut(4.6, 8.2, 8.8, 6.2, .7); t.dol([(255, 224, 96), (232, 170, 36)], y0=8, y1=14.4, kon=K, kal=.4)
t.yol([(9, 8.8), (10.8, 11.2, 11.6, 13.6, 9, 13.7), (6.4, 13.6, 7.4, 11.4, 8.2, 11), (8.4, 11.8), (9, 10.6, 9, 9.6, 9, 8.8)]); t.dol([(60, 24, 14)]*2)
Image.fromarray(t.ver(), 'RGBA').save(CIK+'/nehir_varil.png'); T['nehir_varil'] = [9, 11, 18, 22]
for k in T:   # içe aktarma: sıkıştırmasız GPU dokusu yerine Image; ölçü oyunda tablodan verilir
    open(f'{CIK}/{k}.png.import', 'w').write(f'[remap]\n\nimporter="image"\ntype="Image"\n\n[deps]\n\nsource_file="res://assets/hd/oto/{k}.png"\n\n[params]\n')
json.dump({k: [round(float(x), 2) for x in v] for k, v in sorted(T.items())}, open(CIK+'/oto.json', 'w'), separators=(',', ':'))
print(len(T), sum(os.path.getsize(f) for f in glob.glob(CIK+'/*.png'))>>20, 'MB')
