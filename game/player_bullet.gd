## A player bullet: flies in one of 32 directions, explodes on walls and enemies.
class_name PlayerBullet
extends Node2D

# Muzzle table: [y offset, x offset, direction byte offset, sprite attr] by
# aim direction; second half is used on inclines (8-direction velocity tables)
const POS_DIR := [
	[-16, 2, 0x60, 0x02], [-13, 6, 0x70, 0x02], [-2, 8, 0x00, 0x02], [3, 8, 0x10, 0x02],
	[6, 8, 0x00, 0x02], [11, 8, 0x00, 0x02], [4, 0, 0x20, 0x02], [11, -8, 0x40, 0x42],
	[6, -8, 0x40, 0x42], [3, -8, 0x30, 0x42], [-2, -8, 0x40, 0x42], [-13, -6, 0x50, 0x42],
	[-16, -2, 0x60, 0x42]]
const POS_DIR_INCLINE := [
	[-16, 2, 0x18, 0x02], [-11, 6, 0x1c, 0x02], [-2, 8, 0x00, 0x02], [3, 8, 0x04, 0x02],
	[6, 8, 0x00, 0x02], [11, 8, 0x00, 0x02], [4, 0, 0x08, 0x02], [11, -8, 0x10, 0x42],
	[6, -8, 0x10, 0x42], [3, -8, 0x0c, 0x42], [-2, -8, 0x10, 0x42], [-11, -6, 0x14, 0x42],
	[-16, -2, 0x18, 0x42]]
const S_DIR_ADJ := [0x00, 0xfc, 0x04, 0xf8, 0x08]
const SPEED_CODE := [0, 0, 0, 0, 1, 0, 0]        # bullet speed class by weapon
const SPRITE := [0x05, 0x19, 0x06, 0x00, 0x1a, 0x05, 0x05]  # by weapon: normal, M, S, L, F, G, R
## glowing pictures by weapon (assets/mermi, see Parlak)
const PARLAK := ["oyuncu_normal", "oyuncu_hizli", "oyuncu_yayilim", "oyuncu_lazer", "oyuncu_alev",
	"oyuncu_gudumlu", "oyuncu_roket"]
## v2.0: homing missiles (G) and rockets (R)
const G_HIZ := 3.4
const G_DONUS := 0.11          # radians a homing missile can turn per frame
const R_HIZ_BAS := 2.4
const R_HIZ_SON := 5.6
const R_ALAN := 36.0           # the rocket's blast radius
# velocity tables (x, y) in pixels per frame: 32 directions at 1x, 1.375x
# and 1.75x speed, then 8 directions for each speed on inclines
const VEL_TABLES := [
	[Vector2(4.0, 0.0), Vector2(3.921875, 0.765625), Vector2(3.6875, 1.515625), Vector2(3.3125, 2.21875), Vector2(2.828125, 2.828125), Vector2(2.21875, 3.3125), Vector2(1.515625, 3.6875), Vector2(0.765625, 3.921875), Vector2(0.0, 4.0), Vector2(-0.765625, 3.921875), Vector2(-1.515625, 3.6875), Vector2(-2.21875, 3.3125), Vector2(-2.828125, 2.828125), Vector2(-3.3125, 2.21875), Vector2(-3.6875, 1.515625), Vector2(-3.921875, 0.765625), Vector2(-4.0, 0.0), Vector2(-3.921875, -0.765625), Vector2(-3.6875, -1.515625), Vector2(-3.3125, -2.21875), Vector2(-2.828125, -2.828125), Vector2(-2.21875, -3.3125), Vector2(-1.515625, -3.6875), Vector2(-0.765625, -3.921875), Vector2(0.0, -4.0), Vector2(0.765625, -3.921875), Vector2(1.515625, -3.6875), Vector2(2.21875, -3.3125), Vector2(2.828125, -2.828125), Vector2(3.3125, -2.21875), Vector2(3.6875, -1.515625), Vector2(3.921875, -0.765625)],
	[Vector2(5.5, 0.0), Vector2(5.390625, 1.05078125), Vector2(5.0703125, 2.08203125), Vector2(4.5546875, 3.05078125), Vector2(3.88671875, 3.88671875), Vector2(3.05078125, 4.5546875), Vector2(2.08203125, 5.0703125), Vector2(1.05078125, 5.390625), Vector2(0.0, 5.5), Vector2(-1.05078125, 5.390625), Vector2(-2.08203125, 5.0703125), Vector2(-3.05078125, 4.5546875), Vector2(-3.88671875, 3.88671875), Vector2(-4.5546875, 3.05078125), Vector2(-5.0703125, 2.08203125), Vector2(-5.390625, 1.05078125), Vector2(-5.5, 0.0), Vector2(-5.390625, -1.05078125), Vector2(-5.0703125, -2.08203125), Vector2(-4.5546875, -3.05078125), Vector2(-3.88671875, -3.88671875), Vector2(-3.05078125, -4.5546875), Vector2(-2.08203125, -5.0703125), Vector2(-1.05078125, -5.390625), Vector2(0.0, -5.5), Vector2(1.05078125, -5.390625), Vector2(2.08203125, -5.0703125), Vector2(3.05078125, -4.5546875), Vector2(3.88671875, -3.88671875), Vector2(4.5546875, -3.05078125), Vector2(5.0703125, -2.08203125), Vector2(5.390625, -1.05078125)],
	[Vector2(7.0, 0.0), Vector2(6.86328125, 1.33984375), Vector2(6.453125, 2.65234375), Vector2(5.796875, 3.8828125), Vector2(4.94921875, 4.94921875), Vector2(3.8828125, 5.796875), Vector2(2.65234375, 6.453125), Vector2(1.33984375, 6.86328125), Vector2(0.0, 7.0), Vector2(-1.33984375, 6.86328125), Vector2(-2.65234375, 6.453125), Vector2(-3.8828125, 5.796875), Vector2(-4.94921875, 4.94921875), Vector2(-5.796875, 3.8828125), Vector2(-6.453125, 2.65234375), Vector2(-6.86328125, 1.33984375), Vector2(-7.0, 0.0), Vector2(-6.86328125, -1.33984375), Vector2(-6.453125, -2.65234375), Vector2(-5.796875, -3.8828125), Vector2(-4.94921875, -4.94921875), Vector2(-3.8828125, -5.796875), Vector2(-2.65234375, -6.453125), Vector2(-1.33984375, -6.86328125), Vector2(0.0, -7.0), Vector2(1.33984375, -6.86328125), Vector2(2.65234375, -6.453125), Vector2(3.8828125, -5.796875), Vector2(4.94921875, -4.94921875), Vector2(5.796875, -3.8828125), Vector2(6.453125, -2.65234375), Vector2(6.86328125, -1.33984375)],
	[Vector2(4.0, 0.0), Vector2(3.46875, 1.8125), Vector2(0.0, 4.0), Vector2(-3.46875, 1.8125), Vector2(-4.0, 0.0), Vector2(-3.46875, -1.8125), Vector2(0.0, -4.0), Vector2(3.46875, -1.8125)],
	[Vector2(5.5, 0.0), Vector2(4.76953125, 2.4921875), Vector2(0.0, 5.5), Vector2(-4.76953125, 2.4921875), Vector2(-5.5, 0.0), Vector2(-4.76953125, -2.4921875), Vector2(0.0, -5.5), Vector2(4.76953125, -2.4921875)],
	[Vector2(7.0, 0.0), Vector2(6.0703125, 3.171875), Vector2(0.0, 7.0), Vector2(-6.0703125, 3.171875), Vector2(-7.0, 0.0), Vector2(-6.0703125, -3.171875), Vector2(0.0, -7.0), Vector2(6.0703125, -3.171875)],
]

var level
var owner_player: Player
var weapon := 0
var pos := Vector2()
var vel := Vector2()
var state := 1        # 1 flying, 2 exploding
var timer := 0
var attr := 0x02
var sprite_code := 0x05
var sprite: Sprite2D
var glow: Sprite2D
var _hale: Sprite2D           # v3.0 HD-2D: the bullet's light halo
## v3.0: each weapon's light colour (halo, muzzle flash)
const RENK := [Color(0.55, 0.85, 1.0), Color(0.6, 1.0, 0.75), Color(1.0, 0.55, 0.45), Color(0.5, 0.75, 1.0),
	Color(1.0, 0.6, 0.2), Color(0.75, 1.0, 0.5), Color(1.0, 0.7, 0.35)]
## damage per hit (rockets hit twice as hard)
var hasar := 1
var hedef = null               # what a homing missile is after


func _ready() -> void:
	sprite = Sprites.make_sprite()
	add_child(sprite)
	glow = Parlak.sprite()
	add_child(glow)
	if HDIsik.hd():
		_hale = HDIsik.hale_sprite(Color(0.5, 0.85, 1.0, 0.8), 18.0)
		add_child(_hale)


static func renk(w: int) -> Color:
	return RENK[clampi(w, 0, RENK.size() - 1)]


func setup(p: Player, s_index: int, on_incline: bool, silah := -1) -> void:
	owner_player = p
	weapon = p.weapon if silah < 0 else silah
	if _hale:
		var c := renk(weapon)
		c.a = 0.75
		_hale.modulate = c
		if weapon == Player.Weapon.F or weapon == Player.Weapon.R:
			_hale.scale *= 1.6
	var row: Array = (POS_DIR_INCLINE if on_incline else POS_DIR)[p.aim_dir]
	pos = p.pos + Vector2(row[1], row[0])
	attr = row[3]
	var dir: int = row[2]
	if weapon == Player.Weapon.S:
		dir = (dir + S_DIR_ADJ[s_index]) & 0x7f
	var code := 0
	if weapon != Player.Weapon.L:
		code = min(SPEED_CODE[weapon] + (1 if p.rapid else 0), 2)
	vel = _velocity(code, dir, on_incline)
	if weapon == Player.Weapon.G:
		vel = vel.normalized() * G_HIZ
	elif weapon == Player.Weapon.R:
		vel = vel.normalized() * R_HIZ_BAS
		hasar = 2
	sprite_code = SPRITE[weapon]
	if weapon == Player.Weapon.L:
		sprite_code = [0x15, 0x17, 0x16, 0x18, 0x16, 0x16, 0x15, 0x16, 0x16, 0x18, 0x16, 0x17, 0x15][p.aim_dir]
		timer = 1 + s_index * 2   # lasers are spaced along their path
		state = 3
	level.sound("fire_%d" % weapon)


func _velocity(code: int, dir_byte: int, on_incline: bool) -> Vector2:
	return VEL_TABLES[code + (3 if on_incline else 0)][dir_byte / 4]


func step() -> bool:
	if state == 3:  # laser waiting for its spacing
		timer -= 1
		if timer <= 0:
			state = 1
		sprite.visible = false
		glow.visible = false
		return true
	if state == 2:
		timer -= 1
		glow.visible = false
		position = pos.floor()
		Sprites.show(sprite, "e_04_2")
		return timer > 0
	timer += 1
	if weapon == Player.Weapon.G:
		_gudum()
		if timer > 110:
			return false
	elif weapon == Player.Weapon.R:
		vel = vel.normalized() * minf(R_HIZ_SON, vel.length() + 0.09)
		if timer % 3 == 0 and Parlak.ac():
			_iz()
	pos += vel
	var s: Vector2 = pos - level.cam
	if s.y >= 0xf0 or s.y < -8 or s.x < 8 or s.x >= Level.VIEW.x:
		return false
	if timer > 1 and s.y >= 0x0c:
		var code: int = level.bg_collision_code(pos.x, pos.y - 4)
		if code >= 6 and not level.incline_bullet_collision:
			code = 0
		if code >= 2:
			explode()
	position = pos.floor()
	if Parlak.ac():
		sprite.visible = false
		Parlak.goster(glow, PARLAK[weapon], vel)
		if weapon == Player.Weapon.F:
			glow.scale = Vector2.ONE * (1.0 + 0.15 * sin(timer * 0.8))
		return true
	if weapon >= Player.Weapon.G:
		Sprites.show(sprite, "mermi_g" if weapon == Player.Weapon.G else "mermi_r")
		sprite.rotation = vel.angle()
		return true
	var pal := attr
	if weapon == Player.Weapon.F:
		pal = (attr & 0xc0) | ((timer >> 2) & 3)
	Sprites.show(sprite, Sprites.enemy_key(sprite_code, pal), (pal & 0x40) != 0)
	return true


func explode() -> void:
	if state == 1 and weapon == Player.Weapon.R:
		call_deferred("_patla")
	state = 2
	timer = 6
	sprite.rotation = 0.0
	if _hale:
		_hale.visible = false


## v2.0, G: turn toward the nearest enemy ahead (a boss's weapon if it has one).
func _gudum() -> void:
	if hedef == null or not is_instance_valid(hedef) or hedef.removed or hedef.dying:
		hedef = null
		var en := 260.0
		for e in level.enemies:
			if e.removed or e.dying or e is EnemyBullet or e.has_method("picked_up") or e.bullets_pass:
				continue
			if e.hp >= 0xf0 and not e.is_boss:
				continue
			var d: Vector2 = e.pos - pos
			if d.length() < en and d.dot(vel) > -0.2 * d.length() * vel.length():
				en = d.length()
				hedef = e
	if hedef == null:
		return
	var tp: Vector2 = hedef.hedef_nokta() if hedef.has_method("hedef_nokta") else hedef.pos
	var istenen := (tp - pos).angle()
	var a := vel.angle()
	a += clampf(wrapf(istenen - a, -PI, PI), -G_DONUS, G_DONUS)
	vel = Vector2.from_angle(a) * G_HIZ


## A puff of smoke behind a rocket.
func _iz() -> void:
	var s := Parlak.sprite()
	s.texture = Parlak.doku("duman_iz")
	if s.texture == null:
		return
	s.visible = true
	s.position = pos - vel * 2.0
	s.modulate.a = 0.7
	level.actors.add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "modulate:a", 0.0, 0.35)
	tw.parallel().tween_property(s, "scale", Vector2(1.8, 1.8), 0.35)
	tw.tween_callback(s.queue_free)


## v2.0, R: the blast hurts everything around it.
func _patla() -> void:
	if level == null or not is_instance_valid(level):
		return
	level.spawn_explosion(pos, true)
	level.shake = maxi(level.shake, 4)
	for e in level.enemies.duplicate():
		if e.removed or e.dying or e is EnemyBullet or e.has_method("picked_up") or e.is_boss:
			continue
		if e.hp >= 0xf0 or e.bullets_pass:
			continue
		if (e.pos - pos).length() < R_ALAN:
			e.hasar_al(1)


func can_hit() -> bool:
	return state == 1
