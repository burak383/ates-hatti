## v5.21: MEYDAN OKUMA — 10 kısa görev (süreye karşı koşu, hasarsız patron,
## belirli silahla patron, ateş etmeden geçiş). Görev bölüm başında ya da
## patronun hemen önünde başlar; süreye göre altın / gümüş / bronz madalya
## verilir, en iyisi saklanır. Bu dosya yalnız tanımları ve küçük yardımcıları
## tutar; kuralları Dunya._meydan_adim denetler, görevi seçip sonucu gösteren
## Main'dir (meydan_g), menüyü Baslik çizer.
class_name Meydan
extends RefCounted

# Görev alanları:
#   bolum    hangi bölümde oynanır (açılmış olmalı)
#   bas      başlangıç: sütun numarası ya da "patron" / "ara" (patron önü)
#   hedef    bitiş: sütun numarası ya da "patron" / "ara" (patron ölünce)
#   sure     [altın, gümüş, bronz] sınırları, saniye
#   silah, seviye   görev boyunca verilen sabit silah (yoksa normal silah)
#   hasarsiz / atessiz   vurulmama / ateş etmeme kuralı
const LISTE := [
	{ "id": "kosu1", "ad": "SINIR KOŞUSU", "bolum": 1, "bas": 0, "hedef": 100, "sure": [34, 44, 70],
		"aciklama": "1. bölümde 100. sütuna koş." },
	{ "id": "tank", "ad": "TANKA DOKUNMA", "bolum": 1, "bas": "patron", "hedef": "patron", "sure": [32, 60, 150],
		"hasarsiz": true, "aciklama": "Zehir Tankı'nı hiç vurulmadan yen." },
	{ "id": "dev", "ad": "ÜÇ NAMLU", "bolum": 2, "bas": "patron", "hedef": "patron", "sure": [30, 55, 140],
		"silah": "Y", "seviye": 3, "aciklama": "Çelik Dev'i tam güç YAYILIM ile süreye karşı yen." },
	{ "id": "muhafiz", "ad": "IŞIK KILICI", "bolum": 3, "bas": "ara", "hedef": "ara", "sure": [22, 42, 110],
		"silah": "L", "seviye": 3, "aciklama": "Ağır Muhafız'ı LAZER ile süreye karşı yen." },
	{ "id": "akbaba", "ad": "TÜY BİLE DEĞMEDİ", "bolum": 4, "bas": "patron", "hedef": "patron", "sure": [36, 65, 160],
		"hasarsiz": true, "aciklama": "Kara Akbaba'yı hiç vurulmadan yen." },
	{ "id": "tipi", "ad": "TİPİDE KOŞU", "bolum": 5, "bas": 0, "hedef": 110, "sure": [42, 55, 85],
		"aciklama": "Buzul Üssü'nde 110. sütuna koş." },
	{ "id": "sessiz", "ad": "SESSİZ GEÇİŞ", "bolum": 7, "bas": 0, "hedef": 70, "sure": [40, 55, 90],
		"atessiz": true, "aciklama": "Bataklıkta 70. sütuna tek mermi atmadan ulaş." },
	{ "id": "zihin", "ad": "FİŞİ ÇEK", "bolum": 11, "bas": "patron", "hedef": "patron", "sure": [50, 80, 170],
		"silah": "R", "seviye": 2, "aciklama": "Demir Zihin'i ROKETATAR ile süreye karşı yen." },
	{ "id": "sahmeran", "ad": "YILANIN GÖZÜ", "bolum": 14, "bas": "patron", "hedef": "patron", "sure": [55, 85, 170],
		"hasarsiz": true, "aciklama": "Şahmeran'ı hiç vurulmadan yen." },
	{ "id": "kalp", "ad": "SON NEFES", "bolum": 21, "bas": "patron", "hedef": "patron", "sure": [45, 80, 200],
		"aciklama": "Kovan Zihni'ni süreye karşı yen." },
	{"id":"gun","ad":"GÜNLÜK","bolum":1,"bas":0,"hedef":90,"sure":[34,48,80],"aciklama":"Günün silahıyla 90. sütuna koş."},
	{"id":"hafta","ad":"HAFTALIK","bolum":1,"bas":"patron","hedef":"patron","sure":[42,80,160],"aciklama":"Haftanın silahıyla tankı yen."},
	{"id":"seri","ad":"PATRON SERİSİ","bolum":1,"bas":"patron","hedef":"patron","sure":[120,240,480],"aciklama":"İlk üç patronu art arda yen.","adet":3,"silah":"Y","seviye":2},
	{"id":"diren","ad":"HAYATTA KAL","bolum":1,"bas":"patron","hedef":"patron","sure":[45,48,55],"aciklama":"Tankı yen veya 45 sn hayatta kal."},
	{"id":"sprint","ad":"SÜRE YARIŞI","bolum":2,"bas":0,"hedef":88,"sure":[24,34,48],"aciklama":"Fabrikada 88. sütuna koş."},
	{"id":"usta","ad":"USTALIK","bolum":1,"bas":0,"hedef":75,"sure":[27,42,65],"aciklama":"Vurulmadan, ateşsiz 75. sütuna geç.","hasarsiz":true,"atessiz":true},
	{"id":"arti","ad":"YENİ OYUN +","bolum":1,"bas":0,"hedef":"patron","sure":[2100,3000,5400],"aciklama":"21 bölüm, her etapta yeni silah ve süre sınırı.","adet":21,"seviye":2}
]

static func hazirla(g:Dictionary,gun:int) -> Dictionary:
	var sonuc := g.duplicate(true)
	var hafta := floori((gun+3)/7.0)
	var silahlar := ["Y","L","R"]
	if g.id in ["gun","hafta"]:
		var n := gun if g.id=="gun" else hafta
		sonuc.id = "%s_%d"%[g.id,n]
		sonuc.silah = silahlar[posmod(n,3)]
		sonuc.seviye = 1+posmod(n/3,3)
		if g.id=="gun":
			sonuc.hedef = 72+posmod(n*7,25)
			sonuc.aciklama = "%s • %d. sütuna koş."%[sonuc.silah,sonuc.hedef]
		else:
			sonuc.aciklama = "%s • Tankı yen."%sonuc.silah
	if g.id=="arti":
		sonuc.silah = "Y"
		if Ayar.acik_bolum>=Hikaye.SON:      # 3. perdenin sonuna gelen bütün hikâyeyi oynar; süreleri ayrı tutulur
			sonuc.merge({"id":"arti27","adet":Hikaye.SON,"sure":[2700,3860,6950],"aciklama":"27 bölüm, her etapta yeni silah ve süre sınırı."},true)
	return sonuc

static func sec(i:int) -> Dictionary:
	return hazirla(LISTE[i],floori(Time.get_unix_time_from_system()/86400.0))

## 12.42: mağazadaki ürünü 60 saniye dene (y_<yetenek> ya da g_<kahraman>). Madalya, kredi ve rekor yok.
static func deneme(urun: String) -> Dictionary:
	var g := {"id": "dene", "ad": "DENEME", "bolum": 1, "bas": 0, "hedef": 999, "sure": [60, 60, 60], "aciklama": "", "urun": urun}
	if urun in ["y_saglam", "y_miras", "y_sogutucu", "p_savas"]:
		g.silah = "H"
		g.seviye = 2
	return g

static func kilit(g:Dictionary) -> int:
	if g.id in ["arti","arti27"]:      # 2. perde bitince
		return Hikaye.perde_son(2)+1
	return maxi(g.bolum,g.get("adet",1))

# Madalya harfleri: A altın, G gümüş, B bronz.
const MADALYA_AD := { "A": "ALTIN", "G": "GÜMÜŞ", "B": "BRONZ" }
const MADALYA_RENK := { "A": Color("ffd24a"), "G": Color("d8dce8"), "B": Color("d08a50") }


# Geçen kareye (60 Hz) göre madalya harfi; bronz sınırı aşılsa da bronz verilir.
static func madalya(g: Dictionary, kare: int) -> String:
	var s := kare / 60.0
	return "A" if s <= float(g.sure[0]) else ("G" if s <= float(g.sure[1]) else "B")


# Kareyi "dakika:saniye.onda" yazısına çevirir.
static func sure_yazi(kare: int) -> String:
	var s := kare / 60.0
	return "%d:%04.1f" % [int(s) / 60, fmod(s, 60.0)]


# Görev başında gösterilen kural yazısı.
static func kural_yazi(g: Dictionary) -> String:
	if g.id=="savun":
		return Dil.cevir("8 DALGAYA DAYAN")
	if g.has("hat"):
		return Dil.cevir("ÜSTTE ÜÇ ÇAĞ KİLİDİ")
	if g.id=="idman":
		return Dil.cevir("PATRON İDMANI")
	if g.id=="diren":
		return "45 SN DAYAN"
	if g.id=="dene":
		return "60 SN DENE"
	if g.id=="usta":
		return "ATEŞ ETME • VURULMA"
	if g.has("adet"):
		return "%d / %d"%[g.bolum,g.adet]
	if g.get("hasarsiz", false):
		return "VURULMA"
	if g.get("atessiz", false):
		return "ATEŞ ETME"
	return "SÜREYE KARŞI"
