## Shockwave from the walker boss's stomp: runs along the floor; jump over
## it. attrs: 0 runs left, 1 runs right.
extends Enemy

var speed := 2.0
var t := 0


func init() -> void:
	coll = 1
	bullets_pass = true
	box = Rect2(-8, -9, 16, 9)
	sprite_code = 1


func routine_step() -> void:
	t += 1
	pos.x += speed * (1.0 if attrs & 1 else -1.0)
	# stop at walls
	if level.is_wall(pos.x + (8 if attrs & 1 else -8), pos.y - 12):
		remove()


func _check_offscreen() -> void:
	var s := screen()
	if s.x < -16 or s.x > Level.VIEW.x + 16 or t > 400:
		remove()


func touches_player(p) -> bool:
	if p.jump_status & 0x80 and p.pos.y + 0x15 < pos.y - 6:
		return false
	return super.touches_player(p)


func draw_sprite() -> void:
	Sprites.show(sprite, "sok_%d" % ((t >> 2) & 1), (attrs & 1) == 1)
