## v5.58: TAM SÜRÜM ekranı. 5. bölümden sonrası kilitliyken açılır (Android).
## SATIN AL (Google Play penceresi), SATIN ALIMI GERİ YÜKLE, GERİ.
## Klavye / kol: yukarı-aşağı, START-ZIPLA seç, SELECT-ATEŞ geri. Dokunma: satıra dokun.
class_name SatinEkrani
extends Node2D

signal bitti(acildi: bool)

const W := 426.0
const ORTA := 213.0
const SATIR_Y := [138.0, 158.0, 178.0]
const SARI := Color("ffd84a")
const TURUNCU := Color("ff8a3a")
const SOLUK := Color(0.72, 0.74, 0.8)

var input_source: Callable
var bolum_no := 6
var secili := 0
var held := 0
var t := 0
var dokunma_hit := 0
var _dokunulan := -1
var _bitti := false
var _tesekkur := -1

var _satirlar: Array[Yazi] = []
var _durum: Yazi
var _fiyat_y: Yazi


func _ready() -> void:
	var panel := BaslikEkrani.Kutu.new()
	panel.boyut = Vector2(340, 214)
	panel.position = Vector2(ORTA - 170, 13)
	add_child(panel)
	_yazi("TAM SÜRÜM", Vector2(ORTA, 26), TURUNCU, true)
	_yazi("İLK %d BÖLÜM ÜCRETSİZ." % Satin.UCRETSIZ_BOLUM, Vector2(ORTA, 58), Color.WHITE)
	_yazi("%d. BÖLÜM VE SONRASI TAM SÜRÜMDE." % (Satin.UCRETSIZ_BOLUM + 1), Vector2(ORTA, 72), Color.WHITE)
	_yazi("16 BÖLÜM DAHA, DEV PATRONLAR, GİZLİ SON.", Vector2(ORTA, 90), SOLUK)
	_yazi("TEK SEFERLİK ÖDEME. REKLAM YOK.", Vector2(ORTA, 104), SOLUK)
	for i in 3:
		_satirlar.append(_yazi("", Vector2(ORTA, SATIR_Y[i]), Color.WHITE))
	_durum = _yazi("", Vector2(ORTA, 204), SARI)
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


func _guncelle() -> void:
	var adlar := ["%s  -  %s" % [Dil.cevir("SATIN AL"), Satin.fiyat_yazisi()], Dil.cevir("SATIN ALIMI GERİ YÜKLE"), Dil.cevir("GERİ")]
	for i in 3:
		var s: String = adlar[i]
		_satirlar[i].text = ("> " + s + " <") if i == secili else s
		_satirlar[i].color = SARI if i == secili else Color.WHITE
	if _tesekkur >= 0:
		_durum.text = "TEŞEKKÜRLER! TAM SÜRÜM AÇILDI"
		_durum.color = Color("7aff6a")
	elif Satin.mesgul:
		_durum.text = "GOOGLE PLAY AÇILIYOR..."
		_durum.color = SARI
	else:
		_durum.text = Satin.durum
		_durum.color = SARI
	queue_redraw()


func _sonuc(tur: String) -> void:
	if tur == "acildi" and _tesekkur < 0:
		_tesekkur = 0
		Ses.play("ekstra_can")
	_guncelle()


func _draw() -> void:
	# seçili satırın arkasında ince bir şerit
	var y: float = SATIR_Y[secili]
	draw_rect(Rect2(ORTA - 130, y - 3, 260, 13), Color(1, 0.85, 0.3, 0.12))


func _physics_process(_d: float) -> void:
	t += 1
	if _bitti:
		return
	if _tesekkur >= 0:
		_tesekkur += 1
		if _tesekkur > 100:
			_kapat(true)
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
	if hit & Girdi.YUKARI:
		secili = wrapi(secili - 1, 0, 3)
		Ses.play("menu")
		_guncelle()
	elif hit & Girdi.ASAGI:
		secili = wrapi(secili + 1, 0, 3)
		Ses.play("menu")
		_guncelle()
	if hit & (Girdi.START | Girdi.ZIPLA):
		_sec()
	elif hit & (Girdi.SELECT | Girdi.ATES):
		geri()


func _sec() -> void:
	Ses.play("menu")
	match secili:
		0:
			Satin.satin_al()
		1:
			Satin.geri_yukle()
		2:
			geri()
	_guncelle()


## Dokunma / fare (oyun resmi koordinatı, 426x240).
func tikla(p: Vector2) -> bool:
	for i in 3:
		if absf(p.y - (SATIR_Y[i] + 3.0)) <= 9.0 and absf(p.x - ORTA) <= 140.0:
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
