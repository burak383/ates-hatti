## v5 motoru: bir anlığına yükselip sönen yazı (puan, "+1 CAN", uyarılar).
class_name UcanYazi
extends Node2D

var _yazi: Yazi
var _t := 0.0
var metin := ""
var yarim := 0.0


func tazele(yeni: String, renk: Color) -> void:
	metin = yeni
	yarim = float(Yazi.width_of(yeni)) / 2.0 + 3.0
	_yazi.text = yeni
	_yazi.color = renk
	_t = 0.0
	modulate.a = 1.0



func kur(metin: String, renk: Color) -> void:
	_yazi = Yazi.new()
	_yazi.hiza = Yazi.Hiza.ORTA
	tazele(metin, renk)
	add_child(_yazi)
	z_index = 10


func _physics_process(delta: float) -> void:
	_t += delta
	position.y -= 18.0 * delta
	if Dunya.aktif:      # göstergenin altına girmez
		position.y = maxf(position.y, Dunya.aktif.cam.y + 48.0)
	if _t > 1.0:
		modulate.a = maxf(0.0, 1.0 - (_t - 1.0) / 0.5)
	if _t >= 1.5:
		queue_free()
