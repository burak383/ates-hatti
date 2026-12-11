## v5.58: Tam sürüm satın alma (Google Play, tek seferlik ürün).
## İlk UCRETSIZ_BOLUM bölüm ücretsiz; sonrası "tam_surum" satın alınınca açılır.
## Yalnız Android'de geçerli: PC (Steam) ve iOS sürümünde kilit yok.
##
## Google Play tarafı: addons/AtesHattiOdeme (kendi Android eklentimiz, Billing Library 9).
## Satın alma onaylanır (acknowledge) ve sonuç user://satin.cfg'ye yazılır; internet
## yokken de açık kalır. Açılışta Google'a yeniden sorulur (iade edilmişse kilit geri gelir).
##
## Test: --satin-test  masaüstünde kilidi açar (gerçek ödeme yok)
##       --satin-sahte satın al düğmesi 1 sn sonra başarılı sayılır
extends Node

signal degisti            ## acik / fiyat / durum değişti
signal sonuc(tur: String) ## "acildi", "iptal", "bekliyor", "hata"

const URUN := "tam_surum"
const UCRETSIZ_BOLUM := 5
const KAYIT := "user://satin.cfg"
const VARSAYILAN_FIYAT := "99 TL"

var acik := false
var fiyat := ""
var durum := ""           ## ekranda gösterilecek kısa durum (hata vb.)
var mesgul := false       ## satın alma penceresi açık
var _eklenti: Object = null
var _sahte := false
var _test := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_test = args.has("--satin-test")
	_sahte = args.has("--satin-sahte")
	var c := ConfigFile.new()
	if not (_sahte or _test) and c.load(KAYIT) == OK:
		acik = bool(c.get_value("satin", "acik", false))
	if _sahte:
		fiyat = "₺99,99"
	if Engine.has_singleton("AtesHattiOdeme"):
		_eklenti = Engine.get_singleton("AtesHattiOdeme")
		_eklenti.connect("fiyat", _fiyat_geldi)
		_eklenti.connect("sahip", _sahip)
		_eklenti.connect("bekliyor", _bekliyor)
		_eklenti.connect("hata", _hata)
		_eklenti.connect("iptal", _iptal)
		_eklenti.call("baslat", URUN)


## Kilit bu cihazda geçerli mi (Android; testte masaüstü de).
func gerekli() -> bool:
	if OS.get_cmdline_user_args().has("--test-botu"):
		return false
	return OS.get_name() == "Android" or _test or _sahte


func kilitli(bolum_no: int) -> bool:
	return gerekli() and bolum_no > UCRETSIZ_BOLUM and not acik


func fiyat_yazisi() -> String:
	if fiyat == "":
		return VARSAYILAN_FIYAT
	# piksel yazı tipinde ₺ / € / £ yok: "₺99,99" -> "99,99 TL"
	var f := fiyat.replace("\u00a0", " ")
	for sem in [["₺", "TL"], ["€", "EUR"], ["£", "GBP"]]:
		if sem[0] in f:
			f = f.replace(sem[0], "").strip_edges() + " " + sem[1]
	return f


func satin_al() -> void:
	if acik:
		sonuc.emit("acildi")
		return
	durum = ""
	if _sahte:
		mesgul = true
		degisti.emit()
		await get_tree().create_timer(1.0).timeout
		mesgul = false
		_sahip(true)
		return
	if _eklenti == null:
		durum = "GOOGLE PLAY'E ULAŞILAMADI"
		degisti.emit()
		sonuc.emit("hata")
		return
	mesgul = true
	degisti.emit()
	_eklenti.call("satin_al")


## "Satın alımları geri yükle": Google Play'e yeniden sorar.
func geri_yukle() -> void:
	durum = "KONTROL EDİLİYOR..."
	degisti.emit()
	if _sahte:
		await get_tree().create_timer(0.5).timeout
		durum = "SATIN ALIM BULUNAMADI" if not acik else ""
		degisti.emit()
		return
	if _eklenti == null:
		durum = "GOOGLE PLAY'E ULAŞILAMADI"
		degisti.emit()
		return
	_eklenti.call("baslat", URUN)


func _kaydet() -> void:
	if _sahte or _test or Kayit.yazma_kapali():
		return    # test koşuları oyuncunun kaydına dokunmaz
	var c := ConfigFile.new()
	c.set_value("satin", "acik", acik)
	c.save(KAYIT)


func _fiyat_geldi(f: String) -> void:
	fiyat = f
	degisti.emit()


func _sahip(var_mi: bool) -> void:
	mesgul = false
	var onceki := acik
	acik = var_mi
	if acik != onceki:
		_kaydet()
	if acik:
		durum = ""
		degisti.emit()
		sonuc.emit("acildi")
	else:
		if durum == "KONTROL EDİLİYOR...":
			durum = "SATIN ALIM BULUNAMADI"
		degisti.emit()


func _bekliyor() -> void:
	mesgul = false
	durum = "ÖDEME BEKLENİYOR. ONAYLANINCA AÇILACAK"
	degisti.emit()
	sonuc.emit("bekliyor")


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
	sonuc.emit("hata")


func _iptal() -> void:
	mesgul = false
	durum = ""
	degisti.emit()
	sonuc.emit("iptal")
