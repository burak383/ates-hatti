## v5.22: MAĞAZA — bölüm sonlarında kazanılan KREDİ ile alınan kalıcı
## yetenekler (ÖZEL MODLAR > MAĞAZA). Alınan yetenekler Ayar'da saklanır
## (yetenek_alinan); aynı anda en çok TAKILI_SINIR tanesi takılı olur
## (yetenek_takili). Yetenekler MEYDAN OKUMA'da ve test botunda sayılmaz
## (Main her koşuda `etkin`i ayarlar). Yeteneğin etkisini ilgili kod
## `Magaza.var_mi("id")` ile sorar (Oyuncu, Main vb.). v5.23'te TEK VURUŞ
## modu bölüm kredisini 1,5 katına çıkarır.
class_name Magaza
extends RefCounted

const TAKILI_SINIR := 2
# Yetenek listesi: id (kodda sorulan ad), ad (menüde), fiyat (kredi), aciklama.
const LISTE := [
	{ "id": "kalp", "ad": "ZIRH PLAKASI", "fiyat": 250, "aciklama": "Bir kalp fazlasıyla doğarsın." },
	{ "id": "yedek", "ad": "YEDEK ASKER", "fiyat": 200, "aciklama": "Oyuna bir can fazlasıyla başlarsın." },
	{ "id": "hazir", "ad": "HAZIR SİLAH", "fiyat": 300, "aciklama": "Sandıktan aldığın yeni silah 2. seviyeden başlar." },
	{ "id": "saglam", "ad": "SAĞLAM KABZA", "fiyat": 400, "aciklama": "Vurulunca silahın seviye kaybetmez." },
	{ "id": "miras", "ad": "SİLAH MİRASI", "fiyat": 600, "aciklama": "Ölünce silahın elinde kalır." },
	{ "id": "sogutucu", "ad": "SOĞUTUCU", "fiyat": 250, "aciklama": "Silahın üçte bir daha az ısınır." },
	{ "id": "dron", "ad": "REFAKATÇİ DRON", "fiyat": 450, "aciklama": "Her bölüme yardımcı dronla başlarsın." },
]

# false iken hiçbir yetenek etki etmez (meydan okuma ve bot koşuları için).
static var etkin := true
## 12.42: DENE koşusunda satın alınmadan etkin olan yetenek
static var deneme := ""


# Yetenek hem takılı hem de mağaza o koşuda etkin mi?
static func var_mi(id: String) -> bool:
	return id == deneme or (etkin and id in Ayar.yetenek_takili)


static func bul(id: String) -> Dictionary:
	for y in LISTE:
		if y.id == id:
			return y
	return { }


# Menüde bir yeteneğe basılınca: alınmamışsa satın alır (yer varsa takar),
# alınmışsa takılı / çıkarılı arasında geçirir. Dönüş değeri menüdeki
# bildirimi belirler: "alindi", "yetmez" (kredi az), "cikti", "takildi",
# "dolu" (takılı sınırı aşılırdı).
static func sec(id: String) -> String:
	var y := bul(id)
	if y.is_empty():
		return ""
	if not id in Ayar.yetenek_alinan:
		if Ayar.kredi < int(y.fiyat):
			return "yetmez"
		Ayar.kredi -= int(y.fiyat)
		Ayar.yetenek_alinan.append(id)
		if Ayar.yetenek_takili.size() < TAKILI_SINIR:
			Ayar.yetenek_takili.append(id)
		Ayar.kaydet()
		Skor.olay("harcama")
		return "alindi"
	if id in Ayar.yetenek_takili:
		Ayar.yetenek_takili.erase(id)
		Ayar.kaydet()
		return "cikti"
	if Ayar.yetenek_takili.size() >= TAKILI_SINIR:
		return "dolu"
	Ayar.yetenek_takili.append(id)
	Ayar.kaydet()
	return "takildi"


# Bölüm sonunda verilen kredi: o bölümdeki puanın binde ikisi,
# yani 500 puana 1 kredi (en az 10); zorluğa göre x1 / x1,5 / x2, TEK VURUŞ
# açıksa ayrıca x1,5.
# v5.37: denge ölçümü: bir bölümde ~50.000 puan toplanıyor (bot ölçümü); eski
# 100 puana 1 kredi oranıyla NORMAL'de bölüm başına ~850 kredi geliyordu, yani
# 2450 kredilik mağazanın tamamı ilk 3 bölümde alınıyordu. 500'e 1 ile NORMAL'de
# bölüm başına ~170, oyun boyu ~3600 kredi (KOLAY ~2400, ZOR ~4900).
static func bolum_kredisi(puan: int) -> int:
	return maxi(10, roundi(puan / 500.0 * [1.0, 1.5, 2.0][clampi(Ayar.zorluk, 0, 2)]
		* (1.5 if Ayar.tek_vurus else 1.0)))


# Meydan okumada yeni rekor madalyası kredi verir (B bronz, G gümüş, A altın).
static func madalya_kredisi(harf: String) -> int:
	return int({ "B": 40, "G": 80, "A": 150 }.get(harf, 0))
