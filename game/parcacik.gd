## v3.0 HD particles (only with GRAFİK: HD-2D): sparks, embers and smoke
## drawn at screen resolution - a spark is a thin streak a quarter of a game
## pixel wide at 4K, not a fat block. One node per level, in the playfield.
##   kivilcim(p, yon, n, renk): a burst of sparks (metal hit "tink",
##       ricochets, the train's wheels),
##   kor(p, n): glowing embers that rise from explosions and fire,
##   duman(p, n): soft smoke puffs.
class_name Parcacik
extends Node2D

static var aktif: Parcacik
const EN_FAZLA := 600

# each particle: [pos, vel, life, max life, colour, kind, size]
var _p := []


static func kivilcim(p: Vector2, yon: Vector2, n := 6, renk := Color(1.0, 0.9, 0.55)) -> void:
	if aktif == null or not is_instance_valid(aktif):
		return
	for i in n:
		var a := yon.angle() + randf_range(-1.1, 1.1) if yon != Vector2.ZERO else randf() * TAU
		var v := Vector2.from_angle(a) * randf_range(1.2, 3.4)
		aktif._ekle(p, v, randi_range(8, 18), renk, 0, randf_range(0.35, 0.7))


static func kor(p: Vector2, n := 8, renk := Color(1.0, 0.6, 0.2)) -> void:
	if aktif == null or not is_instance_valid(aktif):
		return
	for i in n:
		var v := Vector2(randf_range(-0.6, 0.6), randf_range(-1.6, -0.3))
		aktif._ekle(p + Vector2(randf_range(-6, 6), randf_range(-6, 6)), v, randi_range(30, 70), renk, 1,
			randf_range(0.4, 0.9))


static func duman(p: Vector2, n := 4, renk := Color(0.35, 0.33, 0.38, 0.55)) -> void:
	if aktif == null or not is_instance_valid(aktif):
		return
	for i in n:
		var v := Vector2(randf_range(-0.3, 0.3), randf_range(-0.6, -0.15))
		aktif._ekle(p + Vector2(randf_range(-5, 5), randf_range(-4, 4)), v, randi_range(40, 80), renk, 2,
			randf_range(4.0, 8.0))


class DumanKat extends Node2D:
	var ana

	func _draw() -> void:
		for q in ana._p:
			if q[5] == 2:
				var c: Color = q[4]
				var t: float = float(q[2]) / float(q[3])
				c.a *= t
				draw_circle(q[0], q[6], c)


func _ready() -> void:
	aktif = self
	z_index = 20
	material = HDIsik.toplama()
	var d := DumanKat.new()
	d.name = "Duman"
	d.ana = self
	add_child(d)


func _ekle(p: Vector2, v: Vector2, life: int, renk: Color, tur: int, boy: float) -> void:
	if _p.size() >= EN_FAZLA:
		_p.pop_front()
	_p.append([p, v, life, life, renk, tur, boy])


func _physics_process(_delta: float) -> void:
	var i := 0
	while i < _p.size():
		var q: Array = _p[i]
		q[2] -= 1
		if q[2] <= 0:
			_p.remove_at(i)
			continue
		q[0] += q[1]
		match q[5]:
			0:
				q[1] = q[1] * 0.9 + Vector2(0, 0.12)
			1:
				q[1].x += randf_range(-0.05, 0.05)
				q[1] *= 0.985
			2:
				q[1] *= 0.97
				q[6] += 0.08
		i += 1
	queue_redraw()


func _draw() -> void:
	var duman_var := false
	for q in _p:
		var t: float = float(q[2]) / float(q[3])
		var c: Color = q[4]
		match q[5]:
			0:
				c.a = t
				draw_line(q[0], q[0] - q[1] * 1.6, c, q[6])
			1:
				c.a = t * 0.9
				draw_circle(q[0], q[6] * (0.5 + 0.5 * t), c)
			2:
				duman_var = true
	if duman_var:
		# smoke is not additive: draw it through a normal-blend child
		$Duman.queue_redraw()
