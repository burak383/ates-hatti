## v5 motoru: bir anlığına yükselip sönen yazı (puan, "+1 CAN", uyarılar).
class_name UcanYazi
extends Node2D

var _yazi: Yazi
var _t := 0.0


func kur(metin: String, renk: Color) -> void:
	_yazi = Yazi.new()
	_yazi.hiza = Yazi.Hiza.ORTA
	_yazi.text = metin
	_yazi.color = renk
	add_child(_yazi)
	z_index = 10


func _physics_process(delta: float) -> void:
	_t += delta
	position.y -= 18.0 * delta
	if _t > 0.6:
		modulate.a = maxf(0.0, 1.0 - (_t - 0.6) / 0.4)
	if _t > 1.0:
		queue_free()
