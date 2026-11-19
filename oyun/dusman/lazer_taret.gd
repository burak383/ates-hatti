## Lazer tareti: oyuncuya bakar; bekler, namlusu parlar (uyarı), sonra
## ekran boyunca uzun kırmızı bir ışın atar. Altından yatarak geçilir ya da
## doğru anda üstünden zıplanır. 8 isabet.
extends Dusman

const BEKLE := 110
const SARJ := 46
const ATES := 34
const SOGU := 18
const NAMLU := Vector2(40, -37)

var _sola := true
var _t := 0
var _evre := 0
var _isin: Isin
var _isin_alan: Area2D


class Isin:
	extends Node2D
	var uzunluk := 0.0
	var kalin := 0

	func _draw() -> void:
		if uzunluk <= 0 or Sprites.atlas == null:
			return
		var agiz = Sprites.index.get("lazer_agiz_%d" % kalin)
		var parca = Sprites.index.get("lazer_isin_%d" % kalin)
		if agiz == null or parca == null:
			return
		var x := 0.0
		var ilk := true
		while x < uzunluk:
			var o = agiz if ilk else parca
			var w := minf(16.0, uzunluk - x)
			draw_texture_rect_region(Sprites.atlas, Rect2(x, -8, w, 16), Rect2(o[0], o[1], w, 16))
			x += 16.0
			ilk = false


func kur() -> void:
	puan = 1000
	can.kur(8)
	kutular(0, Rect2(-24, -62, 48, 62), Rect2(-24, -62, 48, 62))
	govde_kutu.monitorable = false
	yere_otur(0)
	_sola = oyuncu_solda()
	_t = ilk_ates(60)
	_isin = Isin.new()
	_isin.position = Vector2(-NAMLU.x if _sola else NAMLU.x, NAMLU.y)
	_isin.scale.x = -1.0 if _sola else 1.0
	add_child(_isin)
	_isin_alan = tehlike(Rect2(0, -9, 1, 16), "lazer_taret")


func davran(_delta: float) -> void:
	_t -= 1
	match _evre:
		0:
			if _t <= 0 and global_position.x - dunya.cam.x < Dunya.VIEW.x - 24:
				_evre = 1
				_t = SARJ
				dunya.ses("charge")
		1:
			if _t <= 0:
				_evre = 2
				_t = ATES
				dunya.ses("fire_3")
				dunya.salla(0.05)
		2:
			if _t <= 0:
				_evre = 3
				_t = SOGU
		3:
			if _t <= 0:
				_evre = 0
				_t = ates_arasi(BEKLE)
	var f := 0
	match _evre:
		1: f = 1 if Erisim.bit(_t, 2) else 0
		2: f = 2 if Erisim.bit(_t, 1) else 3
		3: f = 4
	anahtar = "lazer_%d" % f
	kod_attr = 0x40 if _sola else 0
	var acik := _evre == 2
	var boy := _isin_boyu() if acik else 0.0
	_isin.uzunluk = boy
	_isin.kalin = 1 if acik and Erisim.bit(_t, 1) else 0
	_isin.queue_redraw()
	_isin_alan.monitorable = acik and ATES - _t >= 4
	if acik:
		var nx := -NAMLU.x if _sola else NAMLU.x
		Kutular.boyutla(_isin_alan, Rect2(nx - (boy if _sola else 0.0), NAMLU.y - 9, maxf(boy, 1.0), 16))


func _isin_boyu() -> float:
	var yon := -1.0 if _sola else 1.0
	var bas: Vector2 = global_position + Vector2(yon * NAMLU.x, NAMLU.y)
	var kenar: float = dunya.cam.x if _sola else dunya.cam.x + Dunya.VIEW.x
	var n := 0.0
	while n < absf(kenar - bas.x):
		if dunya.fizik.kati_mi(floori(bas.x + yon * n) >> 4, floori(bas.y) >> 4):
			break
		n += 8.0
	return n


func oldu() -> void:
	_isin.uzunluk = 0
	_isin.queue_redraw()
	_isin_alan.set_deferred("monitorable", false)
	dunya.patlama(global_position + Vector2(0, -40), true)
	patla(true)
