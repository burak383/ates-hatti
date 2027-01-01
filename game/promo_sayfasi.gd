## 12.82: ana menü > PROMO KOD (Yerel panelinde açılır). Kodu oyun değil mağaza onaylar: mağazanın kod sayfası kod yazılı
## açılır, hediye olağan satın alma yolundan (Satin) gelir. Sınama: --satin-sahte
extends Node

var l                              # Yerel
var _alan: LineEdit


func _ready() -> void:
	l = get_parent()
	Satin.sonuc.connect(_sonuc)


func ac() -> void:
	if not l.acik:
		l.ac()
	l._kapat()
	l.durum = "promo"
	l._temizle("ATEŞ HATTI    /    PROMO KOD")
	var ios := OS.get_name() == "iOS"
	l._yazi("KODUNU YAZ", Rect2(26, 60, 800, 34), 21, l.TURKUAZ)
	l._yazi("Kodu App Store onaylar, hediyen oyuna gelir." if ios else "Kodu Google Play onaylar, hediyen oyuna gelir.", Rect2(26, 104, 804, 34), 18)
	_alan = l._alan("KOD", Rect2(26, 152, 520, 60), Satin.KOD_SINIR)
	_alan.text_submitted.connect(func(_t: String): _kullan())
	l._dugme("YAPIŞTIR", Rect2(570, 152, 260, 60), func(): _alan.text = Satin.kod_temiz(DisplayServer.clipboard_get()))
	l._dugme("KODU KULLAN", Rect2(26, 232, 804, 58), _kullan, true)
	l._dugme("VAZGEÇ", Rect2(26, 306, 804, 48), l.geri)


func _kullan() -> void:
	l.bilgi.text = "Mağaza açılıyor. Onaylayınca oyuna dön."
	if not Satin.kod_kullan(_alan.text):
		l.bilgi.text = "Kod geçersiz. Harf ve rakamları kontrol et."


func _sonuc(tur: String, urun: String) -> void:
	if l.durum != "promo" or not tur in ["acildi", "kredi", "bekliyor", "hata"]:
		return
	if tur == "hata":
		l.bilgi.text = Satin.durum
	elif tur == "bekliyor":
		l.bilgi.text = "Mağaza onayı bekleniyor."
	else:
		l.bilgi.text = "%s %s" % [Dil.cevir("HEDİYEN GELDİ:"), Dil.cevir(str(Satin.URUNLER[urun].ad))]
		Ses.play("ekstra_can")
