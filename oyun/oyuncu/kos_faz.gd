## v5.36: koşu faz tablosu (araclar/grafik/v536/kos_faz_uret.py üretir, elle değiştirme).
## Her fizik karesi (60 px/s = kare başına 1 px) için 40 karelik koşu döngüsünden hangi
## karenin gösterileceği. Yere basan ayak temas boyunca dünyaya göre sabit kalır
## (sapma <= 1 px); iki temas arasındaki kısa uçuşta kare başına 1 fizik karesi.
class_name KosFaz
extends RefCounted

const KARE := 40
const DONGU := 52
const IDX := [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 15, 16, 17, 17, 18, 18, 19, 19, 20, 21, 21, 22, 22, 23, 24, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 39]
## Temas karelerinde çizimin yatay düzeltmesi (px, sağa bakarken; sola bakarken ters): ayak
## 1 px'lik kare adımlarından kalan farkı kapatır (yalnız çizim).
const DX := [0, 0, -1, 0, 0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1, 0, 0, 0, 0, 0, 0, -1, 0, 0, 0, 0, -1, 0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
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
