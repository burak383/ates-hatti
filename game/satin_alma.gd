## v5.58-5.59: Google Play satın almaları (yalnız Android; PC ve iOS'ta kilit ve mağaza yok).
##   tam_surum        kalıcı: 6. bölüm ve sonrası (ilk UCRETSIZ_BOLUM bölüm ücretsiz)
##   tum_karakterler  kalıcı: bütün karakter görünümleri (Gorunum.acik_mi buna da bakar)
##   kredi_500/1500/4000  tüketilen: oyun içi mağaza KREDİSİ (Ayar.kredi)
## Google Play tarafı: addons/AtesHattiOdeme (kendi eklentimiz, Billing Library 9; kaynak
## araclar/odeme_eklentisi/). Kalıcılar user://satin.cfg'de saklanır (internet yokken de açık);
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
const TAM := "tam_surum"
const KARAKTERLER := "tum_karakterler"

## Ürünler (Play Console'da aynı kimliklerle). varsayilan: fiyat gelmeden gösterilen.
const URUNLER := {
	"tam_surum": {"tur": "kalici", "ad": "TAM SÜRÜM", "aciklama": "6. bölümden 21. bölüme kadar her şey açılır.", "varsayilan": "99 TL"},
	"kredi_500": {"tur": "tuketim", "ad": "500 KREDİ", "kredi": 500, "aciklama": "Mağazada yetenek ve karakter almak için.", "varsayilan": "29,99 TL"},
	"kredi_1500": {"tur": "tuketim", "ad": "1500 KREDİ", "kredi": 1500, "aciklama": "500'lük pakete göre %28 daha fazla kredi.", "varsayilan": "69,99 TL"},
	"kredi_4000": {"tur": "tuketim", "ad": "4000 KREDİ", "kredi": 4000, "aciklama": "Bütün mağazaya yeter. En avantajlı paket.", "varsayilan": "149,99 TL"},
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
var _sahte := false
var _test := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_test = args.has("--satin-test")
	_sahte = args.has("--satin-sahte")
	var c := ConfigFile.new()
	if not (_sahte or _test) and c.load(KAYIT) == OK:
		if bool(c.get_value("satin", "acik", false)):
			sahip[TAM] = true
		for id in Array(c.get_value("satin", "sahip", [])):
			sahip[str(id)] = true
		_verilen = Array(c.get_value("satin", "verilen", []))
	if _sahte:
		for id in URUNLER:
			fiyat[id] = str(URUNLER[id].varsayilan)
	if Engine.has_singleton("AtesHattiOdeme"):
		_eklenti = Engine.get_singleton("AtesHattiOdeme")
		_eklenti.connect("fiyat", _fiyat_geldi)
		_eklenti.connect("sahip", _sahip)
		_eklenti.connect("tuketim", _tuketim)
		_eklenti.connect("tuketildi", _tuketildi)
		_eklenti.connect("bekliyor", _bekliyor)
		_eklenti.connect("hata", _hata)
		_eklenti.connect("iptal", _iptal)
		_baglan()


func _baglan() -> void:
	var kalici: PackedStringArray = []
	var tuketim: PackedStringArray = []
	for id in URUNLER:
		if URUNLER[id].tur == "kalici":
			kalici.append(id)
		else:
			tuketim.append(id)
	_eklenti.call("baslat", ",".join(kalici), ",".join(tuketim))


## Satın almalar bu cihazda geçerli mi (Android; testte masaüstü de).
func gerekli() -> bool:
	if OS.get_cmdline_user_args().has("--test-botu"):
		return false
	return OS.get_name() == "Android" or _test or _sahte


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
		return str(URUNLER.get(id, {}).get("varsayilan", ""))
	f = f.replace(" ", " ")
	for sem in [["₺", "TL"], ["€", "EUR"], ["£", "GBP"]]:
		if sem[0] in f:
			f = f.replace(sem[0], "").strip_edges() + " " + sem[1]
	return f


func satin_al(id: String = TAM) -> void:
	if URUNLER.get(id, {}).get("tur", "") == "kalici" and sahip_mi(id):
		sonuc.emit("acildi", id)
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
	if _eklenti == null:
		durum = "GOOGLE PLAY'E ULAŞILAMADI"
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
	if _eklenti == null:
		durum = "GOOGLE PLAY'E ULAŞILAMADI"
		degisti.emit()
		return
	_baglan()


func _kaydet() -> void:
	if _sahte or _test or Kayit.yazma_kapali():
		return    # test koşuları oyuncunun kaydına dokunmaz
	var c := ConfigFile.new()
	c.set_value("satin", "acik", acik)
	c.set_value("satin", "sahip", sahip.keys())
	c.set_value("satin", "verilen", _verilen)
	c.save(KAYIT)


func _fiyat_geldi(id: String, f: String) -> void:
	fiyat[id] = f
	degisti.emit()


func _sahip(id: String, var_mi: bool) -> void:
	mesgul = false
	var onceki := sahip_mi(id)
	if var_mi:
		sahip[id] = true
	else:
		sahip.erase(id)
	if onceki != var_mi:
		_kaydet()
	if var_mi:
		if not onceki:
			durum = ""
			sonuc.emit("acildi", id)
	elif durum == "KONTROL EDİLİYOR...":
		durum = "SATIN ALIM BULUNAMADI"
	degisti.emit()


## Ödenmiş kredi paketi: krediyi ver, kaydet, sonra Google'da tüket.
func _tuketim(id: String, token: String) -> void:
	mesgul = false
	if not token in _verilen:
		var k := int(URUNLER.get(id, {}).get("kredi", 0))
		Ayar.kredi += k
		if not (_sahte or _test):
			Ayar.kaydet()
		_verilen.append(token)
		if _verilen.size() > 100:
			_verilen = _verilen.slice(-100)
		_kaydet()
		durum = ""
		sonuc.emit("kredi", id)
	degisti.emit()
	if _eklenti != null:
		_eklenti.call("tuket", token)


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
			durum = "GOOGLE PLAY'E ULAŞILAMADI"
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
