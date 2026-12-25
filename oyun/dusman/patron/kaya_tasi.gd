## Ara patron Kaya'nın fırlattığı yeşil balçık topu: dümdüz uçar.
## `velocity` (px/s) doğurulunca verilir.
extends Dusman

var _spr: Sprite2D
var _t := 0


func kur() -> void:
	can.zirhli = true
	kutular(0, Rect2(-9, -5, 18, 10), Rect2(-9, -5, 18, 10))
	hedef_kutu.monitorable = false
	govde_kutu.set_meta("sebep", "kaya_tasi")
	_spr = Sprite2D.new()
	_spr.texture = preload("res://assets/hd/dekor/tas.png")
	_spr.scale = Vector2.ONE * 26.0 / _spr.texture.get_width()
	add_child(_spr)


func davran(delta: float) -> void:
	_t += 1
	position += velocity * delta
	_spr.flip_h = velocity.x < 0
	_spr.rotation += signf(velocity.x) * delta * 9.0      # taş yuvarlanarak uçar
	if dunya.fizik.kati_mi(floori(global_position.x) >> 4, floori(global_position.y) >> 4) or _t > 400:
		dunya.patlama(global_position)
		queue_free()
