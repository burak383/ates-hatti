## Base class for every enemy: position, velocity, hit points, timers,
## animation, explosions and hit tests shared by all enemies.
## Subclasses implement `routine_step()` and `on_destroyed()`.
class_name Enemy
extends Node2D

## v4.0: the enemies without a `box` of their own come in a few sizes
## (`coll`): [the target for the player's bullets, the body that hurts the
## player], both relative to the enemy's position. The player's body is
## AraPatron.oyuncu_kutusu (standing, jumping, lying).
const SINIF := {
	0: [Rect2(-12, -12, 24, 24), Rect2(-6, -6, 12, 12)],      # drones, capsules, items
	1: [Rect2(-8, -8, 16, 16), Rect2(-2, -2, 4, 4)],           # bullets, grenades, waves
	2: [Rect2(-12, -19, 24, 37), Rect2(-4, -10, 8, 24)],       # soldiers
	3: [Rect2(-19, -19, 38, 38), Rect2(-12, -12, 24, 24)],     # big round things
	4: [Rect2(-16, -5, 32, 19), Rect2(-10, -2, 20, 12)],       # behind sandbags
}
const SPIKE_EXPLOSION := [0x02, 0x0f, 0x10, 0x11]
const CIRCULAR_EXPLOSION := [0x12, 0x13, 0x14]

# animation tables: delay, frame count, sprites (frame order)
const ANIM_DELAY := {0: 6, 2: 4, 3: 4}
const ANIM_COUNT := {0: 5, 2: 3, 3: 7}
const ANIM_SPRITES := {
	0: [0x1f, 0x1c, 0x1e, 0x1d, 0x1c, 0x1b],
	2: [0x05, 0x02, 0x04, 0x03],
	3: [0x30, 0x2f, 0x2e, 0x2d, 0x2c, 0x2b, 0x2a, 0x29],
}

var level
var attrs := 0
var pos := Vector2()
var vel := Vector2()
var routine := 0
var delay := 0
var firing_delay := 0
var frame := 0
var anim_delay := 0
var hp := 1                  # >= 0xf0: cannot be destroyed by bullets
var coll := 0                # collision index (0-7)
var bullets_pass := false    # ENEMY_DESTROY_ATTRS bit 7
var no_player_hit := false   # ENEMY_DESTROY_ATTRS bit 0
var circular_explosion := false
var sprite_code := 0
var sprite_attr := 0
var score := 100
var removed := false
var dying := 0               # 1 falling after a hit, 2 exploding
var sprite: Sprite2D
var is_boss := false
## Optional hit box relative to pos (used instead of the BOX table when set)
var box := Rect2()
var hit_flash := 0
var tint := Color.WHITE


func _ready() -> void:
	sprite = Sprites.make_sprite()
	add_child(sprite)


func setup(lv, p: Vector2, a: int) -> void:
	level = lv
	pos = p
	attrs = a
	init()
	# v1.9.2: enemies that take several hits need fewer of them (the
	# difficulty's dusman_can; bosses use patron_can)
	if not is_boss and hp > 1 and hp < 0xf0 and lv != null:
		hp = maxi(1, ceili(hp * float(Ayar.d("dusman_can"))))


## Called once after placement (routine 0 of most enemies).
func init() -> void:
	pass


## The enemy's own per-frame routine.
func routine_step() -> void:
	pass


## Called when bullets bring HP to 0. Default: fall back, then explode.
func on_destroyed() -> void:
	start_explosion()


func step() -> void:
	if dying == 1:
		_death_fall()
	elif dying == 2:
		_explode_step()
	else:
		routine_step()
	if removed:
		return
	_check_offscreen()
	position = pos.floor()
	draw_sprite()
	if hit_flash > 0:
		hit_flash -= 1
	modulate = Color(2.2, 2.2, 2.2) if hit_flash > 0 else tint


func draw_sprite() -> void:
	if sprite_code <= 1:
		sprite.visible = false
	else:
		Sprites.show(sprite, sprite_key(sprite_code, sprite_attr),
			(sprite_attr & 0x40) != 0, (sprite_attr & 0x80) != 0)


## Sprite key of a frame, using the level's enemy colour set when it has one.
func sprite_key(code: int, attr: int) -> String:
	var k := Sprites.enemy_key(code, attr)
	var ds: String = level.dusman_seti if level else ""
	if ds != "" and Sprites.kos_sayisi(ds) > 0:
		# v1.7, level 3: black soldiers and Reaperbots with more frames than
		# the codes have (magma.py); v1.9, level 4: robot cops (neon.py);
		# v2.0, levels 5-10: soldiers of each front (dusmanlar_v2.py)
		if dying == 1 and Sprites.has(ds + "_vurul"):
			return ds + "_vurul"
		var ucan: String = Sprites.ucan_seti(ds)
		var anim: int = ((level.frame >> 2) + get_instance_id() % 8) & 7
		if code >= 0x1b and code <= 0x1f:
			var n := Sprites.kos_sayisi(ds)
			return "%s_kos_%d" % [ds, ((level.frame >> 2) + get_instance_id() % n) % n]
		if code == 0x50 or code == 0x51:
			return "%s_uc_%d" % [ucan, anim]
		if code == 0x52:
			return "%s_pike_%d" % [ucan, anim]
	if ds != "":
		var k2: String = ds + k.substr(1)
		if Sprites.has(k2):
			return k2
	return k


## Short name of this enemy kind (the script file name), used in logs.
func kind() -> String:
	var sc: Script = get_script()
	return sc.resource_path.get_file().get_basename() if sc else "enemy"


## What hit the player when this touches them (test log).
func cause_name() -> String:
	return kind()


func screen() -> Vector2:
	return pos - level.cam


func remove() -> void:
	removed = true


## Enemies are removed once they scroll off the left edge (x < 6) or leave
## the screen vertically (update_enemy_pos / apply_velocity).
func _check_offscreen() -> void:
	var s := screen()
	if s.x < 6 or s.x > Level.VIEW.x + 48 or s.y >= 0xf0 + 8 or s.y < -64:
		remove()


func apply_velocity() -> void:
	pos += vel


# --------------------------------------------------------------- helpers -

func closest_player():
	return level.closest_player(pos)


func player_on_left() -> bool:
	var p = closest_player()
	return p == null or p.pos.x < pos.x


## Steps animation `anim` (see ANIM_* tables)
func animate(anim: int) -> void:
	anim_delay -= 1
	if anim_delay >= 0:
		return
	anim_delay = ANIM_DELAY[anim]
	frame -= 1
	if frame < 0:
		frame = ANIM_COUNT[anim]
	sprite_code = ANIM_SPRITES[anim][frame]


## Background collision code at an offset below the enemy (0 near the screen edges).
func bg_code(dy: float) -> int:
	var sy := screen().y + dy
	if sy < 0x10 or sy >= 0xf0:
		return 0
	return level.bg_collision_code(pos.x, pos.y + dy)


## set_y_pos_for_bg: stand on the background found `dy` below the origin
func snap_to_bg(dy: float, code: int) -> void:
	pos.y = level.landing_y(pos.x, pos.y + dy, code, dy)


## Puts a standing enemy on the ground near its spawn marker, so markers only
## need to be dropped roughly onto the ground in the editor.
func snap_to_ground(dy := 0x12) -> void:
	for i in 40:
		var ty := pos.y + dy - 24 + i * 2
		var code: int = level.bg_collision_code(pos.x, ty)
		if code != 0 and code != 4:
			pos.y = level.landing_y(pos.x, ty, code, dy)
			return


## fire_bullet_at_player: a bullet aimed in one of 24 directions
func fire_at_player(from: Vector2, speed_code := 2) -> EnemyBullet:
	var p = closest_player()
	var target: Vector2 = p.pos if p else level.cam + Vector2(Level.VIEW.x / 2, 0xff)
	var b: EnemyBullet = level.spawn_enemy_bullet(from, EnemyBullet.aimed_velocity(from, target, speed_code))
	if b:
		b.source = kind()
		level.sound("enemy_fire")
	return b


# ----------------------------------------------------------------- hits --

func hit_by_bullet(b) -> bool:
	if bullets_pass or dying:
		return false
	if box.size != Vector2.ZERO:
		if not box.has_point(b.pos - pos):
			return false
	elif not (SINIF.get(coll, SINIF[0])[0] as Rect2).has_point(b.pos - pos):
		return false
	if hp >= 0xf0:
		level.sound("hit")
		return true
	hasar_al(b.hasar if "hasar" in b else 1)
	return true


## Loses `n` hit points (a bullet, or a rocket's blast - v2.0).
func hasar_al(n: int) -> void:
	if hp >= 0xf0 or dying or bullets_pass:
		return
	hp -= n
	if hp <= 0:
		hp = 0
		level.add_score(score)
		level.oldurulen += 1
		bullets_pass = true
		no_player_hit = true
		on_destroyed()
	else:
		hit_flash = 3
		level.sound("hit")


func touches_player(p) -> bool:
	if no_player_hit or dying:
		return false
	if box.size != Vector2.ZERO:
		# the player is a point; grow the box by the player's body
		var r := box.grow_individual(6, 14, 6, 16 + Ayar.bas_payi())   # v3.7: head
		return r.has_point(p.pos - pos)
	# v4.0: the enemy's body against the player's (the same model as the
	# bosses' - and the taller hero's head counts)
	if absf(p.pos.x - pos.x) >= 0x40:
		return false
	var govde: Rect2 = SINIF.get(coll, SINIF[0])[1]
	govde.position += pos
	return govde.intersects(AraPatron.oyuncu_kutusu(p))


# ------------------------------------------------------------ destroying -

## Hop up and back, then explode
func start_death_fall(code: int) -> void:
	sprite_code = code
	vel = Vector2(0.375, -3.5)
	if not (sprite_attr & 0x40):
		vel.x = -vel.x
	if screen().x < 0x10 or screen().x >= Level.VIEW.x - 0x10:
		vel.x = 0
	delay = 0x10
	dying = 1
	level.sound("enemy_down")


func _death_fall() -> void:
	vel.y += 0.19   # v4.0: death fall
	if screen().y >= 8:
		apply_velocity()
	delay -= 1
	if delay <= 0:
		start_explosion()


func start_explosion() -> void:
	dying = 2
	frame = -1
	anim_delay = 1
	sprite_code = 1
	sprite_attr = 0x02
	bullets_pass = true
	no_player_hit = true
	level.sound("explosion")
	_olum_efekti()


## v3.0 HD-2D: what is left of it - machines spray sparks and smoke, lab
## creatures green goo; a flash of light either way.
func _olum_efekti() -> void:
	if not HDIsik.hd() or self is EnemyBullet or has_method("picked_up"):
		return
	var k := kind()
	if k in ["uzayli", "yaratik", "ara_bataklik_yaratigi", "boss_biyo_cekirdek", "ara_kaya"]:
		Parcacik.kivilcim(pos + Vector2(0, -6), Vector2.UP, 10, Color(0.55, 1.0, 0.35))
		HDIsik.parla(pos, Color(0.5, 1.0, 0.4), 0.9, 10, 0.9)
	else:
		Parcacik.kivilcim(pos + Vector2(0, -6), Vector2.UP, 7, Color(1.0, 0.85, 0.5))
		Parcacik.duman(pos + Vector2(0, -6), 1)
		HDIsik.parla(pos, Color(1.0, 0.6, 0.3), 0.9, 10, 1.0)


func _explode_step() -> void:
	anim_delay -= 1
	if anim_delay > 0:
		return
	var seq: Array = CIRCULAR_EXPLOSION if circular_explosion else SPIKE_EXPLOSION
	frame += 1
	if frame >= seq.size():
		remove()
		return
	anim_delay = 5
	sprite_code = seq[frame]
