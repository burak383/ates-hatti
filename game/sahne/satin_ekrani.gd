## v5.58-5.59: Google Play satın alma ekranı (Android).
##   mod "kilit"  : 5. bölümden sonrası kilitliyken (TAM SÜRÜM, GERİ YÜKLE, GERİ)
##   mod "magaza" : MAĞAZA (TL) - tam sürüm, kredi paketleri, tüm karakterler
## Klavye / kol: yukarı-aşağı, START-ZIPLA seç, SELECT-ATEŞ geri. Dokunma: satıra dokun.
class_name SatinEkrani
extends Node2D

signal bitti(acildi: bool)

const ORTA := 213.0
const SARI := Color("ffd84a")
const TURUNCU := Color("ff8a3a")
const YESIL := Color("7aff6a")
const SOLUK := Color(0.72, 0.74, 0.8)

var input_source: Callable
var mod := "kilit"
var bolum_no := 6
var secili := 0
var held := 0
var t := 0
var dokunma_hit := 0
var _dokunulan := -1
var _bitti := false
var _tesekkur := -1
var _tesekkur_yazi := ""

var _satirlar: Array = []   ## [id, Yazi, sag Yazi]
var _satir_y: Array = []
var _aciklama: Yazi
var _durum: Yazi
var _kredi: Yazi


func _ready() -> void:
	var panel := BaslikEkrani.Kutu.new()
	panel.boyut = Vector2(360, 222)
	panel.position = Vector2(ORTA - 180, 9)
	add_child(panel)
	var ids: Array = []
	if mod == "kilit":
		_yazi("TAM SÜRÜM", Vector2(ORTA, 22), TURUNCU, true)
		_yazi("İLK %d BÖLÜM ÜCRETSİZ." % Satin.UCRETSIZ_BOLUM, Vector2(ORTA, 54), Color.WHITE)
		_yazi("%d. BÖLÜM VE SONRASI TAM SÜRÜMDE." % (Satin.UCRETSIZ_BOLUM + 1), Vector2(ORTA, 68), Color.WHITE)
		_yazi("22 BÖLÜM DAHA, DEV PATRONLAR, GİZLİ SON.", Vector2(ORTA, 86), SOLUK)
		_yazi("TEK SEFERLİK ÖDEME. REKLAM YOK.", Vector2(ORTA, 100), SOLUK)
		ids = [Satin.TAM, "geri_yukle", "geri"]
		_satir_y = [134.0, 154.0, 174.0]
	else:
		_yazi("MAĞAZA", Vector2(ORTA, 22), TURUNCU, true)
		ids = Satin.SIRA.duplicate()
		ids.append_array(["geri_yukle", "geri"])
		for i in ids.size():
			_satir_y.append(50.0 + i * 16.0)
	for i in ids.size():
		var sol := _yazi("", Vector2(ORTA - 150, _satir_y[i]), Color.WHITE)
		sol.hiza = Yazi.Hiza.SOL
		var sag := _yazi("", Vector2(ORTA + 150, _satir_y[i]), SARI)
		sag.hiza = Yazi.Hiza.SAG
		_satirlar.append([ids[i], sol, sag])
	_aciklama = _yazi("", Vector2(ORTA, 178 if mod == "magaza" else 112), SOLUK)
	_kredi = _yazi("", Vector2(ORTA, 192), SOLUK)
	_durum = _yazi("", Vector2(ORTA, 208), SARI)
	if mod == "kilit":
		_aciklama.visible = false
	Satin.degisti.connect(_guncelle)
	Satin.sonuc.connect(_sonuc)
	_guncelle()


func _yazi(s: String, p: Vector2, c: Color, buyuk := false) -> Yazi:
	var y := Yazi.new()
	y.text = s
	y.position = p
	y.color = c
	y.boyut = Yazi.BUYUK if buyuk else Yazi.KUCUK
	y.hiza = Yazi.Hiza.ORTA
	add_child(y)
	return y


func _ad(id: String) -> String:
	match id:
		"geri_yukle":
			return Dil.cevir("SATIN ALIMI GERİ YÜKLE")
		"geri":
			return Dil.cevir("GERİ")
	if mod == "kilit" and id == Satin.TAM:
		return Dil.cevir("SATIN AL")
	return Dil.cevir(str(Satin.URUNLER[id].ad))


func _sag(id: String) -> String:
	if not Satin.URUNLER.has(id):
		return ""
	if Satin.URUNLER[id].tur == "kalici" and Satin.sahip_mi(id):
		return Dil.cevir("ALINDI")
	return Satin.fiyat_yazisi(id)


func _guncelle() -> void:
	for i in _satirlar.size():
		var r: Array = _satirlar[i]
		var sec := i == secili
		r[1].text = ("> " if sec else "  ") + _ad(r[0])
		r[1].color = SARI if sec else Color.WHITE
		r[2].text = _sag(r[0])
		r[2].color = YESIL if r[2].text == Dil.cevir("ALINDI") else (SARI if sec else Color(1, 0.85, 0.5))
	var sid: String = _satirlar[secili][0]
	if mod == "magaza":
		_aciklama.text = Dil.cevir(str(Satin.URUNLER[sid].aciklama)) if Satin.URUNLER.has(sid) else ""
		_kredi.text = "%s: %d" % [Dil.cevir("KREDİN"), Ayar.kredi]
	if _tesekkur >= 0:
		_durum.text = _tesekkur_yazi
		_durum.color = YESIL
	elif Satin.mesgul:
		_durum.text = "APP STORE AÇILIYOR..." if OS.get_name() == "iOS" else "GOOGLE PLAY AÇILIYOR..."
		_durum.color = SARI
	else:
		_durum.text = Satin.durum
		_durum.color = SARI
	queue_redraw()


func _sonuc(tur: String, urun: String) -> void:
	if tur == "acildi" or tur == "kredi":
		_tesekkur = 0
		if tur == "kredi":
			_tesekkur_yazi = "%s +%d %s" % [Dil.cevir("TEŞEKKÜRLER!"), int(Satin.URUNLER[urun].kredi), Dil.cevir("KREDİ")]
		elif urun == Satin.TAM:
			_tesekkur_yazi = Dil.cevir("TEŞEKKÜRLER! TAM SÜRÜM AÇILDI")
		else:
			_tesekkur_yazi = Dil.cevir("TEŞEKKÜRLER! KARAKTERLER AÇILDI")
		Ses.play("ekstra_can")
	_guncelle()


func _draw() -> void:
	# seçili satırın arkasında ince bir şerit
	var y: float = _satir_y[secili]
	draw_rect(Rect2(ORTA - 156, y - 3, 312, 13), Color(1, 0.85, 0.3, 0.12))


func _physics_process(_d: float) -> void:
	t += 1
	if _bitti:
		return
	if _tesekkur >= 0:
		_tesekkur += 1
		# kilit ekranı tam sürüm alınınca kapanır; mağaza açık kalır
		if _tesekkur > 100:
			if mod == "kilit" and Satin.acik:
				_kapat(true)
				return
			_tesekkur = -1
			_guncelle()
		return
	var now: int = input_source.call() if input_source.is_valid() else 0
	var hit := now & ~held
	held = now
	hit |= dokunma_hit
	dokunma_hit = 0
	if t < 10 or Satin.mesgul:
		return
	if _dokunulan >= 0:
		secili = _dokunulan
		_dokunulan = -1
		_guncelle()
	var n := _satirlar.size()
	if hit & Girdi.YUKARI:
		secili = wrapi(secili - 1, 0, n)
		Ses.play("menu")
		_guncelle()
	elif hit & Girdi.ASAGI:
		secili = wrapi(secili + 1, 0, n)
		Ses.play("menu")
		_guncelle()
	if hit & (Girdi.START | Girdi.ZIPLA):
		_sec()
	elif hit & (Girdi.SELECT | Girdi.ATES):
		geri()


func _sec() -> void:
	Ses.play("menu")
	var id: String = _satirlar[secili][0]
	match id:
		"geri_yukle":
			Satin.geri_yukle()
		"geri":
			geri()
		_:
			Satin.satin_al(id)
	_guncelle()


## Dokunma / fare (oyun resmi koordinatı, 426x240).
func tikla(p: Vector2) -> bool:
	for i in _satir_y.size():
		if absf(p.y - (float(_satir_y[i]) + 3.0)) <= 7.5 and absf(p.x - ORTA) <= 165.0:
			_dokunulan = i
			dokunma_hit |= Girdi.START
			return true
	return true


## Telefonun geri tuşu / Esc.
func geri() -> bool:
	if not Satin.mesgul and not _bitti:
		_kapat(Satin.acik)
	return true


func _kapat(acildi: bool) -> void:
	if _bitti:
		return
	_bitti = true
	bitti.emit(acildi)
