## Topçu patronların mermisi: yay çizer, düştüğü yerde patlar; patlama bir
## an yakar. `velocity` (px/s) doğurulunca verilir.
extends Dusman

const G := 504.0

var _t := 0
var _parlak: Sprite2D
var _patlama := -1


func kur() -> void:
	can.zirhli = true
	kutular(0, Rect2(-5, -5, 10, 10), Rect2(-5, -5, 10, 10))
	hedef_kutu.monitorable = false
	govde_kutu.set_meta("sebep", "top_mermisi")
	sprite.scale = Vector2(2, 2)
	_parlak = Parlak.sprite()
	add_child(_parlak)
	ekrandan_cikinca_git = false


func davran(delta: float) -> void:
	_t += 1
	if _patlama >= 0:
		_patlama += 1
		if _patlama == 10:
			govde_kutu.monitorable = false
		var i := _patlama / 5
		if i >= Patlama.YUVARLAK.size():
			queue_free()
			return
		_parlak.visible = false
		sprite.scale = Vector2.ONE
		kod = Patlama.YUVARLAK[i] if Ayar.evren != 64 else 0      # HD: boyalı patlama başta bir kez doğar
		kod_attr = 2
		return
	velocity.y += G * delta
	position += velocity * delta
	if dunya.bolum_no==19 and is_instance_valid(dunya.patron) and dunya.patron.has_method("plaka_tutar") and dunya.patron.plaka_tutar(global_position):
		queue_free()
		return
	if velocity.y > 0 and dunya.fizik.kod_px(global_position - Vector2(0, 2)) != 0:
		_patlama = 0
		if Ayar.evren == 64:
			dunya.patlama(global_position + Vector2(0, -6))
		Kutular.boyutla(govde_kutu, Rect2(-12, -20, 24, 22))
		dunya.salla(4 / 60.0)
		dunya.ses("explosion")
		HDIsik.parla(global_position, Color(1.0, 0.62, 0.28), 2.0, 18, 1.4)
		return
	if global_position.y - dunya.cam.y > Dunya.VIEW.y + 16:
		queue_free()
		return
	if Parlak.ac():
		kod = 0
		Parlak.goster(_parlak, "tank_mermi")
		_parlak.scale = Vector2.ONE * (1.0 + 0.1 * sin(_t * 0.7))
	else:
		kod = 0x31
		kod_attr = (_t >> 2) & 3
