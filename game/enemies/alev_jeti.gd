## Fire jet (v2.0, level 6 "J"): a vent in the floor of the refinery. It
## smokes and sparks for a moment, then a column of fire roars up from it
## for about a second, then rests. Can't be destroyed; wait for it to stop
## (or dash through when it starts dying down). attrs: phase (x 24 frames).
extends Enemy

const DINLEN := 110
const UYAR := 42
const YAN := 64

var t := 0
var evre := 0             # 0 resting, 1 warning, 2 burning
var alev: Sprite2D


func init() -> void:
	hp = 0xff
	bullets_pass = true
	no_player_hit = false
	snap_to_ground(0)
	pos.y = floorf((pos.y + 15.0) / 16.0) * 16.0      # the floor's surface
	t = 30 + attrs * 24
	alev = Sprites.make_sprite()
	add_child(alev)
	alev.visible = false


func _check_offscreen() -> void:
	var s := screen()
	if s.x < -64:
		remove()


func routine_step() -> void:
	t -= 1
	match evre:
		0:
			if t <= 0 and screen().x < Level.VIEW.x - 8:
				evre = 1
				t = UYAR
				level.sound("gas")
		1:
			if t % 6 == 0:
				level.spawn_explosion(pos + Vector2(randf_range(-6, 6), -4 - randf() * 6))
			if t <= 0:
				evre = 2
				t = YAN
				level.sound("fire_4")
				level.shake = 2
		2:
			if t <= 0:
				evre = 0
				t = level.ates_arasi(DINLEN)


## The burning part: fully tall, shrinking in the last frames.
func _kutu() -> Rect2:
	var boy := 62.0 * clampf(t / 14.0, 0.0, 1.0) if t < 14 else 62.0
	return Rect2(-6, -boy, 12, boy)


func touches_player(p) -> bool:
	if evre != 2 or YAN - t < 4:
		return false
	var r := _kutu()
	r.position += pos
	return r.intersects(AraPatron.oyuncu_kutusu(p))


func cause_name() -> String:
	return "alev_jeti"


var _isik: PointLight2D      # v3.0 HD-2D: the flame lights the walls


func draw_sprite() -> void:
	Sprites.show(sprite, "jet_agiz")
	alev.visible = evre == 2
	if _isik == null and HDIsik.hd():
		_isik = HDIsik.isik_ekle(self, Color(1.0, 0.55, 0.2), 1.3, 0.0, Vector2(0, -30))
	if _isik:
		_isik.energy = (1.3 + 0.2 * sin(level.frame * 0.9)) if evre == 2 else (0.25 if evre == 1 else 0.0)
		if evre == 2 and level.frame % 3 == 0:
			Parcacik.kor(pos + Vector2(0, -40), 1)
	if evre == 2:
		Sprites.show(alev, "jet_alev_%d" % ((level.frame >> 2) & 3))
		var k := clampf(t / 14.0, 0.2, 1.0) if t < 14 else minf(1.0, (YAN - t) / 6.0 + 0.3)
		alev.scale = Vector2(1.0, k)
		alev.position = Vector2(0, -2)
