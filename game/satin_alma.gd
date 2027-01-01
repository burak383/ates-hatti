## v5.58-5.60: Google Play (Android) ve App Store (iOS, v5.60) satın almaları. PC'de kilit ve mağaza yok.
##   tam_surum        kalıcı: 6. bölüm ve sonrası (ilk UCRETSIZ_BOLUM bölüm ücretsiz)
##   tum_karakterler  kalıcı: bütün karakter görünümleri (Gorunum.acik_mi buna da bakar)
##   kredi_500/1500/4000  tüketilen: oyun içi mağaza KREDİSİ (Ayar.kredi)
## Google Play tarafı: addons/AtesHattiOdeme (kendi eklentimiz, Billing Library 9; kaynak
## araclar/odeme_eklentisi/). App Store tarafı: resmi godot-ios-plugins InAppStore (StoreKit),
## Codemagic derlemesinde ios/plugins/inappstore'a konur (codemagic.yaml). Kalıcılar user://satin.cfg'de saklanır (internet yokken de açık);
## açılışta Google'a yeniden sorulur (iade edilmişse kilit geri gelir). Kredi paketinde kredi
## önce verilip kaydedilir, sonra ürün tüketilir; verilmiş token'lar kayıtlıdır (iki kez verilmez).
##
## Test: --satin-test  masaüstünde kilitleri ve mağazayı gösterir (gerçek ödeme yok)
##       --satin-sahte satın almalar 1 sn sonra başarılı sayılır (kayda yazılmaz)
extends Node

signal degisti                          ## fiyat / sahiplik / durum değişti
signal sonuc(tur: String, urun: String) ## "acildi", "kredi", "iptal", "bekliyor", "hata"

const UCRETSIZ_BOLUM := 5
const KAYIT := "user://satin.cfg"
## 12.82 promosyon kodu: Google Play promosyon kodları ve App Store teklif kodları (Apple uygulama içi ürünlerde promosyon kodunu bunlarla değiştirdi).
const KOD_ADRES := {"iOS": "https://apps.apple.com/redeem?ctx=offercodes&id=6846456019&code=", "Android": "https://play.google.com/redeem?code="}
const KOD_SINIR := 64
## 13.2: mağazadaki puanlama sayfası (HAKKINDA > PUAN VER)
const PUAN_ADRES := {"iOS": "https://apps.apple.com/app/id6846456019?action=write-review", "Android": "https://play.google.com/store/apps/details?id=com.burak383.ateshatti"}
## Bu bölümler bitince Google'ın kendi puanlama penceresi istenir; her biri bir kez. App Store'da yalnız düğme var.
const PUAN_BOLUM := [4, 11, 21]
const TAM := "tam_surum"
const KARAKTERLER := "tum_karakterler"
var MAGAZA_YOK := "APP STORE'A ULAŞILAMADI" if OS.get_name() == "iOS" else "GOOGLE PLAY'E ULAŞILAMADI"

## Ürünler (Play Console'da aynı kimliklerle). varsayilan: fiyat gelmeden gösterilen.
const URUNLER := {
	"tam_surum": {"tur": "kalici", "ad": "TAM SÜRÜM", "aciklama": "6. bölümden 27. bölüme kadar her şey açılır.", "varsayilan": "99 TL"},
	"kredi_500": {"tur": "tuketim", "ad": "500 KREDİ", "kredi": 500, "aciklama": "Mağazada yetenek ve karakter almak için.", "varsayilan": "29,99 TL"},
	"kredi_1500": {"tur": "tuketim", "ad": "1500 KREDİ", "kredi": 1500, "aciklama": "500'lük pakete göre %28 daha fazla kredi.", "varsayilan": "69,99 TL"},
	"kredi_4000": {"tur": "tuketim", "ad": "4000 KREDİ", "kredi": 4000, "aciklama": "En avantajlı paket.", "varsayilan": "149,99 TL"},
	"tum_karakterler": {"tur": "kalici", "ad": "TÜM KARAKTERLER", "aciklama": "Kamuflaj, Mor Muhafız, Öncü-07 ve Kızıl Muhafız hemen açılır.", "varsayilan": "79,99 TL"},
}
## Mağaza ekranındaki sıra
const SIRA := ["tam_surum", "kredi_500", "kredi_1500", "kredi_4000", "tum_karakterler"]

var sahip := {}           ## kalıcı ürün id -> true
var fiyat := {}           ## id -> Google'dan gelen yerel fiyat
var durum := ""           ## ekranda gösterilecek kısa durum (hata vb.)
var mesgul := false       ## satın alma penceresi açık
var acik: bool:           ## tam sürüm alındı mı (eski adı)
	get: return sahip.get(TAM, false)
var _verilen: Array = []  ## kredisi verilmiş satın alma token'ları
var _eklenti: Object = null
var _ios: Object = null           ## v5.60: InAppStore (App Store)
var _ios_geri_bulunan := 0
var _sahte := false
var _test := false


func _ready() -> void:
	if OS.has_feature("onizleme"):
		return
	var args := OS.get_cmdline_user_args() if OS.has_feature("editor") else PackedStringArray()
	_test = args.has("--satin-test")
	_sahte = args.has("--satin-sahte")
	if not (_sahte or _test):
		var c := Kayit.cfg_yukle(KAYIT)
		if Kayit.guvenli(c):
			if bool(c.get_value("satin", "acik", false)):
				sahip[TAM] = true
			for id in Array(c.get_value("satin", "sahip", [])):
				sahip[str(id)] = true
		_verilen = Array(c.get_value("satin", "verilen", []))
	if _sahte:
		for id in URUNLER:
			fiyat[id] = str(URUNLER[id].varsayilan)
	if _sahte or _test:
		return
	if Engine.has_singleton("AtesHattiOdeme"):
		_eklenti = Engine.get_singleton("AtesHattiOdeme")
		_eklenti.connect("fiyat", _fiyat_geldi)
		_eklenti.connect("sahip", _sahip)
		_eklenti.connect("tuketim", _android_tuketim)
		_eklenti.connect("tuketildi", _tuketildi)
		_eklenti.connect("bekliyor", _bekliyor)
		_eklenti.connect("hata", _hata)
		_eklenti.connect("iptal", _iptal)
		_baglan()
	elif Engine.has_singleton("InAppStore"):
		_ios = Engine.get_singleton("InAppStore")
		_ios.set_auto_finish_transaction(false)
		_ios.request_product_info({"product_ids": PackedStringArray(URUNLER.keys())})


## v5.60: InAppStore olaylarını her karede toplar (eklenti sinyal değil kuyruk kullanır).
func _process(_d: float) -> void:
	if _ios == null:
		return
	while _ios.get_pending_event_count() > 0:
		_ios_olay(_ios.pop_pending_event())


func _ios_olay(e: Dictionary) -> void:
	var tur := str(e.get("type", ""))
	var sonuc_ := str(e.get("result", ""))
	var id := str(e.get("product_id", ""))
	match tur:
		"product_info":
			if sonuc_ == "ok":
				var ids: Array = e.get("ids", [])
				var fiyatlar: Array = e.get("localized_prices", [])
				for i in mini(ids.size(), fiyatlar.size()):
					_fiyat_geldi(str(ids[i]), str(fiyatlar[i]))
			else:
				push_warning("app store urun bilgisi: %s" % str(e.get("error", "")))
		"purchase", "restore":
			if sonuc_ == "ok":
				if tur == "restore":
					_ios_geri_bulunan += 1
				_ios_teslim(id, str(e.get("transaction_id", "")), str(e.get("jws", "")))
			elif sonuc_ == "completed":
				mesgul = false
				durum = "SATIN ALIMLAR YÜKLENDİ" if _ios_geri_bulunan > 0 else "SATIN ALIM BULUNAMADI"
				degisti.emit()
			elif sonuc_ == "error":
				var m := str(e.get("error", "")).to_lower()
				if "cancel" in m or "iptal" in m:
					_iptal()
				else:
					_hata(-100, str(e.get("error", "")))
				if id != "":
					_ios.finish_transaction(id)


func _ios_teslim(id: String, islem: String, jws: String) -> void:
	if await _gecersiz({"magaza": "apple", "urun": id, "islem": islem, "jws": jws}):
		_ios.finish_transaction(id)
	elif URUNLER.get(id, {}).get("tur", "") == "tuketim":
		_tuketim(id, "ios-" + islem if not islem.is_empty() else "")
	elif _sahip(id, true):
		_ios.finish_transaction(id)


## 12.47: satın almayı sunucu mağazaya sorar. Yalnız mağaza "geçersiz" derse ya da işlem başka hesapta kullanılmışsa true;
## internet yoksa, sunucu kurulmadıysa ya da mağaza cevap vermediyse cihazdaki mağaza cevabına uyulur, ödeyen oyuncu beklemez.
func _gecersiz(g: Dictionary) -> bool:
	var r := await Sunucu.istek("/satin/dogrula", g)
	if not r.ok or str(r.get("durum", "")) != "gecersiz":
		return false
	mesgul = false
	durum = "SATIN ALMA DOĞRULANAMADI"
	push_warning("satın alma geçersiz: %s" % str(g.urun))
	degisti.emit()
	sonuc.emit("hata", str(g.urun))
	return true


func _android_tuketim(id: String, token: String) -> void:
	if not await _gecersiz({"magaza": "google", "urun": id, "token": token}):
		_tuketim(id, token)


func _baglan() -> void:
	var kalici: PackedStringArray = []
	var tuketim: PackedStringArray = []
	for id in URUNLER:
		if URUNLER[id].tur == "kalici":
			kalici.append(id)
		else:
			tuketim.append(id)
	_eklenti.call("baslat", ",".join(kalici), ",".join(tuketim))


## Mağazada (kodla ya da başka cihazda) alınan ürün oyuna dönünce gelsin. iPhone'da StoreKit kuyruğu kendisi haber verir.
func _notification(ne: int) -> void:
	if ne == NOTIFICATION_APPLICATION_RESUMED and _eklenti != null and not mesgul:
		_eklenti.call("yenile")


func kod_temiz(kod: String) -> String:
	return RegEx.create_from_string("\\s+").sub(kod, "", true).left(KOD_SINIR)


## Mağazanın kod sayfasını açar. Biçimi bozuk kodda false.
func kod_kullan(kod: String) -> bool:
	kod = kod_temiz(kod)
	if RegEx.create_from_string("^[A-Za-z0-9_-]{4,}$").search(kod) == null:
		return false
	if _sahte:
		_tuketim("kredi_500", "kod-" + kod)
		return true
	return KOD_ADRES.has(OS.get_name()) and OS.shell_open(KOD_ADRES[OS.get_name()] + kod) == OK


## Satın almalar bu cihazda geçerli mi (Android; testte masaüstü de).
func gerekli() -> bool:
	if OS.has_feature("onizleme") or (OS.has_feature("editor") and OS.get_cmdline_user_args().has("--test-botu")):
		return false
	return OS.get_name() in ["Android", "iOS"] or _test or _sahte


func kilitli(bolum_no: int) -> bool:
	return gerekli() and bolum_no > UCRETSIZ_BOLUM and not acik


func sahip_mi(id: String) -> bool:
	return sahip.get(id, false)


## Karakterler satın alındıysa Gorunum hepsini açık sayar.
func karakterler_acik() -> bool:
	return gerekli() and sahip_mi(KARAKTERLER)


## Fiyat yazısı; piksel yazı tipinde ₺ / € / £ yok: "₺99,99" -> "99,99 TL"
func fiyat_yazisi(id: String = TAM) -> String:
	var f: String = fiyat.get(id, "")
	if f == "":
		return "..."
	f = f.replace(" ", " ")
	for sem in [["₺", "TL"], ["€", "EUR"], ["£", "GBP"]]:
		if sem[0] in f:
			f = f.replace(sem[0], "").strip_edges() + " " + sem[1]
	return f


func satin_al(id: String = TAM) -> void:
	if URUNLER.get(id, {}).get("tur", "") == "kalici" and sahip_mi(id):
		sonuc.emit("acildi", id)
		return
	if mesgul or not URUNLER.has(id):
		return
	if not _sahte and str(fiyat.get(id, "")).is_empty():
		durum = MAGAZA_YOK if _eklenti == null and _ios == null else "YÜKLENİYOR..."
		degisti.emit()
		return
	durum = ""
	if _sahte:
		mesgul = true
		degisti.emit()
		await get_tree().create_timer(1.0).timeout
		mesgul = false
		if URUNLER[id].tur == "kalici":
			_sahip(id, true)
		else:
			_tuketim(id, "sahte-%d" % Time.get_ticks_msec())
		return
	if _ios != null:
		mesgul = true
		degisti.emit()
		if _ios.purchase({"product_id": id}) != OK:
			_hata(-101, "purchase istegi")
		return
	if _eklenti == null:
		durum = MAGAZA_YOK
		degisti.emit()
		sonuc.emit("hata", id)
		return
	mesgul = true
	degisti.emit()
	_eklenti.call("satin_al", id)


## "Satın alımları geri yükle": Google Play'e yeniden sorar.
func geri_yukle() -> void:
	durum = "KONTROL EDİLİYOR..."
	degisti.emit()
	if _sahte:
		await get_tree().create_timer(0.5).timeout
		durum = "SATIN ALIM BULUNAMADI" if sahip.is_empty() else "SATIN ALIMLAR YÜKLENDİ"
		degisti.emit()
		return
	if _ios != null:
		_ios_geri_bulunan = 0
		_ios.restore_purchases()
		return
	if _eklenti == null:
		durum = MAGAZA_YOK
		degisti.emit()
		return
	_baglan()


func _kaydet() -> bool:
	if _sahte or _test:
		return true
	if Kayit.yazma_kapali():
		return false
	var c := ConfigFile.new()
	c.set_value("satin", "acik", acik)
	c.set_value("satin", "sahip", sahip.keys())
	c.set_value("satin", "verilen", _verilen)
	return Kayit.cfg_kaydet(c, KAYIT)


func _fiyat_geldi(id: String, f: String) -> void:
	fiyat[id] = f
	degisti.emit()


func _sahip(id: String, var_mi: bool) -> bool:
	mesgul = false
	if URUNLER.get(id, {}).get("tur", "") != "kalici":
		_hata(-102, "Kalıcı ürün kimliği tanınmıyor")
		return false
	var onceki := sahip_mi(id)
	if var_mi:
		sahip[id] = true
	else:
		sahip.erase(id)
	if onceki != var_mi and not _kaydet():
		if onceki:
			sahip[id] = true
		else:
			sahip.erase(id)
		_hata(-103, "Ürün kaydedilemedi, işlem sonlandırılmadı")
		return false
	if var_mi:
		if not onceki:
			durum = ""
			sonuc.emit("acildi", id)
	elif durum == "KONTROL EDİLİYOR...":
		durum = "SATIN ALIM BULUNAMADI"
	degisti.emit()
	return true


## Ödenmiş kredi paketi: krediyi ver, kaydet, sonra Google'da tüket.
func _tuketim(id: String, token: String) -> void:
	mesgul = false
	var k := int(URUNLER.get(id, {}).get("kredi", 0))
	if token.strip_edges().is_empty() or k <= 0:
		_hata(-102, "Ürün veya işlem kimliği eksik")
		return
	# Eski sürümün teslimatlarını koru. Yeni işlem kimliği ve bakiye birlikte
	# saklanır. Yeniden bildirim gelirse ikinci kez kredi ekleme.
	if not token in _verilen and not token in Ayar.kredi_islemleri:
		Ayar.kredi += k
		if _sahte or _test:
			_verilen.append(token)
		else:
			Ayar.kredi_islemleri.append(token)
			if not Ayar.kaydet():
				Ayar.kredi_islemleri.pop_back()
				Ayar.kredi -= k
				_hata(-103, "Kredi kaydedilemedi, işlem sonlandırılmadı")
				return
		durum = ""
		sonuc.emit("kredi", id)
	degisti.emit()
	if _eklenti != null:
		_eklenti.call("tuket", token)
	elif _ios != null:
		_ios.finish_transaction(id)


func _tuketildi(_token: String) -> void:
	pass


func _bekliyor(id: String) -> void:
	mesgul = false
	durum = "ÖDEME BEKLENİYOR. ONAYLANINCA AÇILACAK"
	degisti.emit()
	sonuc.emit("bekliyor", id)


func _hata(kod: int, mesaj: String) -> void:
	mesgul = false
	push_warning("satin alma: %d %s" % [kod, mesaj])
	match kod:
		2, -1, 3:     # SERVICE_UNAVAILABLE / SERVICE_DISCONNECTED / BILLING_UNAVAILABLE
			durum = MAGAZA_YOK
		4:            # ITEM_UNAVAILABLE
			durum = "ÜRÜN ŞU AN SATIŞTA DEĞİL"
		_:
			durum = "%s (%d)" % [Dil.cevir("SATIN ALMA TAMAMLANAMADI"), kod]
	degisti.emit()
	sonuc.emit("hata", "")


func _iptal() -> void:
	mesgul = false
	durum = ""
	degisti.emit()
	sonuc.emit("iptal", "")


## Bölüm bitti: sırası geldiyse Google'dan puanlama penceresini ister (göstermeye Google karar verir).
func puan_iste(bolum: int) -> bool:
	if bolum not in PUAN_BOLUM or bolum <= Ayar.puan_istendi:
		return false
	Ayar.puan_istendi = bolum
	Ayar.kaydet()
	if _eklenti:
		_eklenti.call("puan_iste")
	return true
