## Electric floor (v2.0, level 10 "X"): plates set into the floor, starting
## at the marker and running right. Their lamps blink and they crackle, then
## lightning arcs over them for a second - be off them (or in the air).
## Can't be destroyed. attrs: width in tiles (1-15, 0 = 4) + 16 x phase.
extends Enemy

const KAPALI := 120
const UYAR := 48
const ACIK := 66

var t := 0
var evre := 0
var genis := 4
var parcalar: Array = []


func init() -> void:
	hp = 0xff
	bullets_pass = true
	no_player_hit = true
	snap_to_ground(0)
	pos.y = floorf((pos.y + 15.0) / 16.0) * 16.0
	pos.x = floorf(pos.x / 16.0) * 16.0
	genis = attrs & 15
	if genis == 0:
		genis = 4
	t = 40 + (attrs >> 4) * 36
	for i in genis:
		var s := Sprites.make_sprite()
		s.position = Vector2(i * 16, 0)
		add_child(s)
		parcalar.append(s)


func _check_offscreen() -> void:
	if screen().x + genis * 16 < -40:
		remove()


func routine_step() -> void:
	t -= 1
	match evre:
		0:
			if t <= 0 and screen().x < Level.VIEW.x:
				evre = 1
				t = UYAR
				level.sound("charge")
		1:
			if t <= 0:
				evre = 2
				t = ACIK
				level.sound("fire_3")
		2:
			if t % 14 == 0:
				level.sound("hit")
			if t <= 0:
				evre = 0
				t = level.ates_arasi(KAPALI)


func touches_player(p) -> bool:
	if evre != 2 or ACIK - t < 3:
		return false
	var r := Rect2(pos.x + 2, pos.y - 20, genis * 16 - 4, 22)
	return r.intersects(AraPatron.oyuncu_kutusu(p))


func cause_name() -> String:
	return "elektrik_zemin"


var _isik: PointLight2D      # v3.0 HD-2D: the arcs light up the floor


func draw_sprite() -> void:
	sprite.visible = false
	if _isik == null and HDIsik.hd():
		_isik = HDIsik.isik_ekle(self, Color(0.55, 0.75, 1.0), 0.6 + genis * 0.25, 0.0, Vector2(genis * 8, -8))
	if _isik:
		_isik.energy = (1.1 + 0.5 * randf()) if evre == 2 else (0.2 if evre == 1 and (t >> 2) & 1 == 0 else 0.0)
		if evre == 2 and level.frame % 4 == 0:
			Parcacik.kivilcim(pos + Vector2(randf() * genis * 16, -4), Vector2.UP, 2, Color(0.7, 0.85, 1.0))
	for i in parcalar.size():
		var s: Sprite2D = parcalar[i]
		if evre == 2:
			Sprites.show(s, "elektrik_%d" % (((level.frame >> 1) + i * 3) & 3), i & 1 == 1)
			s.modulate = Color.WHITE
		elif evre == 1 and (t >> 2) & 1 == 0:
			Sprites.show(s, "elektrik_%d" % ((i + (t >> 3)) & 3))
			s.modulate = Color(1, 1, 1, 0.35)
		else:
			Sprites.show(s, "elektrik_kapali")
			s.modulate = Color.WHITE
