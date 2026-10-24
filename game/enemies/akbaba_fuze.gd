## Rocket of the level 4 boss "Kara Akbaba" (v1.9): leaves the pod forward,
## then turns and dives at the spot marked red on the floor and explodes
## there. One shot brings it down. Set `vel`, `hedef` and `hiz` after
## spawning.
extends Enemy

const G := 0.04

var hedef := Vector2.ZERO
var hiz := 2.8
var t := 0
var mark: ColorRect
var patladi := false


func init() -> void:
	hp = 1
	score = 200
	box = Rect2(-6, -4, 12, 8)
	routine = 1
	mark = ColorRect.new()
	mark.top_level = true
	mark.color = Color("ff3040")
	mark.size = Vector2(18, 3)
	mark.visible = false
	add_child(mark)


func _check_offscreen() -> void:
	var s := screen()
	if s.x < -60 or s.x > Level.VIEW.x + 60 or s.y > Level.VIEW.y + 30:
		remove()


func routine_step() -> void:
	t += 1
	mark.visible = hedef != Vector2.ZERO and (t >> 2) & 1 == 0
	mark.global_position = hedef + Vector2(-9, 4)
	if t < 16:
		vel.y += G
		vel *= 0.98
	else:
		var want := (hedef - pos).normalized() * hiz
		vel = vel.lerp(want, 0.09)
	apply_velocity()
	if (t > 16 and pos.y >= hedef.y - 2) or (t > 10 and bg_code(2) != 0) or t > 260:
		_patla()


func _patla() -> void:
	mark.visible = false
	start_explosion()
	circular_explosion = true
	box = Rect2(-12, -18, 24, 22)
	no_player_hit = false     # the blast hurts for a moment
	level.shake = 3


func _explode_step() -> void:
	super._explode_step()
	if frame >= 1:
		no_player_hit = true


func on_destroyed() -> void:
	mark.visible = false
	circular_explosion = true
	start_explosion()


func cause_name() -> String:
	return "akbaba_fuze"


func draw_sprite() -> void:
	if dying:
		sprite.rotation = 0
		super.draw_sprite()
		return
	Sprites.show(sprite, "akbaba_roket_%d" % ((t >> 1) & 1))
	sprite.rotation = vel.angle()
