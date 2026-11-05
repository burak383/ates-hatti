## v5 motoru: patlama kareleri (eski oyunun dikenli / yuvarlak patlaması),
## HD-2D'de ışık parlaması ve kor; `kucuk`: merminin çarptığı yerdeki kıvılcım.
class_name Patlama
extends Node2D

const DIKENLI := [0x02, 0x0f, 0x10, 0x11]
const YUVARLAK := [0x12, 0x13, 0x14]

var buyuk := false
var kucuk := false
var _sprite: Sprite2D
var _t := 0


func _ready() -> void:
	_sprite = Sprites.make_sprite()
	add_child(_sprite)
	if kucuk:
		return
	HDIsik.parla(global_position, Color(1.0, 0.62, 0.28), 2.4 if buyuk else 1.4, 24 if buyuk else 14,
		1.7 if buyuk else 1.2)
	Parcacik.kor(global_position, 12 if buyuk else 5)
	if HDIsik.hd():
		Parcacik.kivilcim(global_position + Vector2(0, -6), Vector2.UP, 7, Color(1.0, 0.85, 0.5))
		Parcacik.duman(global_position + Vector2(0, -6), 1)


func _physics_process(_delta: float) -> void:
	_t += 1
	if kucuk:
		if _t > 6:
			queue_free()
		else:
			Sprites.show(_sprite, "e_04_2")
		return
	var dizi: Array = YUVARLAK if buyuk else DIKENLI
	var i := _t / 5
	if i >= dizi.size():
		queue_free()
		return
	Sprites.show(_sprite, Sprites.enemy_key(dizi[i], 2))
