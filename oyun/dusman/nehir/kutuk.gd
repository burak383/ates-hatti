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


## HD: kütük ağaçların arasından inen iki sarmaşıkla asılıdır.
func _draw() -> void:
	if Ayar.evren != 64:
		return
	for yon: float in [-1.0, 1.0]:
		var ip := PackedVector2Array()
		for i in 25:
			ip.append(Vector2(yon * (9.0 + 5.0 * sin(i * 0.13)) + sin(i * 0.9 + yon) * 0.8, -i * 11.0))
		draw_polyline(ip, Color("1d2a1c"), 2.6, true)
		draw_polyline(ip, Color("4f7238"), 1.5, true)
		for i in range(1, 25, 2):
			var u := ip[i] + Vector2(yon * 2.4, 1.2)
			draw_colored_polygon(PackedVector2Array([ip[i], ip[i] + Vector2(yon * 1.8, -0.6), u, ip[i] + Vector2(yon * 0.5, 1.5)]), Color("6d9a48"))


func davran(_delta: float) -> void:
	if global_position.x - dunya.cam.x < Dunya.VIEW.x - 40:
		NehirOrtak.ipucu(dunya, "kutuk", "KÜTÜK: ÜSTÜNDEN ZIPLA")


func _ekran_disi() -> bool:
	return global_position.x - dunya.cam.x < -24.0
