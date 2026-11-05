## Yere vuruşun şok dalgası: zemin boyunca koşar; üstünden zıpla.
## attrs: 0 sola, 1 sağa. `hiz` px/kare.
extends Dusman

var hiz := 2.0
var _t := 0


func kur() -> void:
	can.zirhli = true
	kutular(1, Rect2(-8, -9, 16, 9), Rect2(-8, -9, 16, 9))
	hedef_kutu.monitorable = false
	govde_kutu.set_meta("sebep", "shockwave")


func _ekran_disi() -> bool:
	var sx: float = global_position.x - dunya.cam.x
	return sx < -16 or sx > Dunya.VIEW.x + 16 or _t > 400


func davran(_delta: float) -> void:
	_t += 1
	var yon := 1.0 if attrs & 1 else -1.0
	global_position.x += hiz * yon
	if dunya.fizik.kati_mi(floori(global_position.x + yon * 8) >> 4, floori(global_position.y - 12) >> 4):
		queue_free()
		return
	anahtar = "sok_%d" % ((_t >> 2) & 1)
	kod_attr = 0x40 if attrs & 1 else 0
