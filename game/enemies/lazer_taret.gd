## Laser turret ("L" in level files, v1.7; art: "Laser Turret Pack" the
## player added). Stands on the ground facing the player. It waits, its
## muzzle glows (warning sound), then it fires a long red beam straight
## ahead across the screen for about half a second: lie down (hold down)
## under it, or jump it at the right moment. 8 hits destroy it.
extends Enemy

const BEKLE := 110        # frames between shots
const SARJ := 46          # warning before a shot
const ATES := 34          # the beam stays this long
const SOGU := 18          # cooling down after it
const NAMLU := Vector2(40, -37)   # muzzle, facing right (from the base centre)

var sola := true
var t := 0
var evre := 0             # 0 waiting, 1 charging, 2 firing, 3 cooling
var isin: Isin


class Isin:
	extends Node2D
	var uzunluk := 0.0
	var kalin := 0

	func _draw() -> void:
		if uzunluk <= 0 or Sprites.atlas == null:
			return
		var mouth = Sprites.index.get("lazer_agiz_%d" % kalin)
		var piece = Sprites.index.get("lazer_isin_%d" % kalin)
		if mouth == null or piece == null:
			return
		var x := 0.0
		var first := true
		while x < uzunluk:
			var o = mouth if first else piece
			var w := minf(16.0, uzunluk - x)
			draw_texture_rect_region(Sprites.atlas, Rect2(x, -8, w, 16), Rect2(o[0], o[1], w, 16))
			x += 16.0
			first = false


func init() -> void:
	hp = 8
	score = 1000
	box = Rect2(-24, -62, 48, 62)
	snap_to_ground(0)
	var p = closest_player()
	sola = p == null or p.pos.x < pos.x
	t = level.ilk_ates(60)
	isin = Isin.new()
	isin.position = Vector2(-NAMLU.x if sola else NAMLU.x, NAMLU.y)
	isin.scale.x = -1.0 if sola else 1.0
	add_child(isin)


func routine_step() -> void:
	t -= 1
	match evre:
		0:
			if t <= 0 and screen().x < Level.VIEW.x - 24:
				evre = 1
				t = SARJ
				level.sound("charge")
		1:
			if t <= 0:
				evre = 2
				t = ATES
				level.sound("fire_3")
				level.shake = 2
		2:
			_isin_vur()
			if t <= 0:
				evre = 3
				t = SOGU
		3:
			if t <= 0:
				evre = 0
				t = level.ates_arasi(BEKLE)


## The beam: from the muzzle to the edge of the screen or the first wall.
func _isin_boyu() -> float:
	var dir := -1.0 if sola else 1.0
	var from: Vector2 = pos + Vector2(dir * NAMLU.x, NAMLU.y)
	var edge: float = level.cam.x if sola else level.cam.x + Level.VIEW.x
	var n := 0.0
	while n < absf(edge - from.x):
		if level.is_wall(from.x + dir * n, from.y):
			break
		n += 8.0
	return n


func _isin_vur() -> void:
	var p = closest_player()
	if p == null or not p.alive() or ATES - t < 4:
		return
	var dir := -1.0 if sola else 1.0
	var from: Vector2 = pos + Vector2(dir * NAMLU.x, NAMLU.y)
	var n := _isin_boyu()
	var r := Rect2(from.x - (n if sola else 0.0), from.y - 9, n, 16)
	if r.intersects(AraPatron.oyuncu_kutusu(p)):
		p.kill("lazer_taret")


func cause_name() -> String:
	return "lazer_taret"


func on_destroyed() -> void:
	isin.uzunluk = 0
	isin.queue_redraw()
	circular_explosion = true
	level.spawn_explosion(pos + Vector2(0, -40), true)
	start_explosion()


func draw_sprite() -> void:
	if dying:
		super.draw_sprite()
		return
	var f := 0
	match evre:
		1: f = 1 if (t >> 2) & 1 else 0
		2: f = 2 if (t >> 1) & 1 else 3
		3: f = 4
	Sprites.show(sprite, "lazer_%d" % f, sola)
	var on := evre == 2
	isin.uzunluk = _isin_boyu() if on else 0.0
	isin.kalin = 1 if on and (t >> 1) & 1 else 0
	isin.queue_redraw()
