## Weather over a level (v2.0, header line "hava: kar" or "hava: kar 0:120"):
## snow falling and swaying, sand blown sideways, leaves drifting, sparks
## rising. Drawn over the level (under the HUD); the flakes move with the
## camera a little so they feel like they are in the scene. Only between
## the given columns (fading in and out at the ends); several ranges can be
## given: "hava: kar 0:100 172:260".
class_name Hava
extends CanvasLayer

var level
var tur := "kar"
var araliklar: Array = []      # [x0, x1] in pixels; empty = everywhere
var parca: Array = []           # [x, y, vx, vy, phase, size, colour index]
var rng := RandomNumberGenerator.new()
var cizim: Node2D
var _onceki_cam := Vector2.ZERO

const RENK := {
	"kar": [Color(1, 1, 1, 0.9), Color(0.85, 0.92, 1.0, 0.75), Color(0.7, 0.8, 0.95, 0.6)],
	"kum": [Color(0.95, 0.78, 0.5, 0.7), Color(0.85, 0.62, 0.36, 0.55), Color(1.0, 0.9, 0.7, 0.45)],
	"yaprak": [Color(0.42, 0.62, 0.25, 0.85), Color(0.6, 0.55, 0.2, 0.8), Color(0.3, 0.45, 0.2, 0.8)],
	"kivilcim": [Color(1.0, 0.9, 0.5, 0.95), Color(1.0, 0.55, 0.25, 0.85), Color(0.6, 0.85, 1.0, 0.8)],
}


func kur(lv, tanim: String) -> void:
	level = lv
	var p := tanim.split(" ", false)
	tur = p[0] if p.size() > 0 else "kar"
	for k in range(1, p.size()):
		if p[k].contains(":"):
			araliklar.append([float(p[k].get_slice(":", 0)) * 16.0, float(p[k].get_slice(":", 1)) * 16.0])
	rng.seed = 11
	var n: int = {"kar": 90, "kum": 70, "yaprak": 26, "kivilcim": 40}.get(tur, 60)
	for i in n:
		parca.append(_yeni(true))
	layer = 4
	cizim = Cizim.new()
	cizim.hava = self
	add_child(cizim)


func _yeni(her_yer: bool) -> Array:
	var x := rng.randf_range(-20, Level.VIEW.x + 20)
	var y := rng.randf_range(-20, Level.VIEW.y) if her_yer else -8.0
	match tur:
		"kum":
			if not her_yer:
				x = Level.VIEW.x + 10
				y = rng.randf_range(0, Level.VIEW.y)
			return [x, y, -rng.randf_range(2.0, 4.5), rng.randf_range(-0.2, 0.3), rng.randf() * TAU, 1, rng.randi_range(0, 2)]
		"yaprak":
			return [x, y, rng.randf_range(-0.6, -0.1), rng.randf_range(0.3, 0.7), rng.randf() * TAU, 2, rng.randi_range(0, 2)]
		"kivilcim":
			if not her_yer:
				y = Level.VIEW.y + 6
			return [x, y, rng.randf_range(-0.3, 0.3), -rng.randf_range(0.4, 1.2), rng.randf() * TAU, 1, rng.randi_range(0, 2)]
	return [x, y, rng.randf_range(-0.5, -0.1), rng.randf_range(0.5, 1.3), rng.randf() * TAU,
		2 if rng.randf() < 0.3 else 1, rng.randi_range(0, 2)]


## How much of the weather shows (fades over 6 tiles at the ends).
func guc() -> float:
	if level == null:
		return 0.0
	if araliklar.is_empty():
		return 1.0
	var x: float = level.cam.x + Level.VIEW.x / 2.0
	var g := 0.0
	for r in araliklar:
		g = maxf(g, clampf(minf(x - r[0], r[1] - x) / 96.0, 0.0, 1.0))
	return g


func _process(_delta: float) -> void:
	if level == null or not is_instance_valid(level):
		return
	var cam: Vector2 = level.cam
	var d := (cam - _onceki_cam) * 0.6
	_onceki_cam = cam
	if d.length() > 40:
		d = Vector2.ZERO
	for i in parca.size():
		var p: Array = parca[i]
		p[4] += 0.05
		p[0] += p[2] + sin(p[4]) * (0.35 if tur == "kar" or tur == "yaprak" else 0.0) - d.x
		p[1] += p[3] - d.y
		var cik: bool = p[1] > Level.VIEW.y + 8 or p[1] < -24 or p[0] < -24 or p[0] > Level.VIEW.x + 24
		if cik:
			parca[i] = _yeni(false)
			if tur == "kar" or tur == "yaprak":
				parca[i][0] = rng.randf_range(-20, Level.VIEW.x + 40)
	cizim.queue_redraw()


class Cizim extends Node2D:
	var hava: Hava

	func _draw() -> void:
		var a := hava.guc()
		if a <= 0.0:
			return
		var renk: Array = Hava.RENK.get(hava.tur, Hava.RENK.kar)
		# v3.0 HD-2D: soft round flakes, streaks and leaves at screen resolution
		if HDIsik.hd() and Ekran.ic > 1:
			for p in hava.parca:
				var c: Color = renk[p[6]]
				c.a *= a
				var s: float = float(p[5])
				var q := Vector2(p[0], p[1])
				match hava.tur:
					"kum":
						draw_line(q, q + Vector2(3.5, 0.4), c, 0.6)
					"yaprak":
						var d := Vector2.from_angle(p[4]) * 1.3
						draw_line(q - d, q + d, c, 1.1)
					"kivilcim":
						var c2 := c
						c2.a *= 0.35
						draw_circle(q, s * 0.9, c2)
						draw_circle(q, s * 0.35, c)
					_:
						draw_circle(q, s * 0.55, c)
			return
		for p in hava.parca:
			var c: Color = renk[p[6]]
			c.a *= a
			var s: int = p[5]
			if hava.tur == "kum":
				draw_rect(Rect2(floorf(p[0]), floorf(p[1]), 3, 1), c)
			elif hava.tur == "yaprak":
				draw_rect(Rect2(floorf(p[0]), floorf(p[1]), 2, 1 + int(sin(p[4]) > 0)), c)
			else:
				draw_rect(Rect2(floorf(p[0]), floorf(p[1]), s, s), c)
