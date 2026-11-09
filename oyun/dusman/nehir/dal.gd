## v5.3 NEHİR GEÇİDİ: nehrin üstüne uzanan kalın bir dal; sarmaşıkları baş
## hizasına kadar sarkar. Tekne altından geçerken yere yatılır. Yok
## edilemez, mermiler sarmaşıkların arasından geçer.
extends Dusman

const GENIS := 72.0
var _resim: Sprite2D


func kur() -> void:
	can.zirhli = true
	puan = 0
	var g := NehirOrtak.guverte(dunya, global_position.y + 8.0)
	# kök: dalın sol ucu, güverte hizasında
	global_position.y = g
	_resim = NehirOrtak.resim("res://assets/v53/dal.png")
	_resim.centered = false
	_resim.position = Vector2(-4, -15.0 - 164.0)
	add_child(_resim)
	var a := tehlike(Rect2(4, -64, GENIS - 8.0, 50), "dal")
	a.monitorable = true
	anahtar = "-"


func davran(_delta: float) -> void:
	if global_position.x - dunya.cam.x < Dunya.VIEW.x - 30:
		NehirOrtak.ipucu(dunya, "dal", "SARMAŞIK: AŞAĞI BASIP YERE YAT")


func _ekran_disi() -> bool:
	return global_position.x + GENIS - dunya.cam.x < -8.0
