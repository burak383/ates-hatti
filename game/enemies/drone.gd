## Attack drone ("U" in level files): flies in from the right, hovers above
## and ahead of the player, fires aimed shots and now and then dives at the
## player, then climbs back. Leaves after a while. attrs: 1 = more aggressive
## (dives more often).
extends Enemy

const MAX_SPEED := 1.3
const DIVE_SPEED := 2.4

var t := 0
var side := 1.0          # hovers this side of the player
var bob := 0.0
var dive_timer := 0
var dive_dir := Vector2.ZERO
var leave_at := 0


func init() -> void:
	coll = 0
	hp = 2
	score = 400
	box = Rect2(-9, -6, 18, 12)
	if level.dusman_seti != "" and Sprites.kos_sayisi(level.dusman_seti) > 0:
		# level 3 on: the bigger Reaperbot (or the front's own flyer)
		box = Sprites.ucan_kutu(level.dusman_seti)
		hp = 3
	firing_delay = level.ilk_ates(70)
	dive_timer = level.ates_arasi(200 if attrs & 1 == 0 else 130)
	leave_at = 1100
	bob = randf() * TAU
	sprite_code = 0x50
	routine = 1


func _check_offscreen() -> void:
	var s := screen()
	if s.x < -40 or s.x > Level.VIEW.x + 64 or s.y < -80 or s.y > 280:
		remove()


func routine_step() -> void:
	t += 1
	var p = closest_player()
	match routine:
		1:   # hover near the player
			var target := pos
			if p:
				if p.pos.x > pos.x + 24:
					side = 1.0
				elif p.pos.x < pos.x - 24 and screen().x > Level.VIEW.x - 56:
					side = 1.0
				target = Vector2(p.pos.x + 64 * side, p.pos.y - 64)
				target.y = clampf(target.y, level.cam.y + 24, level.cam.y + 140)
				target.x = clampf(target.x, level.cam.x + 40, level.cam.x + Level.VIEW.x - 20)
			bob += 0.08
			target.y += sin(bob) * 6.0
			var d := target - pos
			vel = d.limit_length(MAX_SPEED) if d.length() > 1.0 else Vector2.ZERO
			apply_velocity()
			sprite_code = 0x50 + ((t >> 2) & 1)
			sprite_attr = 0x40 if p and p.pos.x < pos.x else 0
			if t >= leave_at:
				routine = 3
				return
			firing_delay -= 1
			if firing_delay <= 0 and p:
				fire_at_player(pos + Vector2(0, 6), 1)
				firing_delay = level.ates_arasi(110)
			dive_timer -= 1
			if dive_timer <= 0 and p and absf(p.pos.x - pos.x) < 120:
				dive_dir = (p.pos + Vector2(0, -8) - pos).normalized()
				delay = 48
				routine = 2
				level.sound("dive")
		2:   # dive, then climb back up
			delay -= 1
			if delay > 20:
				vel = dive_dir * DIVE_SPEED
				sprite_code = 0x52
			else:
				vel = vel.lerp(Vector2(0, -1.2), 0.15)
				sprite_code = 0x50 + ((t >> 2) & 1)
			apply_velocity()
			if level.bg_collision_code(pos.x, pos.y + 6) >= 2:
				pos.y -= 2
				delay = mini(delay, 20)
			if delay <= 0:
				dive_timer = level.ates_arasi(220 if attrs & 1 == 0 else 140)
				routine = 1
		3:   # fly away upwards
			vel = Vector2(1.0, -1.6)
			apply_velocity()
			sprite_code = 0x50 + ((t >> 2) & 1)


func on_destroyed() -> void:
	circular_explosion = true
	start_explosion()
