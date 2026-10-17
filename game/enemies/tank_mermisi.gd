## Shell from the tank boss's cannon: flies in an arc and explodes where it
## lands; the blast hurts for a moment. Set `vel` after spawning.
extends Enemy

const G := 0.14
var t := 0
var glow: Sprite2D


func init() -> void:
	bullets_pass = true
	no_player_hit = false
	circular_explosion = true
	box = Rect2(-5, -5, 10, 10)
	routine = 1
	sprite_code = 0x31
	sprite.scale = Vector2(2, 2)
	glow = Parlak.sprite()
	add_child(glow)


func routine_step() -> void:
	t += 1
	vel.y += G
	apply_velocity()
	sprite_code = 0x31
	sprite_attr = (t >> 2) & 3
	if vel.y > 0 and bg_code(4) != 0:
		_patla()
	elif screen().y > Level.VIEW.y + 16:
		remove()


func _patla() -> void:
	start_explosion()
	box = Rect2(-12, -20, 24, 22)
	no_player_hit = false   # the blast hurts
	level.shake = 4


func _explode_step() -> void:
	super._explode_step()
	if frame >= 2:
		no_player_hit = true


func draw_sprite() -> void:
	if dying == 0 and Parlak.ac():
		sprite.visible = false
		Parlak.goster(glow, "tank_mermi")
		glow.scale = Vector2.ONE * (1.0 + 0.1 * sin(t * 0.7))
		return
	glow.visible = false
	super.draw_sprite()


func cause_name() -> String:
	return "top_mermisi"
