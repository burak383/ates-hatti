




class_name Magaza
extends RefCounted

const TAKILI_SINIR:= 2
const LISTE:= [
	{ "id": "kalp", "ad": "ZIRH PLAKASI", "fiyat": 250, "aciklama": "Bir kalp fazlasıyla doğarsın." },
	{ "id": "yedek", "ad": "YEDEK ASKER", "fiyat": 200, "aciklama": "Oyuna bir can fazlasıyla başlarsın." },
	{ "id": "hazir", "ad": "HAZIR SİLAH", "fiyat": 300, "aciklama": "Sandıktan aldığın yeni silah 2. seviyeden başlar." },
	{ "id": "saglam", "ad": "SAĞLAM KABZA", "fiyat": 400, "aciklama": "Vurulunca silahın seviye kaybetmez." },
	{ "id": "miras", "ad": "SİLAH MİRASI", "fiyat": 600, "aciklama": "Ölünce silahın elinde kalır." },
	{ "id": "sogutucu", "ad": "SOĞUTUCU", "fiyat": 250, "aciklama": "Silahın üçte bir daha az ısınır." },
	{ "id": "dron", "ad": "REFAKATÇİ DRON", "fiyat": 450, "aciklama": "Her bölüme yardımcı dronla başlarsın." },
]

static var etkin:= true


static func var_mi(id: String) -> bool:
	return etkin and id in Ayar.yetenek_takili


static func bul(id: String) -> Dictionary:
	for y in LISTE:
		if y.id == id:
			return y
	return { }




static func sec(id: String) -> String:
	var y:= bul(id)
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




static func bolum_kredisi(puan: int) -> int:
	return maxi(10, roundi(puan / 100.0 * [1.0, 1.5, 2.0][clampi(Ayar.zorluk, 0, 2)]
		* (1.5 if Ayar.tek_vurus else 1.0)))


static func madalya_kredisi(harf: String) -> int:
	return int({ "B": 40, "G": 80, "A": 150 }.get(harf, 0))
