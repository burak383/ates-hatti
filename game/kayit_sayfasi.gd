## 12.47: AYARLAR > KAYIT sayfası (Yerel panelinde açılır): bulut yedeği, taşıma kodu, iki kayıt arasında seçim.
extends Node

var l                              # Yerel
var _oturum := 0


func _ready() -> void:
	l = get_parent()


func _sayfa(baslik: String) -> void:
	_oturum += 1
	l.durum = "kayit"
	l._temizle("ATEŞ HATTI    /    KAYIT")
	l._yazi(baslik, Rect2(26, 60, 800, 34), 21, l.TURKUAZ)


func _ozet_yazi(o: Dictionary) -> String:
	return "BÖLÜM %d   •   %d DERECE   •   %d BAŞARIM   •   %d KREDİ" % [o.get("bolum", 1), o.get("derece", 0), o.get("basarim", 0), o.get("kredi", 0)]


func _tarih(an: float) -> String:
	var fark: int = Time.get_time_zone_from_system().bias * 60
	return Time.get_datetime_string_from_unix_time(int(an / 1000.0) + fark, true).left(16)


func ac() -> void:
	if not l.acik:
		l.ac()
	l._kapat()
	_sayfa("KAYDIN")
	l._yazi("Bu cihaz", Rect2(26, 104, 160, 34), 18, l.SOLUK)
	l._yazi(_ozet_yazi(Yedek.ozet()), Rect2(190, 104, 640, 34), 18)
	l._yazi("Bulut", Rect2(26, 142, 160, 34), 18, l.SOLUK)
	var bulut: Label = l._yazi("", Rect2(190, 142, 640, 34), 18)
	l._dugme("ŞİMDİ YEDEKLE", Rect2(26, 196, 395, 54), _yedekle, true)
	l._dugme("BULUTTAN YÜKLE", Rect2(435, 196, 395, 54), _yukle)
	l._dugme("YENİ TELEFONA TAŞI", Rect2(26, 264, 395, 54), _kod_uret)
	l._dugme("TAŞIMA KODUM VAR", Rect2(435, 264, 395, 54), _kod_sor)
	l._yazi("Gerçek parayla aldıkların mağazadaki GERİ YÜKLE ile gelir.", Rect2(26, 334, 804, 34), 16, l.SOLUK)
	if not Yedek.hesap_var():
		bulut.text = "Yedek yok. İlk yedekte çevrimiçi kimliğin açılır."
		return
	bulut.text = "Bakılıyor…"
	var n := _oturum
	var b := await Yedek.oku()
	if n != _oturum:
		return
	if b.is_empty():
		bulut.text = "Bağlantı yok. İnternetini kontrol et."
	elif not b["var"]:
		bulut.text = "Yedek yok."
	elif Yedek.durum == "cakisma" or not b.benim:
		_sor(b)
	else:
		bulut.text = _ozet_yazi(b.ozet)
		l.bilgi.text = "Son yedek: %s. Bölüm bitince kendiliğinden yenilenir." % _tarih(b.an)


func _yedekle() -> void:
	var n := _oturum
	l.bilgi.text = "Yedekleniyor…"
	var r := await Yedek.yaz()
	if n != _oturum:
		return
	if r.hata == "cakisma":
		var b := await Yedek.oku()
		if n == _oturum and b.get("var", false):
			_sor(b)
		return
	ac()
	l.bilgi.text = "Yedeklendi." if r.ok else "Yedeklenemedi. Bağlantını kontrol et."


func _yukle() -> void:
	var n := _oturum
	l.bilgi.text = "Bakılıyor…"
	var b := await Yedek.oku() if Yedek.hesap_var() else {"var": false}
	if n != _oturum:
		return
	if b.get("var", false):
		_sor(b)
	else:
		l.bilgi.text = "Bağlantı yok. İnternetini kontrol et." if b.is_empty() else "Bulutta yedek yok. Eski telefonunda KAYIT sayfasını aç."


## İki kaydın özeti yan yana; oyuncu seçer. Seçilmeyen kayıt silinir.
func _sor(b: Dictionary) -> void:
	_sayfa("HANGİ KAYITLA DEVAM EDELİM?")
	for i in 2:
		var o: Dictionary = b.ozet if i else Yedek.ozet()
		var x := 435 if i else 26
		l._yazi("BULUT  •  " + _tarih(b.an) if i else "BU CİHAZ", Rect2(x, 104, 395, 34), 20, l.ALTIN)
		l._yazi("BÖLÜM %d   •   %d DERECE" % [o.get("bolum", 1), o.get("derece", 0)], Rect2(x, 142, 395, 34), 19)
		l._yazi("%d BAŞARIM   •   %d KREDİ" % [o.get("basarim", 0), o.get("kredi", 0)], Rect2(x, 178, 395, 34), 19)
	l._dugme("BU CİHAZDAKİ", Rect2(26, 234, 395, 58), func():
		var n := _oturum
		l.bilgi.text = "Yedekleniyor…"
		var r := await Yedek.yaz(true)
		if n == _oturum:
			_sonuc("Bu cihazdaki kayıt buluta yazıldı." if r.ok else "Yedeklenemedi. Bağlantını kontrol et."))
	var yukle: Button = l._dugme("BULUTTAKİ", Rect2(435, 234, 395, 58), func():
		if not Yedek.uygula(b.icerik):
			l.bilgi.text = "Yedek yüklenemedi."
			return
		l.ana._show_title("ayar")
		var n := _oturum
		await Yedek.yaz(true)          # yedeği bundan sonra bu cihaz günceller
		if n == _oturum:
			_sonuc("Buluttaki kayıt yüklendi."))
	yukle.disabled = b.icerik.is_empty()
	l._dugme("VAZGEÇ", Rect2(26, 306, 804, 48), l.geri)
	l.bilgi.text = "Buluttaki yedek bozuk, yüklenemez." if b.icerik.is_empty() else "Seçmediğin kayıt silinir."


func _sonuc(metin: String) -> void:
	ac()
	l.bilgi.text = metin


func _kod_uret() -> void:
	_sayfa("YENİ TELEFONA TAŞI")
	l.bilgi.text = "Yedekleniyor…"
	var n := _oturum
	var kod := await Yedek.kod_uret()
	if n != _oturum:
		return
	if kod == "" and Yedek.durum == "cakisma":
		_yukle()
		return
	if kod == "":
		_sonuc("Kod üretilemedi. Bağlantını kontrol et ya da biraz sonra dene.")
		return
	l._yazi("%s-%s-%s" % [kod.left(4), kod.substr(4, 4), kod.right(4)], Rect2(26, 116, 520, 80), 46, l.ALTIN)
	l._dugme("KOPYALA", Rect2(570, 128, 260, 56), func():
		DisplayServer.clipboard_set(kod)
		l.bilgi.text = "Kod kopyalandı.", true)
	l._yazi("Yeni telefonda AYARLAR > KAYIT > TAŞIMA KODUM VAR ekranına yaz.", Rect2(26, 214, 804, 34), 18)
	l._yazi("İlerlemen, arkadaşların ve adın yeni telefona geçer.", Rect2(26, 250, 804, 34), 18)
	l._dugme("TAMAM", Rect2(26, 306, 804, 48), ac)
	l.bilgi.text = "Kod bir kez kullanılır, 15 dakika geçerlidir. Kimseyle paylaşma."


func _kod_sor() -> void:
	_sayfa("TAŞIMA KODU")
	l._yazi("Eski telefonunda AYARLAR > KAYIT > YENİ TELEFONA TAŞI ile kod üret.", Rect2(26, 104, 804, 34), 18)
	var alan: LineEdit = l._alan("XXXX-XXXX-XXXX", Rect2(26, 152, 520, 60), 14)
	l._dugme("YAPIŞTIR", Rect2(570, 152, 260, 60), func(): alan.text = DisplayServer.clipboard_get().strip_edges().left(14))
	l._dugme("KAYDI GETİR", Rect2(26, 232, 804, 58), func():
		var n := _oturum
		l.bilgi.text = "Aranıyor…"
		var h := await Yedek.kod_kullan(alan.text)
		if n != _oturum:
			return
		if h != "":
			l.bilgi.text = h
			return
		var b := await Yedek.oku()
		if n != _oturum:
			return
		if b.get("var", false):
			_sor(b)
		else:
			_sonuc("Kimliğin taşındı. Bulutta yedek bulunamadı."), true)
	l._dugme("VAZGEÇ", Rect2(26, 306, 804, 48), ac)
	l.bilgi.text = "Bu cihazdaki çevrimiçi kimliğin yerine eski telefonundaki gelir." if Yedek.hesap_var() else ""
