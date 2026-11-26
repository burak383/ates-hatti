## v5.45: koşu faz tablosu (araclar/grafik/v545/v545.py üretir, elle değiştirme).
## Yeni Mavi Komando koşusu (kosu_a.gif, 16 kare). Her fizik karesi (60 px/s = kare başına 1 px) için
## koşu döngüsünden hangi karenin gösterileceği ve çizimin yatay düzeltmesi (DX): yere basan ayak temas
## boyunca dünyaya göre sabit kalır (ölçülen en çok kayma v545.py çıktısında / DEGISIKLIKLER.txt).
## ESKI_MAVI_V545 true ise v5.36 tablosu (40 kare, 52 px) kullanılır.
class_name KosFaz
extends RefCounted

const ESKI := OyuncuGorunum.ESKI_MAVI_V545
const KARE := 40 if ESKI else 16
const DONGU := 52 if ESKI else 40
const IDX_ESKI := [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 15, 16, 17, 17, 18, 18, 19, 19, 20, 21, 21, 22, 22, 23, 24, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 39]
const DX_ESKI := [0, 0, -1, 0, 0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1, 0, 0, 0, 0, 0, 0, -1, 0, 0, 0, 0, -1, 0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
const IDX_YENI := [0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 8, 8, 9, 9, 10, 10, 11, 11, 11, 12, 12, 13, 13, 13, 14, 14, 14, 14, 15, 15]
const DX_YENI := [0, -1, -2, 0, -1, 0, -2, -4, -4, 0, -1, -2, 0, -1, -2, -3, 0, -1, 0, -2, -2, -4, 0, -1, -2, -4, 1, 0, -1, -2, -4, 0, -1, -2, 0, -1, -2, -3, -2, -4]
## Temas başlangıç kareleri ve "iki ayak altta" duruş kareleri (yalnız eski 40 karelik tablo).
const DURUS := [0, 20]


## Faz sırası için çizim düzeltmesi.
static func dx(faz: int) -> int:
	return DX_ESKI[posmod(faz, DONGU)] if ESKI else DX_YENI[posmod(faz, DONGU)]


## Faz sırası (0..DONGU-1) için kare.
static func kare(faz: int) -> int:
	return IDX_ESKI[posmod(faz, DONGU)] if ESKI else IDX_YENI[posmod(faz, DONGU)]


## Verilen kareye (ileri yönde) en yakın fazın sırası.
static func faz_bul(k: int) -> int:
	var en := 0
	var fark := 1000
	for i in DONGU:
		var d: int = posmod(kare(i) - k, KARE)
		if d < fark:
			fark = d
			en = i
	return en
