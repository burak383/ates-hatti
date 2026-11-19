## World map between levels (v2.0): the way so far drawn on the tactical
## map (assets/hikaye/harita.png), then the line to the next target grows
## dot by dot with a marker running along it; the target blinks and the
## mission is written under the map. Jump / fire / START: on (after a
## moment). Emits `bitti`.
class_name HaritaEkrani
extends Node2D

signal bitti

## places of the levels on the map (araclar/grafik/hikaye_harita.py)
const YER := {1: Vector2(196, 96), 2: Vector2(140, 122), 3: Vector2(82, 160), 4: Vector2(232, 150),
	5: Vector2(170, 34), 6: Vector2(300, 204), 7: Vector2(338, 126), 8: Vector2(370, 140),
	9: Vector2(366, 96), 10: Vector2(392, 24), 11: Vector2(196, 96),
	# v3.5, 2. aşama: the invasion spreads over the land, then up into orbit
	# (v5.3: the river level came in as 8, so the rest moved up by one)
	12: Vector2(228, 112), 13: Vector2(118, 138), 14: Vector2(128, 152), 15: Vector2(64, 188),
	16: Vector2(252, 58), 17: Vector2(330, 176), 18: Vector2(378, 206), 19: Vector2(300, 214),
	20: Vector2(398, 30), 21: Vector2(380, 18)}
const UZAT := 70          # frames the new line takes to grow

var input_source: Callable
var hedef := 1            # the level about to be played
var _t := 0
var _onceki := 0
var _bitti := false
var ad: Yazi
var gorev: Yazi
var ust: Yazi
var cizim: Node2D


func _ready() -> void:
	var s := Sprite2D.new()
	s.centered = false
	s.texture = load("res://assets/hikaye/harita.png")
	add_child(s)
	cizim = Cizim.new()
	cizim.ekran = self
	add_child(cizim)
	ust = _yazi(Vector2(8, 5), "TAKTİK HARİTA", Color("9fd27a"))
	ad = _yazi(Vector2(213, 200), "", Color("ffc868"))
	ad.boyut = Yazi.BUYUK
	ad.hiza = Yazi.Hiza.ORTA
	gorev = _yazi(Vector2(213, 222), "", Color("e8e0f4"))
	gorev.hiza = Yazi.Hiza.ORTA
	Ses.song("harita")


func _yazi(p: Vector2, t: String, c: Color) -> Yazi:
	var y := Yazi.new()
	y.position = p
	y.text = t
	y.color = c
	add_child(y)
	return y


## How far along the new line is (0..1).
func ilerleme() -> float:
	return clampf((_t - 20.0) / UZAT, 0.0, 1.0)


func _physics_process(_delta: float) -> void:
	if _bitti:
		return
	_t += 1
	cizim.queue_redraw()
	var u := ilerleme()
	if u >= 1.0:
		ad.text = "BÖLÜM %d · %s" % [hedef, Hikaye.bolum_adi(hedef)]
		var g := "GÖREV: " + Hikaye.gorev(hedef)
		var n := mini(g.length(), int((_t - 20 - UZAT) * 1.2))
		gorev.text = g.substr(0, n)
	if _t == 20 + UZAT:
		Ses.play("checkpoint")
	var inp: int = input_source.call() if input_source.is_valid() else 0
	var basildi := inp & ~_onceki
	_onceki = inp
	if basildi & (Girdi.START | Girdi.ZIPLA | Girdi.ATES):
		if u < 1.0:
			_t = 20 + UZAT
		elif _t > 30 + UZAT:
			_bitir()
	if _t > 20 + UZAT + 480:
		_bitir()


func _bitir() -> void:
	if _bitti:
		return
	_bitti = true
	bitti.emit()


class Cizim extends Node2D:
	var ekran: HaritaEkrani

	func _draw() -> void:
		var h := ekran.hedef
		var t := ekran._t
		# v3.5: each stage draws its own route (the 2nd starts at level 12)
		var bas := 12 if h > 11 else 1
		var son := h == 11 or h == 21
		# the way so far
		for n in range(bas, h - 1):
			_cizgi(YER[n], YER[n + 1], 1.0, Color("f2ead8"), false)
		# the new line, growing
		if h > bas:
			var renk := Color("ff5a4a") if son else Color("ffd66e")
			_cizgi(YER[h - 1], YER[h], ekran.ilerleme(), renk, true)
			if ekran.ilerleme() < 1.0:
				var p: Vector2 = YER[h - 1].lerp(YER[h], ekran.ilerleme())
				draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5)), Color("05030a"))
				draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), renk)
		# places done
		for n in range(bas, h):
			if n == 1 and h == 11:
				continue
			_isaret(YER[n], Color("8ad06a"), 2)
		# the target
		var hp: Vector2 = YER[h]
		if ekran.ilerleme() >= 1.0 or h == bas:
			var yanip := Erisim.bit(t, 3) == 0
			var c := Color("ff3a2a") if son else Color("ffd66e")
			_isaret(hp, c if yanip else Color("ffffff"), 3)
			var r := float((t * 2) % 40) / 2.0 + 4.0
			var cc := c
			cc.a = clampf(1.0 - (r - 4.0) / 20.0, 0.0, 1.0)
			draw_arc(hp, r, 0, TAU, 24, cc, 1.0)

	func _isaret(p: Vector2, c: Color, r: int) -> void:
		draw_rect(Rect2(p - Vector2(r + 1, r + 1), Vector2(r * 2 + 3, r * 2 + 3)), Color("05030a"))
		draw_rect(Rect2(p - Vector2(r, r), Vector2(r * 2 + 1, r * 2 + 1)), c)

	func _cizgi(a: Vector2, b: Vector2, u: float, c: Color, kesik: bool) -> void:
		var d := a.distance_to(b)
		var n := int(d * u)
		for i in n:
			if kesik and (i / 3) % 2 == 1:
				continue
			var p := a.lerp(b, i / d).floor()
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color("05030a"))
		for i in n:
			if kesik and (i / 3) % 2 == 1:
				continue
			var p := a.lerp(b, i / d).floor()
			draw_rect(Rect2(p, Vector2(1, 1)), c)
