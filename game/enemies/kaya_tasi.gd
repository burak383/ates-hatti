## Green slime ball thrown by the mid-boss "Kaya" (art:
## assets/craftpix/iri/Projectile.png, 2x). Flies straight; set `vel`.
extends Enemy

var spr: Sprite2D
var t := 0


func init() -> void:
	bullets_pass = true
	no_player_hit = false
	box = Rect2(-9, -5, 18, 10)
	spr = Sprite2D.new()
	spr.texture = Serit.doku("iri", "Projectile")
	spr.scale = Vector2(2, 2)
	add_child(spr)


func routine_step() -> void:
	t += 1
	apply_velocity()
	if level.is_wall(pos.x, pos.y) or t > 400:
		level.spawn_explosion(pos)
		remove()


func draw_sprite() -> void:
	sprite.visible = false
	spr.flip_h = vel.x < 0
	spr.rotation = atan2(vel.y, absf(vel.x)) * (-1.0 if vel.x < 0 else 1.0)


func cause_name() -> String:
	return "kaya_tasi"
