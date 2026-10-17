## Standing sniper. attrs bits 0-1: shots per volley + 1.
extends Enemy

var shots := 0
var shots_left := 0
var recoil := 0


func init() -> void:
	coll = 2
	score = 500
	shots = attrs & 3
	shots_left = shots
	firing_delay = level.ilk_ates(1)
	sprite_code = 0x24
	snap_to_ground()


## face and aim at the player, fire volleys
func routine_step() -> void:
	var p = closest_player()
	var left: bool = p == null or p.pos.x < pos.x
	sprite_attr = (attrs & 0x20) | 0x01 | (0x40 if left else 0)
	if recoil > 0:
		recoil -= 1
		sprite_attr |= 0x04
	var f := 1
	if p:
		var dy: float = pos.y - p.pos.y
		if absf(dy) >= 0x10:
			f = 0 if dy > 0 else 2
	sprite_code = 0x23 + f
	firing_delay -= 1
	if firing_delay > 0:
		return
	var b := fire_at_player(_muzzle(f, left), 3)
	recoil = 4 if b else 0
	firing_delay = 0x0c
	shots_left -= 1
	if shots_left <= 0:
		shots_left = shots
		firing_delay = level.ates_arasi(0x60)



func _muzzle(f: int, left: bool) -> Vector2:
	var off: Vector2 = [Vector2(10, -13), Vector2(13, -4), Vector2(10, 0)][f]
	if left:
		off.x = -off.x
	return pos + off


func on_destroyed() -> void:
	start_death_fall(0x23)
