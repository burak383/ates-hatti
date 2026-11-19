"""v5.36: koşu faz tablosu (oyun/oyuncu/kos_faz.gd) üretir.

Oyuncu sabit 60 px/s (1 px / fizik karesi) ilerler. Faz tablosu her fizik
karesi için 40 karelik döngüdeki kareyi seçer: yere basan ayak temas boyunca
dünyaya göre sabit kalır (ayağın kare içindeki x'i her fizik karesinde 1 px
geri gider); iki temas arasındaki uçuşta kare başına 1 fizik karesi.
Ayak x'leri bacak_uret.py çıktısından (bacak40.npy) ölçülür.

    python3 kos_faz_uret.py BACAK_DIZINI
"""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ortak import *
from bacak_uret import TEMAS, N

bd = sys.argv[1]
seri = np.load(os.path.join(bd, "bacak40.npy"))
hedef = {int(k): v for k, v in json.load(open(os.path.join(bd, "ayak.json")))["hedef"].items()}
x = {}
for n in range(N):
    if n in hedef:
        x[n] = ayak_x(seri[n], (int(CX + hedef[n] - 4), int(CX + hedef[n] + 4)))

dizi = []      # açılmış idx (40'ı aşabilir)
dx_dizi = []   # her fizik karesinde çizimin yatay düzeltmesi (px; hedef ayak x - kare ayak x)
for ad in ("B", "A"):
    L = TEMAS[ad]
    xs = [x[n % N] for n in L]
    D = xs[0] - xs[-1]
    nc = int(round(D))
    onceki = 0
    for d in range(nc + 1):
        t = xs[0] - d
        k = min(range(onceki, len(L)), key=lambda i: abs(xs[i] - t))
        onceki = k
        dizi.append(L[k])
        dx_dizi.append(max(-1, min(1, int(round(t - xs[k])))))
    # uçuş: temas sonundan sonraki karelerden bir sonraki temas başına kadar
    for u in range(L[-1] + 1, L[-1] + 1 + 4):
        dizi.append(u)
        dx_dizi.append(0)
# B temasından (35..50) A temasına: ad sırası B, A; açılmış idx'ler B: 35..50 -> uçuş 51..54 (=11..14) -> A: 15..30 -> 31..34
acilmis = []
taban = 0
for v in dizi:
    while acilmis and v + taban < acilmis[-1]:
        taban += 40
    acilmis.append(v + taban)
# döngü 0. kareden başlasın: ilk idx>=40 olan girdi (B temasının 0. karesi)
bas = next(i for i, v in enumerate(acilmis) if v >= 40)
dongu = [v % 40 for v in acilmis[bas:] + acilmis[:bas]]
dx = dx_dizi[bas:] + dx_dizi[:bas]
print("döngü uzunluğu", len(dongu), dongu)
print("dx", dx)

gd = '''## v5.36: koşu faz tablosu (araclar/grafik/v536/kos_faz_uret.py üretir, elle değiştirme).
## Her fizik karesi (60 px/s = kare başına 1 px) için 40 karelik koşu döngüsünden hangi
## karenin gösterileceği. Yere basan ayak temas boyunca dünyaya göre sabit kalır
## (sapma <= 1 px); iki temas arasındaki kısa uçuşta kare başına 1 fizik karesi.
class_name KosFaz
extends RefCounted

const KARE := 40
const DONGU := %d
const IDX := [%s]
## Temas karelerinde çizimin yatay düzeltmesi (px, sağa bakarken; sola bakarken ters): ayak
## 1 px'lik kare adımlarından kalan farkı kapatır (yalnız çizim).
const DX := [%s]
## Temas başlangıç kareleri (40'lık dizide) ve "iki ayak altta" duruş kareleri.
const DURUS := [0, 20]


## Faz sırası için çizim düzeltmesi.
static func dx(faz: int) -> int:
	return DX[posmod(faz, DONGU)]


## Faz sırası (0..DONGU-1) için kare.
static func kare(faz: int) -> int:
	return IDX[posmod(faz, DONGU)]


## Verilen kareye (ileri yönde) en yakın fazın sırası.
static func faz_bul(k: int) -> int:
	var en := 0
	var fark := 1000
	for i in DONGU:
		var d: int = posmod(IDX[i] - k, KARE)
		if d < fark:
			fark = d
			en = i
	return en
''' % (len(dongu), ", ".join(str(v) for v in dongu), ", ".join(str(v) for v in dx))
open(os.path.join(KOK, "oyun/oyuncu/kos_faz.gd"), "w").write(gd)
json.dump({"dongu": dongu}, open(os.path.join(bd, "dongu.json"), "w"))
