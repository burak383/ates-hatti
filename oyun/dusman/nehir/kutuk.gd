## v5.3 NEHİR GEÇİDİ: nehrin üstüne alçaktan devrilmiş ağaç gövdesi (ucundan
## görünür). Güverte hizasında durur; tekne altından geçerken üstünden
## zıplanır. Yok edilemez, mermiyi tutar.
extends Dusman

var _resim: Sprite2D


func kur() -> void:
	can.zirhli = true
	puan = 0
	var g := NehirOrtak.guverte(dunya, global_position.y + 8.0)
	global_position.y = g - 12.0
	kutular(0, Rect2(-10, -10, 20, 20), Rect2(-7, -4, 14, 16))
	govde_kutu.set_meta("sebep", "kutuk")
	_resim = NehirOrtak.resim("res://assets/v53/kutuk.png")
	_resim.position = Vector2(0, 0)
	add_child(_resim)
	anahtar = "-"


func davran(_delta: float) -> void:
	if global_position.x - dunya.cam.x < Dunya.VIEW.x - 40:
		NehirOrtak.ipucu(dunya, "kutuk", "KÜTÜK: ÜSTÜNDEN ZIPLA")


func _ekran_disi() -> bool:
	return global_position.x - dunya.cam.x < -24.0
