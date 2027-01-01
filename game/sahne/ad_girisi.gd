## v5.5 arcade usulü ad girişi: puan en iyiler listesine girince.
## Yukarı / aşağı harfi değiştirir, sağ / zıpla sonraki harfe geçer, sol /
## ateş bir öncekine (siler); START bitirir. Klavyeden doğrudan da yazılır
## (harfler, Backspace, Enter). Listede yeni kaydın yeri yanıp söner.
## Emits `bitti(ad)`.
class_name AdGirisi
extends Node2D

signal bitti(ad: String)

const HARFLER := "ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ0123456789-. "
const UZUN := 8

var input_source: Callable
var puan := 0
var bolum := 1
var mod := "1P"
var ad := ""
var _imlec := 0
var _harf := 0
var _t := 0
var _onceki := 0
var _tekrar := 0
var _bitti := false
var _yazi_ad: Array = []
var _liste_yazi: Array = []
var _ipucu: Yazi


func _ready() -> void:
	var arka := ColorRect.new()
	arka.color = Color(0.03, 0.02, 0.08, 0.94)
	arka.size = Level.VIEW
	add_child(arka)
	var b := _yazi(Vector2(213, 14), "YENİ REKOR!", Color("ffc868"), Yazi.BUYUK)
	b.hiza = Yazi.Hiza.ORTA
	var p := _yazi(Vector2(213, 38), "PUAN %d   ·   BÖLÜM %d" % [puan, bolum], Color("fff2a0"))
	p.hiza = Yazi.Hiza.ORTA
	var s := _yazi(Vector2(213, 54), "ADINI YAZ", Color("c8c0e0"))
	s.hiza = Yazi.Hiza.ORTA
	if ad == "":
		ad = Skor.son_ad
	ad = ad.substr(0, UZUN)
	_imlec = mini(ad.length(), UZUN - 1)
	_harf_esle()
	for i in UZUN:
		var y := _yazi(Vector2(213 - UZUN * 7 + i * 14 + 7, 70), "", Color.WHITE, Yazi.BUYUK)
		y.hiza = Yazi.Hiza.ORTA
		_yazi_ad.append(y)
	if get_parent() is DokunKatman and get_parent().kur(self, _tus_takimi()):      # dokunmatik: ekran klavyesi, liste yerine
		get_parent().basildi.connect(_tus)
		_goster()
		return
	# en iyiler listesi (yeni kaydın girdiği yer boş görünür)
	var l: Array = Skor.liste(mod)
	var sira := l.size()
	for i in l.size():
		if puan > int(l[i].puan):
			sira = i
			break
	var satirlar: Array = l.duplicate()
	satirlar.insert(sira, {"ad": "", "puan": puan, "bolum": bolum, "yeni": true})
	satirlar = satirlar.slice(0, Skor.SINIR)
	for i in satirlar.size():
		var k: Dictionary = satirlar[i]
		var y := 110.0 + i * 11.0
		var renk := Color("ffe060") if k.get("yeni", false) else Color("a8a0c0")
		var sat := SkorSatiri.new()
		sat.position = Vector2(0, y)
		add_child(sat)
		sat.kur(i + 1, str(k.ad), int(k.puan), int(k.bolum), renk)
		_liste_yazi.append([sat, k.get("yeni", false), i])
	_ipucu = _yazi(Vector2(213, 226), "YUKARI/AŞAĞI: HARF   SAĞ: SONRAKİ   SOL: SİL   START: TAMAM", Color("8a80a0"))
	_ipucu.hiza = Yazi.Hiza.ORTA
	_goster()


func _tus_takimi() -> Array:
	var l: Array = []
	for i in HARFLER.length():
		l.append([Rect2(16 + (i % 11) * 36, 94 + (i / 11) * 27, 33, 24), "BOŞ" if HARFLER[i] == " " else HARFLER[i], HARFLER[i], false])
	var son: Rect2 = l[-1][0]
	l.append([Rect2(son.end.x + 3, son.position.y, 409 - son.end.x - 3, 24), "SİL", "sil", false])
	l.append([Rect2(148, 205, 130, 28), "TAMAM", "tamam", true])
	return l


func _tus(d: String) -> void:
	if _bitti:
		return
	match d:
		"sil":
			_sil()
		"tamam":
			_tamam()
		_:
			_harf = HARFLER.find(d)
			_harf_yaz()
			_imlec = mini(_imlec + 1, UZUN - 1)
			_harf_esle()
	_goster()


func _yazi(p: Vector2, t: String, c: Color, boy := Yazi.KUCUK) -> Yazi:
	var y := Yazi.new()
	y.position = p
	y.text = t
	y.color = c
	y.boyut = boy
	add_child(y)
	return y


func _harf_esle() -> void:
	var ch := ad[_imlec] if _imlec < ad.length() else "A"
	_harf = maxi(0, HARFLER.find(ch))


func _harf_yaz() -> void:
	var ch := HARFLER[_harf]
	while ad.length() <= _imlec:
		ad += " "
	ad = ad.substr(0, _imlec) + ch + ad.substr(_imlec + 1)


func _goster() -> void:
	for i in UZUN:
		var ch := ad[i] if i < ad.length() else ""
		if ch == " ":
			ch = ""
		var y: Yazi = _yazi_ad[i]
		if i == _imlec:
			y.text = ch if ch != "" or Erisim.bit(_t, 3) == 0 else "_"
			if ch == "":
				y.text = "_" if Erisim.bit(_t, 3) == 0 else ""
			y.color = Color("ffe060")
		else:
			y.text = ch if ch != "" else "."
			y.color = Color.WHITE if ch != "" else Color(0.4, 0.36, 0.5)
	for l in _liste_yazi:
		if l[1]:
			var a: SkorSatiri = l[0]
			a.ad_yaz(ad.strip_edges())
			a.visible = Erisim.bit(_t, 4) == 0 or _bitti


func _unhandled_input(e: InputEvent) -> void:
	if _bitti or not (e is InputEventKey) or not e.pressed:
		return
	var k := e as InputEventKey
	if k.keycode == KEY_BACKSPACE:
		_sil()
	elif k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
		_tamam()
	elif k.unicode > 0:
		var ch := String.chr(k.unicode).to_upper()
		var i := HARFLER.find(ch)
		if i >= 0:
			_harf = i
			_harf_yaz()
			_imlec = mini(_imlec + 1, UZUN - 1)
			_harf_esle()
			Ses.play("menu")
	else:
		return
	get_viewport().set_input_as_handled()
	_goster()


func _sil() -> void:
	if _imlec < ad.length() and ad[_imlec] != " ":
		ad = ad.substr(0, _imlec) + " " + ad.substr(_imlec + 1)
	elif _imlec > 0:
		_imlec -= 1
		ad = ad.substr(0, _imlec) + " " + ad.substr(_imlec + 1)
	ad = ad.rstrip(" ")
	_harf_esle()
	Ses.play("menu")


func _tamam() -> void:
	if _bitti:
		return
	_bitti = true
	Ses.play("checkpoint")
	_goster()
	await get_tree().create_timer(0.8).timeout
	bitti.emit(ad.strip_edges())


func _physics_process(_delta: float) -> void:
	_t += 1
	if _bitti:
		return
	var inp: int = input_source.call() if input_source.is_valid() else 0
	var bas := inp & ~_onceki
	_onceki = inp
	if _t < 20:
		_goster()
		return
	# basılı tutunca harfler akar
	var dikey := inp & (Girdi.YUKARI | Girdi.ASAGI)
	if dikey:
		_tekrar += 1
		if _tekrar > 18 and _tekrar % 4 == 0:
			bas |= dikey
	else:
		_tekrar = 0
	if bas & Girdi.YUKARI:
		_harf = wrapi(_harf + 1, 0, HARFLER.length())
		_harf_yaz()
		Ses.play("menu")
	elif bas & Girdi.ASAGI:
		_harf = wrapi(_harf - 1, 0, HARFLER.length())
		_harf_yaz()
		Ses.play("menu")
	if bas & (Girdi.SAG | Girdi.ZIPLA):
		if _imlec >= ad.length():
			_harf_yaz()
		_imlec = mini(_imlec + 1, UZUN - 1)
		_harf_esle()
		Ses.play("menu")
	elif bas & (Girdi.SOL | Girdi.ATES):
		_sil()
	if bas & Girdi.START:
		_tamam()
	_goster()
