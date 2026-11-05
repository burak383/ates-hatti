## Running soldier. attrs bit 0: 1 = runs right (enters from
## the left edge), 0 = runs left; bit 1: turns to face the player after landing.
extends Enemy

## v4.0: our own numbers (the same both ways)
const RUN_LEFT := -1.15
const RUN_RIGHT := 1.15          # running speed
const JUMP_LEFT := -0.9
const JUMP_RIGHT := 0.9
# jump strength picks by the player's height difference
## running off a ledge: a little hop, or a real jump toward a player above
const HOP := -0.8
const ZIPLA := -2.1
const DUVAR := -3.3                # over a low wall
const YERCEKIMI := 0.11

var jumping := false
var collisions_left := 3
var from_door := false   # made by a soldier generator (attrs bit 7)


func init() -> void:
	from_door = attrs & 0x80 != 0
	attrs &= 0x7f
	coll = 2
	score = 200
	delay = 0
	routine = 0


func _right() -> bool:
	return attrs & 1 == 1


func _set_x_vel() -> void:
	if jumping:
		vel.x = JUMP_RIGHT if _right() else JUMP_LEFT
	else:
		vel.x = RUN_RIGHT if _right() else RUN_LEFT


func _face() -> void:
	sprite_attr = 0x03 | (0 if _right() else 0x40)


func routine_step() -> void:
	match routine:
		0: _routine_init()
		1: _routine_run()


## routine 0: land on the ground and start running
func _routine_init() -> void:
	if delay > 0:
		delay -= 1
		return
	var code := bg_code(0x12)
	if code:
		snap_to_bg(0x12, code)
	if _right() and not from_door:
		pos.x = level.cam.x + 0x10
	_set_x_vel()
	vel.y = 1.0
	_face()
	delay = 0x10
	sprite_code = 0x1c
	routine = 1


## routine 1: run, jump off ledges, turn at walls
func _routine_run() -> void:
	if jumping:
		sprite_code = 0x20
		var ahead := pos.x + (7 if _right() else -8)
		if level.wall_in_range(ahead, pos.y + 6, 0x14):
			vel.x = 0
		elif vel.x == 0:
			_set_x_vel()
		apply_velocity()
		var code := bg_code(0x12)
		if code and vel.y >= 0:
			snap_to_bg(0x12, code)
			vel.y = 1.0
			jumping = false
			anim_delay = 0
			if attrs & 2:
				attrs = (attrs & 0xfc) | 2 | (0 if player_on_left() else 1)
				_face()
			_set_x_vel()
		vel.y += YERCEKIMI
		return
	# soldier_check_collision
	var wall_x := pos.x + (0x10 if vel.x >= 0 else -0x10)
	if level.is_wall(wall_x, pos.y):
		vel.x = 0
		if not level.is_wall(wall_x, pos.y - 0x20):
			apply_velocity()
			_jump(DUVAR)
			return
		attrs ^= 1
		_face()
		_set_x_vel()
		collisions_left -= 1
		if collisions_left <= 0:
			start_explosion()
			return
	else:
		_set_x_vel()
	apply_velocity()
	var code := bg_code(0x12)
	if code == 0:
		# ran off a ledge: jump, higher when the player is above
		var p = closest_player()
		var vy := HOP
		if p:
			var dy: float = pos.y - p.pos.y
			if dy >= 16.0:
				vy = ZIPLA                       # the player is above: jump up
			elif dy <= -16.0 and randf() < 0.5:
				vy = ZIPLA
		_jump(vy)
		return
	snap_to_bg(0x12, code)
	animate(0)


func _jump(vy: float) -> void:
	vel.y = vy
	jumping = true
	_set_x_vel()


func on_destroyed() -> void:
	vel = Vector2.ZERO
	start_death_fall(0x1c)
