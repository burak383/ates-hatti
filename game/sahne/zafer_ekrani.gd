## Level clear screen (v2.0): the soldier, then the level's numbers counted
## up one by one, a grade stamped on (S / A / B / C) and the rank from the
## total score so far.
##
## v5.4 grade: out of 100 - damage taken (35, -10 a hit; "HASARSIZ!" for
## none), enemies destroyed of those that came (25), time against the
## level's target time (20: full at or under it, none at twice it) and
## accuracy (20). S 85+, A 65+, B 45+. The grade gives bonus points and the
## best grade of each level is kept (shown in the level list).
## Jump / fire / START: count faster, then on. Emits `bitti`.
class_name ZaferEkrani
extends Node2D

signal bitti

const RUTBE := [[0, "ER"], [15000, "ONBAŞI"], [40000, "ÇAVUŞ"], [75000, "ASTSUBAY"], [120000, "TEĞMEN"],
	[170000, "ÜSTEĞMEN"], [230000, "YÜZBAŞI"], [300000, "BİNBAŞI"], [380000, "YARBAY"],
	[470000, "ALBAY"], [570000, "GENERAL"]]

var input_source: Callable
var bolum := 1
var ist := {}             # puan, sure (frames), olum, oldurulen, atis, isabet
var toplam := 0           # total score so far
var karakter := 1
var _t := 0
var _onceki := 0
var _bitti := false
var _satir := 0
var _sayac := 0.0
var _satirlar: Array = []     # [label Yazi, value Yazi, target, format]
var derece: Yazi
var hedef_yazi: Yazi
var hasarsiz: Yazi
var derece_kare := -1
var rutbe: Yazi
var asker: Sprite2D
var serit: Node2D


const BONUS := {"S": 10000, "A": 5000, "B": 2000, "C": 0}


static func isabet_yuzde(ist_: Dictionary) -> float:
	if int(ist_.get("atis", 0)) <= 0:
		return 0.0
	return 100.0 * int(ist_.get("isabet", 0)) / int(ist_.atis)


static func oran_yuzde(ist_: Dictionary) -> float:
	var dogan := int(ist_.get("dogan", 0))
	if dogan <= 0:
		return 100.0
	return minf(100.0, 100.0 * int(ist_.get("oldurulen", 0)) / dogan)


static func puan_hesap(ist_: Dictionary) -> float:
	var hasar := int(ist_.get("vurulma", ist_.get("olum", 0)))
	var p := maxf(0.0, 35.0 - hasar * 10.0)
	p += 25.0 * oran_yuzde(ist_) / 100.0
	var hedef := maxi(1, int(ist_.get("hedef", 10800)))
	var sure := int(ist_.get("sure", 0))
	p += 20.0 * clampf(2.0 - float(sure) / hedef, 0.0, 1.0)
	p += minf(20.0, isabet_yuzde(ist_) * 0.3)
	return p


static func derece_hesap(ist_: Dictionary) -> String:
	var p := puan_hesap(ist_)
	if p >= 85:
		return "S"
	if p >= 65:
		return "A"
	if p >= 45:
		return "B"
	return "C"


static func rutbe_adi(puan: int) -> String:
	var ad := "ER"
	for r in RUTBE:
		if puan >= r[0]:
			ad = r[1]
	return ad


func _ready() -> void:
	serit = Seritler.new()
	add_child(serit)
	var baslik := _yazi(Vector2(213, 14), "BÖLÜM %d TAMAMLANDI" % bolum, Color("ffc868"), Yazi.BUYUK)
	baslik.hiza = Yazi.Hiza.ORTA
	var alt := _yazi(Vector2(213, 40), Hikaye.bolum_adi(bolum), Color("c8c0e0"))
	alt.hiza = Yazi.Hiza.ORTA
	asker = Sprites.make_sprite()
	asker.position = Vector2(84, 150)
	asker.scale = Vector2(3, 3)
	add_child(asker)
	var on: String = Ayar.KARAKTER_ONEK[clampi(karakter, 0, Ayar.KARAKTER_ONEK.size() - 1)]
	if on == "pg":
		# v5.41: seçili görünüm (1. oyuncu)
		on = Gorunum.onek(1)
		asker.material = Gorunum.malzeme(1)
	Sprites.show(asker, "%s_dur" % on if on in ["o7", "km"] else "%s_02_0" % on)
	preload("res://game/sahne/vitrin13.gd").goster(asker,Gorunum.secili(1),8)
	var sure: int = int(ist.get("sure", 0)) / 60
	var isabet := 0
	if int(ist.get("atis", 0)) > 0:
		isabet = roundi(100.0 * int(ist.get("isabet", 0)) / int(ist.atis))
	var harf := derece_hesap(ist)
	var veri := [["PUAN", int(ist.get("puan", 0)), "%d"], ["SÜRE", sure, "sure"],
		["HASAR", int(ist.get("vurulma", ist.get("olum", 0))), "%d"],
		["DÜŞMAN", roundi(oran_yuzde(ist)), "%d%%"],
		["İSABET", isabet, "%d%%"], ["DERECE BONUSU", BONUS[harf], "+%d"]]
	for i in veri.size():
		var y := 66.0 + i * 16.0
		var e := _yazi(Vector2(170, y), veri[i][0], Color("c8c0e0"))
		var v := _yazi(Vector2(330, y), "", Color("ffffff"))
		v.hiza = Yazi.Hiza.SAG
		e.visible = false
		_satirlar.append([e, v, veri[i][1], veri[i][2]])
	derece = _yazi(Vector2(380, 104), harf, Color({"S": "ffd66e", "A": "9fd27a", "B": "8ab4ff", "C": "c8c0e0"}[harf]), Yazi.BUYUK)
	hedef_yazi = _yazi(Vector2(334, 82), "/ %d:%02d" % [int(ist.get("hedef", 0)) / 3600, (int(ist.get("hedef", 0)) / 60) % 60],
		Color("8a80a0"))
	hedef_yazi.visible = false
	hasarsiz = _yazi(Vector2(372, 140), "HASARSIZ!", Color("ff8a5a"))
	hasarsiz.hiza = Yazi.Hiza.ORTA
	hasarsiz.visible = false
	derece.hiza = Yazi.Hiza.ORTA
	derece.visible = false
	rutbe = _yazi(Vector2(213, 190), "", Color("9fd27a"))
	rutbe.hiza = Yazi.Hiza.ORTA
	Ses.song("bolum_sonu", false)


func _yazi(p: Vector2, t: String, c: Color, b := Yazi.KUCUK) -> Yazi:
	var y := Yazi.new()
	y.position = p
	y.text = t
	y.color = c
	y.boyut = b
	add_child(y)
	return y


func _yaz(i: int, deger: float) -> void:
	var s: Array = _satirlar[i]
	if s[3] == "sure":
		var d := int(deger)
		s[1].text = "%d:%02d" % [d / 60, d % 60]
	else:
		s[1].text = s[3] % int(deger)


func _physics_process(_delta: float) -> void:
	if _bitti:
		return
	_t += 1
	serit.queue_redraw()
	asker.position.y = 150.0 + sin(_t * 0.05) * 1.5
	var inp: int = input_source.call() if input_source.is_valid() else 0
	var basildi := inp & ~_onceki
	_onceki = inp
	var hizli := (inp & (Girdi.ZIPLA | Girdi.ATES | Girdi.START)) != 0
	if _t < 40:
		return
	if _satir < _satirlar.size():
		var s: Array = _satirlar[_satir]
		s[0].visible = true
		if _satir == 1:
			hedef_yazi.visible = true
		var hedef_ := float(s[2])
		_sayac = minf(hedef_, _sayac + maxf(1.0, hedef_ / (8.0 if hizli else 40.0)))
		_yaz(_satir, _sayac)
		if Engine.get_physics_frames() % 4 == 0:
			Ses.play("menu")
		if _sayac >= hedef_:
			_satir += 1
			_sayac = 0.0
			Ses.play("enemy_down")
		return
	if derece_kare < 0:
		derece_kare = _t
		derece.visible = true
		hasarsiz.visible = int(ist.get("vurulma", 1)) == 0
		Ses.play("big_explosion")
		rutbe.text = "TOPLAM PUAN %d   ·   RÜTBE: %s" % [toplam, rutbe_adi(toplam)]
	var k := _t - derece_kare
	derece.olcek = 4 if k < 6 else (3 if k < 10 else 2)
	derece.position = Vector2(380, 104) - Vector2(0, (derece.olcek - 2) * 8)
	if basildi & (Girdi.ZIPLA | Girdi.ATES | Girdi.START) and k > 20:
		_bitir()
	if k > 600:
		_bitir()


func _bitir() -> void:
	if _bitti:
		return
	_bitti = true
	bitti.emit()


## Moving diagonal stripes behind.
class Seritler extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, Level.VIEW), Color("140b1e"))
		var t := Engine.get_physics_frames() * 0.4
		for i in range(-4, 30):
			var x := fmod(i * 32.0 + t, 32.0 * 30) - 64.0
			draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 14, 0), Vector2(x + 14 - 120, 240),
				Vector2(x - 120, 240)]), Color(1, 0.6, 0.3, 0.05))
		draw_rect(Rect2(150, 62, 260, 104), Color(0.03, 0.02, 0.07, 0.75))
		draw_rect(Rect2(150, 62, 260, 104), Color(1.0, 0.68, 0.36, 0.7), false, 1.0)
