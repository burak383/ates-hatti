## Kayan platform: 3 hücre genişliğinde, `attrs` hücre (0 = 6) sağa gidip
## döner, uçlarda biraz bekler.
extends HareketliZemin

const HIZ := 0.75
const BEKLE := 40

var _sol := 0.0
var _sag := 0.0
var _yon := 1.0
var _bekle := 30


func kur_mekanik() -> void:
	var n := attrs if attrs > 0 else 6
	_sol = position.x
	_sag = position.x + n * 16.0
	var s := Sprite2D.new()
	s.texture = load("res://assets/v36/mekanik/asansor.png")
	s.centered = false
	add_child(s)


func _gidis() -> float:
	return _sag - _sol


func adim() -> void:
	if _bekle > 0:
		_bekle -= 1
		if _bekle == 0:
			ses("lift")
		return
	position.x += HIZ * _yon
	if position.x >= _sag:
		position.x = _sag
		_yon = -1.0
		_bekle = BEKLE
		ses("lift_stop")
	elif position.x <= _sol:
		position.x = _sol
		_yon = 1.0
		_bekle = BEKLE
		ses("lift_stop")
