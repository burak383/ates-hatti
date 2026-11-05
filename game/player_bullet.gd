## A player bullet: flies in one of 32 directions, explodes on walls and enemies.
class_name PlayerBullet
extends Node2D

## v4.0: aims, our own model (the old byte tables are gone): for each aim
## index 0..6 facing right [angle in degrees (0 = right, 90 = down),
## muzzle offset from the player]; 7..12 are 5..0 mirrored. On a slope the
## diagonals are flatter (SLOPE_DIAGONAL) and the up-diagonal muzzle lower.
const AIMS := [
	[-90.0, Vector2(2, -16)],      # 0 straight up
	[-45.0, Vector2(6, -13)],      # 1 up and ahead
	[0.0, Vector2(8, -2)],         # 2 ahead, standing / running
	[45.0, Vector2(8, 3)],         # 3 down and ahead (in the air)
	[0.0, Vector2(8, 6)],          # 4 ahead, lying on a slope
	[0.0, Vector2(8, 11)],         # 5 ahead, lying down
	[90.0, Vector2(0, 4)],         # 6 straight down (in the air)
]
const SLOPE_DIAGONAL := 27.5
const SLOPE_UP_MUZZLE_Y := -11.0
## the spread gun's five shots, degrees off the aim
const SPREAD := [0.0, -10.0, 10.0, -20.0, 20.0]
## bullet speeds (px per frame): normal, fast, fastest
const SPEEDS := [4.2, 5.6, 7.0]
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
var kizgin := false            # v4.0: fired by a hot gun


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
	var aci := aim_angle(p.aim_dir, on_incline)
	pos = p.pos + muzzle(p.aim_dir, on_incline)
	attr = 0x42 if p.aim_dir >= 7 else 0x02
	if weapon == Player.Weapon.S:
		aci += SPREAD[s_index]
	var code := 0
	if weapon != Player.Weapon.L:
		code = min(SPEED_CODE[weapon] + (1 if p.rapid else 0), 2)
	vel = Vector2.from_angle(deg_to_rad(aci)) * SPEEDS[code]
	if weapon == Player.Weapon.G:
		vel = vel.normalized() * G_HIZ
	elif weapon == Player.Weapon.R:
		vel = vel.normalized() * R_HIZ_BAS
		hasar = 2
	# v4.0: hot shots (the gun above ISI_KIZGIN) hit harder and glow hotter
	if p.kizgin():
		hasar += 1
		kizgin = true
		if _hale:
			_hale.modulate = Color(1.0, 0.45, 0.2, 0.85)
	sprite_code = SPRITE[weapon]
	if weapon == Player.Weapon.L:
		sprite_code = [0x15, 0x17, 0x16, 0x18, 0x16, 0x16, 0x15, 0x16, 0x16, 0x18, 0x16, 0x17, 0x15][p.aim_dir]
		timer = 1 + s_index * 2   # lasers are spaced along their path
		state = 3
	level.sound("fire_%d" % weapon)


## The aim's angle in degrees (0 right, 90 down, 180 left).
static func aim_angle(aim: int, on_incline: bool) -> float:
	var sag := aim <= 6
	var a: float = AIMS[aim if sag else 12 - aim][0]
	if on_incline and absf(a) == 45.0:
		a = signf(a) * SLOPE_DIAGONAL
	return a if sag else 180.0 - a


## Where the bullet starts, from the player's position.
static func muzzle(aim: int, on_incline: bool) -> Vector2:
	var sag := aim <= 6
	var i := aim if sag else 12 - aim
	var m: Vector2 = AIMS[i][1]
	if on_incline and i == 1:
		m.y = SLOPE_UP_MUZZLE_Y
	return m if sag else Vector2(-m.x, m.y)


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
		if kizgin:
			glow.modulate = Color(1.0, 0.62, 0.38)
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
