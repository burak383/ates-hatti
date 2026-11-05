## Örümcek robot: şaftın arka duvarında tırmanır, oyuncuyu biraz izler,
## arada durup çift atış yapar. Arkada olduğu için dokunmak zararsız.
extends Dusman

var _ev := Vector2()
var _t := 0
var _hedef_y := 0.0
var _duruyor := 0
var _bekle := 0


func kur() -> void:
	puan = 600
	can.kur(4)
	kutular(0, Rect2(-16, -16, 32, 32), Rect2(-16, -16, 32, 32))
	govde_kutu.monitorable = false
	_ev = global_position
	_hedef_y = _ev.y
	_t = randi() % 40
	_bekle = ilk_ates(90)
	sprite.z_index = -1


func _ekran_disi() -> bool:
	var s: Vector2 = global_position - dunya.cam
	return s.x < -40 or s.y > Dunya.VIEW.y + 120 or s.y < -160


func davran(_delta: float) -> void:
	_t += 1
	var o = en_yakin_oyuncu()
	if _duruyor > 0:
		_duruyor -= 1
		if _duruyor == 14 and o:
			for off in [-6.0, 6.0]:
				nisanla_ates(global_position + Vector2(off, 8), 1)
	else:
		if o and _t % 50 == 0:
			_hedef_y = clampf(hedef_noktasi(o).y - 40, _ev.y - 90, _ev.y + 60)
		global_position.y += clampf(_hedef_y - global_position.y, -0.7, 0.7)
		global_position.x = _ev.x + sin(_t * 0.05) * 6.0
		_bekle -= 1
		if _bekle <= 0 and o and absf(global_position.y - dunya.cam.y - Dunya.VIEW.y / 2) < 110:
			_duruyor = 30
			_bekle = ates_arasi(200)
	anahtar = "orumcek_%d" % (0 if _duruyor > 0 else (_t >> 3) % 5)


func oldu() -> void:
	patla(true)
