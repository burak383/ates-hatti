













class_name Meydan
extends RefCounted

const LISTE:= [
	{ "id": "kosu1", "ad": "SINIR KOŞUSU", "bolum": 1, "bas": 0, "hedef": 100, "sure": [34, 44, 70],
		"aciklama": "1. bölümde 100. sütuna koş." },
	{ "id": "tank", "ad": "TANKA DOKUNMA", "bolum": 1, "bas": "patron", "hedef": "patron", "sure": [45, 75, 150],
		"hasarsiz": true, "aciklama": "Zehir Tankı'nı hiç vurulmadan yen." },
	{ "id": "dev", "ad": "ÜÇ NAMLU", "bolum": 2, "bas": "patron", "hedef": "patron", "sure": [40, 65, 140],
		"silah": "Y", "seviye": 3, "aciklama": "Çelik Dev'i tam güç YAYILIM ile süreye karşı yen." },
	{ "id": "muhafiz", "ad": "IŞIK KILICI", "bolum": 3, "bas": "ara", "hedef": "ara", "sure": [30, 50, 110],
		"silah": "L", "seviye": 3, "aciklama": "Ağır Muhafız'ı LAZER ile süreye karşı yen." },
	{ "id": "akbaba", "ad": "TÜY BİLE DEĞMEDİ", "bolum": 4, "bas": "patron", "hedef": "patron", "sure": [50, 80, 160],
		"hasarsiz": true, "aciklama": "Kara Akbaba'yı hiç vurulmadan yen." },
	{ "id": "tipi", "ad": "TİPİDE KOŞU", "bolum": 5, "bas": 0, "hedef": 110, "sure": [42, 55, 85],
		"aciklama": "Buzul Üssü'nde 110. sütuna koş." },
	{ "id": "sessiz", "ad": "SESSİZ GEÇİŞ", "bolum": 7, "bas": 0, "hedef": 70, "sure": [40, 55, 90],
		"atessiz": true, "aciklama": "Bataklıkta 70. sütuna tek mermi atmadan ulaş." },
	{ "id": "zihin", "ad": "FİŞİ ÇEK", "bolum": 11, "bas": "patron", "hedef": "patron", "sure": [50, 80, 170],
		"silah": "R", "seviye": 2, "aciklama": "Demir Zihin'i ROKETATAR ile süreye karşı yen." },
	{ "id": "sahmeran", "ad": "YILANIN GÖZÜ", "bolum": 14, "bas": "patron", "hedef": "patron", "sure": [55, 85, 170],
		"hasarsiz": true, "aciklama": "Şahmeran'ı hiç vurulmadan yen." },
	{ "id": "kalp", "ad": "SON NEFES", "bolum": 21, "bas": "patron", "hedef": "patron", "sure": [60, 95, 200],
		"aciklama": "Kovan Zihni'ni süreye karşı yen." },
]
const MADALYA_AD:= { "A": "ALTIN", "G": "GÜMÜŞ", "B": "BRONZ" }
const MADALYA_RENK:= { "A": Color("ffd24a"), "G": Color("d8dce8"), "B": Color("d08a50") }



static func madalya(g: Dictionary, kare: int) -> String:
	var s:= kare / 60.0
	return "A" if s <= float(g.sure[0]) else ("G" if s <= float(g.sure[1]) else "B")


static func sure_yazi(kare: int) -> String:
	var s:= kare / 60.0
	return "%d:%04.1f" % [int(s) / 60, fmod(s, 60.0)]


static func kural_yazi(g: Dictionary) -> String:
	if g.get("hasarsiz", false):
		return "VURULMA"
	if g.get("atessiz", false):
		return "ATEŞ ETME"
	return "SÜREYE KARŞI"
