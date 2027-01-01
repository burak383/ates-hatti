## v5.22: MAĞAZA — bölüm sonlarında kazanılan KREDİ ile alınan kalıcı
## yetenekler (ÖZEL MODLAR > MAĞAZA). Alınan yetenekler Ayar'da saklanır
## (yetenek_alinan); aynı anda en çok iki, YETENEK YUVASI ile üç tanesi takılı olur
## (yetenek_takili). Yetenekler MEYDAN OKUMA'da ve test botunda sayılmaz
## (Main her koşuda `etkin`i ayarlar). Yeteneğin etkisini ilgili kod
## `Magaza.var_mi("id")` ile sorar (Oyuncu, Main vb.). v5.23'te TEK VURUŞ
## modu bölüm kredisini 1,5 katına çıkarır.
class_name Magaza
extends RefCounted

# Yetenek listesi: id (kodda sorulan ad), ad (menüde), fiyat (kredi), aciklama.
const LISTE := [
	{ "id": "kalp", "ad": "ZIRH PLAKASI", "fiyat": 250, "aciklama": "Bir kalp fazlasıyla doğarsın." },
	{ "id": "yedek", "ad": "YEDEK ASKER", "fiyat": 200, "aciklama": "Oyuna bir can fazlasıyla başlarsın." },
	{ "id": "hazir", "ad": "HAZIR SİLAH", "fiyat": 300, "aciklama": "Sandıktan aldığın yeni silah 2. seviyeden başlar." },
	{ "id": "saglam", "ad": "SAĞLAM KABZA", "fiyat": 400, "aciklama": "Vurulunca silahın seviye kaybetmez." },
	{ "id": "miras", "ad": "SİLAH MİRASI", "fiyat": 600, "aciklama": "Ölünce silahın elinde kalır." },
	{ "id": "sogutucu", "ad": "SOĞUTUCU", "fiyat": 250, "aciklama": "Silahın üçte bir daha az ısınır." },
	{ "id": "dron", "ad": "REFAKATÇİ DRON", "fiyat": 450, "aciklama": "Her bölüme yardımcı dronla başlarsın." },
	{ "id": "cevik", "ad": "ÇEVİK BOTLAR", "fiyat": 350, "aciklama": "Atıldıktan sonra yarı sürede yeniden atılırsın." },
	{ "id": "uzman", "ad": "UZMAN", "fiyat": 400, "aciklama": "Özel yeteneğin üçte bir daha çabuk dolar." },
	{ "id": "canta", "ad": "SAHRA ÇANTASI", "fiyat": 500, "aciklama": "Her kontrol noktası bir kalp yeniler." },
	{ "id": "avci", "ad": "PATRON AVCISI", "fiyat": 700, "aciklama": "Patronlara dörtte bir fazla hasar verirsin." },
	{ "id": "kazanc", "ad": "GANİMETÇİ", "fiyat": 800, "aciklama": "Bölüm sonunda dörtte bir fazla kredi alırsın." },
	{ "id": "miknatis", "ad": "MIKNATIS", "fiyat": 300, "aciklama": "Yakındaki sağlık, kredi ve can kaskı sana gelir." },
	{ "id": "tilsim", "ad": "ŞANS TILSIMI", "fiyat": 550, "aciklama": "Düşmanlar iki kat sık sağlık ve kredi bırakır." },
	{ "id": "yuva", "ad": "YETENEK YUVASI", "fiyat": 1000, "aciklama": "Aynı anda üç yetenek takarsın.", "dene": ["y_yuva", "y_kalp", "y_dron", "y_cevik"] },
]

## 12.85.2: birlikte alınınca ucuzlayan ürünler. Sahip olunan ürünün parası istenmez.
const PAKETLER := [
	{"id": "ilk", "ad": "BAŞLANGIÇ PAKETİ", "urunler": ["y_kalp", "y_yedek", "y_sogutucu"]},
	{"id": "savas", "ad": "SİLAH USTASI", "urunler": ["y_hazir", "y_saglam", "y_miras"]},
	{"id": "buz", "ad": "BUZ TAKIMI", "urunler": ["r_turkuaz", "b_iz_buz", "z_atl_buz", "d_dr_buz", "s_sl_buz"]},
	{"id": "neon", "ad": "NEON TAKIMI", "urunler": ["r_gul", "b_iz_pembe", "z_atl_pembe", "d_dr_pembe", "s_sl_pembe"]},
	{"id": "altin", "ad": "ALTIN TAKIM", "urunler": ["r_gece", "b_iz_altin", "z_atl_altin", "d_dr_altin", "s_sl_altin"]},
]
## 12.85.4: koleksiyon ödülleri: [sahip olunan ürün, kredi ya da satılmayan ürün]. Sonuncusu bütün mağazadır.
const ODUL := [[5, 150], [10, 250], [15, 350], [20, "r_efsane"], [30, 800], [52, "b_iz_gok"]]
const PAKET_INDIRIM := 25
const GUN_INDIRIM := 30

# false iken hiçbir yetenek etki etmez (meydan okuma ve bot koşuları için).
static var etkin := true
## 12.42: DENE koşusunda satın alınmadan etkin olan ürün (y_kalp, g_mor, r_gece, p_altin...)
static var deneme := ""


## Aynı anda takılabilen yetenek sayısı. YETENEK YUVASI'nın kendisi yer tutmaz.
static func sinir() -> int:
	return 3 if "yuva" in Ayar.yetenek_alinan else 2


## DENE koşusundaki ürünler: paketse içindekilerin hepsi.
static func denenen() -> Array:
	var u := bilgi(deneme)
	return u.get("urunler", u.get("dene", [deneme]))


# Yetenek hem takılı hem de mağaza o koşuda etkin mi?
static func var_mi(id: String) -> bool:
	return (etkin and id in Ayar.yetenek_takili) or (deneme != "" and "y_" + id in denenen())


## Yetenek ya da paket; yoksa {}.
static func bul(id: String) -> Dictionary:
	for y in LISTE + PAKETLER:
		if y.id == id:
			return y
	return { }


# ------------------------------------------------------------------ ürünler --
# Ürün kimliği: y_<yetenek>, p_<paket>, g_<kahraman> ya da raf (Gorunum.RAF) r_, b_, z_, d_, v_, s_.
const TUMU := "ygrbszdv"

static func bilgi(urun: String) -> Dictionary:
	match urun.left(2):
		"y_", "p_":
			return bul(urun.substr(2))
		"g_":
			return Gorunum.bul(urun.substr(2))
	return Gorunum.renk_bul(urun.substr(2))


static func sahip(urun: String) -> bool:
	var id := urun.substr(2)
	match urun.left(2):
		"y_":
			return id in Ayar.yetenek_alinan
		"p_":
			return bul(id).urunler.all(sahip)
		"g_":
			return Gorunum.acik_mi(id)
	return Gorunum.renk_acik(id)


static func takili(urun: String) -> bool:
	var id := urun.substr(2)
	match urun.left(2):
		"y_":
			return id in Ayar.yetenek_takili or id == "yuva" and sahip(urun)
		"p_":
			return bul(id).urunler.all(takili)
		"g_":
			return Gorunum.secili(1) == id
		"r_":
			return Gorunum.secili(1) == "komando" and Gorunum.takili("r") == id
	return Gorunum.takili(urun.left(1)) == id


## Krediyle satılan bütün tek ürünler.
static func satilanlar(raflar: String) -> Array:
	var l := []
	for on in raflar:
		var liste: Array = LISTE if on == "y" else (Gorunum.LISTE if on == "g" else Gorunum.RAF[on][1])
		l.append_array(liste.filter(func(u: Dictionary) -> bool: return int(u.get("fiyat", 0)) > 0).map(func(u: Dictionary) -> String: return on + "_" + str(u.id)))
	return l


static var sabit_gun := -1      # sınamalar günü sabitler


static func bugun() -> int:
	return sabit_gun if sabit_gun >= 0 else floori(Time.get_unix_time_from_system() / 86400.0)


## Günün fırsatları (UTC): bir yetenek ya da kahraman, bir kıyafet, mermi ya da kaplama, bir iz ya da dron. Her ürüne sıra gelir.
static func gunun(gun := -1) -> Array:
	if gun < 0:
		gun = bugun()
	return ["yg", "rbs", "zdv"].map(func(raflar: String) -> String:
		var l := satilanlar(raflar)
		return l[gun * 7 % l.size()])


## Yüzde indirim; yoksa 0.
static func indirim(urun: String) -> int:
	return PAKET_INDIRIM if urun.begins_with("p_") else (GUN_INDIRIM if urun in gunun() else 0)


## İndirimli fiyat (onluğa yuvarlanır); krediyle satılmıyorsa 0.
static func fiyat(urun: String) -> int:
	var tam := int(bilgi(urun).get("fiyat", 0))
	if urun.begins_with("p_"):
		for u in bilgi(urun).urunler:
			tam += 0 if sahip(u) else int(bilgi(u).fiyat)
	var yuzde := indirim(urun)
	return roundi(tam * (100 - yuzde) / 1000.0) * 10 if yuzde > 0 else tam


## Sahip olunan satılık ürün sayısı.
static func koleksiyon() -> int:
	return satilanlar(TUMU).filter(sahip).size()


## Hak edilmiş ama verilmemiş ödülleri verir; verilenleri döndürür.
static func odul_ver() -> Array:
	var n := koleksiyon()
	var yeni := ODUL.slice(Ayar.koleksiyon_odul).filter(func(o: Array) -> bool: return n >= o[0])
	for o in yeni:
		if o[1] is int:
			Ayar.kredi += o[1]
		elif not sahip(o[1]):
			Ayar.gorunum_acik.append(o[1].substr(2))
	if not yeni.is_empty():
		Ayar.koleksiyon_odul += yeni.size()
		Ayar.kaydet()
	return yeni


## Satın alır: "alindi", "yetmez" (kredi az), "zaten" ya da "" (satılmıyor). Yer varsa yeteneği takar.
static func al(urun: String) -> String:
	if bilgi(urun).is_empty():
		return ""
	if sahip(urun):
		return "zaten"
	var f := fiyat(urun)
	if f <= 0:
		return ""
	if Ayar.kredi < f:
		return "yetmez"
	Ayar.kredi -= f
	for u in bilgi(urun).get("urunler", [urun]):
		if sahip(u):
			continue
		if not u.begins_with("y_"):
			Ayar.gorunum_acik.append(u.substr(2))
			continue
		Ayar.yetenek_alinan.append(u.substr(2))
		if u != "y_yuva" and Ayar.yetenek_takili.size() < sinir():
			Ayar.yetenek_takili.append(u.substr(2))
	Ayar.kaydet()
	Skor.olay("harcama")
	return "alindi"


## Sahip olunanı takar (yetenekse takılıyken çıkarır): "takildi", "cikti" ya da "dolu" (yetenek yeri yok).
static func tak(urun: String) -> String:
	var id := urun.substr(2)
	match urun.left(2):
		"p_":
			var y: Array = bul(id).urunler.filter(func(u: String) -> bool: return u.begins_with("y_"))
			if not y.is_empty():      # yetenek paketi: sığanlar takılır
				Ayar.yetenek_takili = y.slice(0, sinir()).map(func(u: String) -> String: return u.substr(2))
			for u in bul(id).urunler:
				if not u in y:
					tak(u)
		"y_":
			if id == "yuva":
				return ""
			if id in Ayar.yetenek_takili:
				Ayar.yetenek_takili.erase(id)
				Ayar.kaydet()
				return "cikti"
			if Ayar.yetenek_takili.size() >= sinir():
				return "dolu"
			Ayar.yetenek_takili.append(id)
		"g_", "r_":
			if urun.begins_with("r_"):
				Ayar.renk = id
				id = "komando"
			Ayar.gorunum[0] = id
			Ayar.gorunum_kayit[0] = id
		_:
			Ayar.set(Gorunum.RAF[urun.left(1)][0], id)
	Ayar.ayar_degisti()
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
		* (1.5 if Ayar.tek_vurus else 1.0) * (1.25 if var_mi("kazanc") else 1.0)))


# Meydan okumada yeni rekor madalyası kredi verir (B bronz, G gümüş, A altın).
static func madalya_kredisi(harf: String) -> int:
	return int({ "B": 40, "G": 80, "A": 150 }.get(harf, 0))
