## v5.45 / v5.52: koşu faz tablosu (araclar/grafik/v545/v545.py üretir, elle değiştirme).
## v5.52: düz koşu (ks, kullanıcının "ayakları yere basan" 8 karelik çizimi) ve çapraz yukarı koşu (ck, 8 kare) AYNI faza
## bağlıdır (aynı kare sırası ve süreleri; koşarken nişan değişince faz kesilmez). Her fizik karesi (60 px/s = kare başına 1 px)
## için koşu döngüsünden hangi karenin gösterileceği (IDX) ve çizimin yatay düzeltmesi: DX düz koşu (ve çapraz aşağı koşu),
## DX_U çapraz yukarı koşu. Yere basan ayak temas boyunca dünyaya göre sabit kalır (ölçülen en çok kayma v545.py çıktısında /
## DEGISIKLIKLER.txt). v5.45 koşusu (kosu_a.gif, 16 kare, 40 px döngü) bu tabloyla değişti.
## ESKI_MAVI_V545 true ise v5.36 tablosu (40 kare, 52 px) kullanılır.
class_name KosFaz
extends RefCounted

const ESKI := OyuncuGorunum.ESKI_MAVI_V545
const KARE := 40 if ESKI else 8
const DONGU := 52 if ESKI else 30
const IDX_ESKI := [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 15, 16, 17, 17, 18, 18, 19, 19, 20, 21, 21, 22, 22, 23, 24, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 39]
const DX_ESKI := [0, 0, -1, 0, 0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -1, 0, 0, 0, 0, 0, 0, -1, 0, 0, 0, 0, -1, 0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
const IDX_YENI := [0, 0, 0, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 3, 4, 4, 4, 4, 4, 5, 5, 5, 6, 6, 6, 6, 6, 7, 7]
const DX_YENI := [-2, -3, -4, -2, -3, -4, 2, 0, 0, -2, 0, -1, -2, -3, -4, 0, -1, -2, -3, -4, 1, 0, -1, 0, -1, -2, -3, -4, 0, -1]
const DX_U := [0, -1, -2, 0, -1, -2, 0, 0, -2, -2, 3, 2, 1, 0, -1, 0, -1, -2, -3, -4, 2, 2, 0, 0, -1, -2, -3, -4, -2, -4]
## Temas başlangıç kareleri ve "iki ayak altta" duruş kareleri (yalnız eski 40 karelik tablo).
const DURUS := [0, 20]


## v5.53 P7: ayağın yere BASTIĞI kareler (yeni 8 karelik koşuda ayak çıkarılan kareler 3 ve 7: ayak yeni, gövdenin önünde
## yere iner; eski 40 karelik tabloda 0 ve 20). Oyuncu görünümü bu kareye geçince adım sesi çalar.
static func temas(k: int) -> bool:
	return (k == 0 or k == 20) if ESKI else (k == 3 or k == 7)


## Faz sırası için çizim düzeltmesi.
static func dx(faz: int) -> int:
	return DX_ESKI[posmod(faz, DONGU)] if ESKI else DX_YENI[posmod(faz, DONGU)]


## Faz sırası (0..DONGU-1) için kare.
static func kare(faz: int) -> int:
	return IDX_ESKI[posmod(faz, DONGU)] if ESKI else IDX_YENI[posmod(faz, DONGU)]


## Çapraz yukarı koşu (ck) için faz sırasının çizim düzeltmesi (kare: kare(faz), düz koşuyla aynı).
static func dx_u(faz: int) -> int:
	return 0 if ESKI else DX_U[posmod(faz, DONGU)]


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
