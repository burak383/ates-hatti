## A gun on the boss tank's roof: turns toward the player and fires every few
## seconds; when destroyed its broken shell stays on the roof.
## attrs: which gun (0 front, 1 back) - only changes its timing.
extends PatronTemel

## barrel angle (degrees, 180 = left) of the 4 drawn frames: left,
## down-left, up-left, up
const ANGLES := [180.0, 205.0, 150.0, 115.0]

var boss = null
var broken := false
var aim := 1
# (temelde) var explosions_left := 0


func kur() -> void:
	_eski_kur()
	patron = true
	hp = 14
	puan = 2000
	box = Rect2(-9, -5, 18, 9)
	no_player_hit = true
	firing_delay = ilk_ates(80 + attrs * 90)   # the two guns take turns




func _pick_aim(d: Vector2) -> int:
	var ang := rad_to_deg(atan2(-d.y, d.x))
	if absf(ang) >= 165.0:
		return 0
	if ang < 0:
		return 1
	if ang >= 130.0:
		return 2
	return 3


func davran(_delta: float) -> void:
	if broken:
		if explosions_left > 0:
			delay -= 1
			if delay <= 0:
				dunya.patlama(pos + Vector2(randi_range(-6, 6), randi_range(-6, 2)))
				explosions_left -= 1
				delay = 6
		return
	var p = en_yakin_oyuncu()
	if p:
		aim = _pick_aim(op(p) - pos)
	firing_delay -= 1
	if firing_delay <= 0:
		var a := deg_to_rad(ANGLES[aim])
		var from := pos + Vector2(cos(a), -sin(a)) * 17.0
		if p:
			nisanla_ates(from, 1)
			dunya.yonlu_ses("turret",global_position.x)
		firing_delay = ates_arasi(200)


func vur(miktar: int, b = null) -> bool:
	if broken:
		return false
	return super.vur(miktar, b)


func on_destroyed() -> void:
	broken = true
	bullets_pass = true
	no_player_hit = true
	explosions_left = 4
	delay = 1
	dunya.ses("explosion")


func _ciz_patron() -> void:
	Sprites.show(sprite, "boss_gun_x" if broken else "boss_gun_%d" % aim)
