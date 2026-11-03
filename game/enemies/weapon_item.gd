## Weapon item: pops up, falls onto the ground and flashes.
## attrs: 0 M, 1 S, 2 L, 3 F, 4 R (rapid), 5 B (barrier), 6 falcon,
## v2.0: 7 G (homing missiles), 8 R (rockets), 9 D (helper drone)
extends Enemy


func init() -> void:
	coll = 0
	bullets_pass = true
	hp = 0xf0
	vel = Vector2(0, -3.75)
	delay = 0xf0
	routine = 1


const YENI := {7: "G", 8: "R", 9: "D"}


func routine_step() -> void:
	sprite_code = 0x08 + (attrs & 0x0f)
	if YENI.has(attrs & 0x0f):
		sprite_code = 0x08
	sprite_attr = (Engine.get_physics_frames() >> 1) & 3
	if routine == 1:
		apply_velocity()
		var landed := false
		if screen().y >= 8:
			if vel.y < 0:
				var c: int = level.bg_collision_code(pos.x, pos.y - 8)
				landed = c >= 2 and c <= 4
			else:
				var c2 := bg_code(8)
				if c2:
					snap_to_bg(8, c2)
					landed = true
		if landed:
			vel = Vector2.ZERO
			routine = 2
		else:
			vel.y += 0x18 / 256.0
	if Engine.get_physics_frames() & 1 == 0:
		delay -= 1
		if delay <= 0:
			remove()


func picked_up(p) -> void:
	var t := attrs & 0x0f
	match t:
		0: p.weapon = Player.Weapon.M
		1: p.weapon = Player.Weapon.S
		2: p.weapon = Player.Weapon.L
		3: p.weapon = Player.Weapon.F
		4: p.rapid = true
		5: p.invincible_timer = 0x400
		6: level.destroy_all_enemies()
		7: p.weapon = Player.Weapon.G
		8: p.weapon = Player.Weapon.R
		9: p.dron_al()
	level.add_score(1000)
	level.sound("power_up")
	remove()


func draw_sprite() -> void:
	var t := attrs & 0x0f
	if YENI.has(t) and not dying:
		Sprites.show(sprite, "silah_%s_%d" % [YENI[t], (Engine.get_physics_frames() >> 1) & 3])
		return
	super.draw_sprite()
