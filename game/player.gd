## The player: movement, jumping, aiming, shooting, dying and respawning.
## Positions are world pixels; velocities are pixels per frame
## (classic 60 Hz arcade feel). Sprite codes are the p_XX frames in
## assets/sprites.json (drawn by araclar/grafik/oyuncu.py).
class_name Player
extends Node2D

const A := 0x80
const B := 0x40
const SELECT := 0x20
const START := 0x10
const UP := 0x08
const DOWN := 0x04
const LEFT := 0x02
const RIGHT := 0x01
## Dash (escape) button: C / Space on the keyboard, LB / RB on a gamepad.
const DASH := 0x100
## v2.0: the TURBO fire button (like the NES Advantage's turbo B): held
## together with B, the weapon keeps firing at its own pace
const TURBO := 0x200

enum Weapon { REGULAR, M, S, L, F, G, R }

## v4.0: our own jump: about 60 px high, about one second in the air
const GRAVITY := 0.139
const JUMP_VEL := -4.1             # jump take-off speed (px/frame)
const JUMP_VEL_WATER := -3.0
const MAX_FALL := 5.0
const BUZ_IVME := 0.045             # v2.0: on ice: speeding up (px/frame²)
const BUZ_SURTUNME := 0.022         # and slowing down with nothing pressed
const LANDING_TEST := 0x15         # feet test point below the sprite origin

# Dash: a quick dodge along the ground or through the air (once per jump).
# Nothing can hurt the player while dashing (bullets, enemies, gas pass
# through); falling into a pit still counts.
const ATIL_SURE := 16              # frames the dash lasts
const ATIL_HIZ := 3.5              # px per frame (16 frames = 56 px)
const ATIL_KORUMA := 22            # frames of safety from the start of a dash
const ATIL_BEKLEME := 28           # frames after a dash before the next one

## v4.0: walking: px per frame on the flat, and along a slope (the slopes
## rise 1 px for every 2 across)
const YURU := 1.0
const EGIM_YURU := 0.88
const EGIM_ORAN := 0.5

const SPRITE_TBL := [0x01, 0x02, 0x03, 0x04, 0x02, 0x05, 0x0c, 0x0d, 0x0e, 0x0f, 0x0d, 0x10,
	0x11, 0x12, 0x13, 0x14, 0x12, 0x15, 0x06, 0x07, 0x08, 0x09, 0x07, 0x0a]
const PRONE_UP_TBL := [0x16, 0x17, 0x18, 0x19, 0x23, 0x24]
const WATER_TBL := [0x25, 0x26, 0x27, 0x28, 0x29, 0x2a, 0x2b]
const DEATH_SPRITES := [0x1e, 0x1f, 0x20, 0x21, 0x1e, 0x22]

var level  # Level
var index := 0
var pos := Vector2()
var vel := Vector2()
var state := 0
var state_timer := 0
var jump_status := 0      # 0 on ground, 0x40 fell off a ledge, 0x80 jumping
var jump_input := 0
var surface := 0
var anim_frame := 0
var kos_sayac := 0      # v3.6: ticks of running, for looks with 8 running frames
var no := 1             # v3.6 co-op: player 1 or 2
var _partner_yaninda := false
var tirman := false     # v3.6: holding on to a ladder or a rope
var tirman_adim := 0    # climbing animation ticks
var platform = null     # v3.6: the moving platform / belt under the feet
const TIRMAN_HIZ := 1.0
var anim_timer := 0
var recoil_timer := 0
var facing_left := false
var aim_dir := 2
var action_state := 0xff
var weapon := Weapon.REGULAR
var rapid := false
var m_fire_delay := 0
var oto_ates := 0          # v2.0: frames until autofire shoots again
var dron = null            # v2.0: the helper drone (D capsule), YardimciDron
var new_life_timer := 0
var invincible_timer := 0  # B (barrier) weapon
var lives := 3
var hp := 1               # hits left in this life (difficulty "zirh")
var hp_max := 1
var _keep_life := false   # next spawn is a pit rescue, not a new life
var _eridi := false       # v1.9.2: burnt up in acid - no body left to lie there
var sprite_code := 0
var dash_timer := 0       # frames left in the current dash
var dash_dir := 1.0
var dash_cool := 0
var dash_guard := 0       # dash invulnerability
var air_dash_used := false
var ghosts: Array = []    # dash after-images: [Sprite2D, frames left]
var ctrl := 0
var ctrl_diff := 0
## v4.0 ATEŞ HATTI heat: the gun heats with every shot and cools at rest.
## Above ISI_KIZGIN the shots burn hotter (+1 damage); at 100 it locks up -
## a marker sweeps the heat bar and fire pressed while it is in the green
## window vents the heat as a blast around the player; a miss locks it longer.
var isi := 0.0
var isi_kilit := 0            # frames the gun stays locked
var isi_kilit_bas := 1        # how long the lock was (for the marker)
var isi_pencere := Vector2(0.45, 0.61)
var isi_denendi := false      # one try per lock
var isi_bosaltti := false     # vented at least once (the training task)
var _son_atis := 99
var sprite: Sprite2D


func _ready() -> void:
	for i in 5:
		var g := Sprites.make_sprite()
		g.top_level = true   # stays where it was left while the player moves on
		g.z_index = -1
		add_child(g)
		ghosts.append([g, 0])
	sprite = Sprites.make_sprite()
	add_child(sprite)
	if no == 2:
		# v3.6 co-op: player 2 wears green armour with yellow pads
		sprite.material = Player.ikinci_renk()
		for g in ghosts:
			g[0].material = sprite.material


static var _ikinci: ShaderMaterial


## The colour swap of player 2: blues turn green, reds turn yellow.
static func ikinci_renk() -> ShaderMaterial:
	if _ikinci == null:
		var sh := Shader.new()
		sh.code = """
shader_type canvas_item;
vec3 hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
vec3 rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
varying vec4 renk;
void vertex() {
	renk = COLOR;
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec3 h = hsv(t.rgb);
	if (h.y > 0.22) {
		if (h.x > 0.5 && h.x < 0.8) h.x -= 0.27;          // blue -> green
		else if (h.x < 0.06 || h.x > 0.93) h.x = 0.12;     // red -> yellow
	}
	COLOR = vec4(rgb(h), t.a) * renk;
}
"""
		_ikinci = ShaderMaterial.new()
		_ikinci.shader = sh
	return _ikinci


func dashing() -> bool:
	return dash_timer > 0


## Diving: in water holding down. Bullets and enemies pass over the player
## (who can't shoot either); only coming up makes the player a target again.
func submerged() -> bool:
	return state == 2 and surface == 4 and (ctrl & DOWN) != 0 and jump_status == 0


func alive() -> bool:
	return state == 2


func screen_pos() -> Vector2:
	return pos - level.cam


## One game frame (1/60 s). `input` is a bit mask of the buttons (A, B, ...).
func step(input: int) -> void:
	ctrl_diff = input & ~ctrl
	ctrl = input
	_isi_adim()
	match state:
		1: _state_spawn()
		2: _state_alive()
		3: _state_hit()
		4: _state_dying()
		5: _state_dead()
	match state:
		2:
			if tirman:
				if screen_pos().y >= 0xe0:
					kill("dusme")
			else:
				_apply_y_vel_check_bottom(); _check_landing()
		3, 4: _apply_y_vel(); _check_landing()
		5:
			if screen_pos().y < 0xe0:
				_apply_y_vel(); _check_landing()
	_update_visual()


func _update_visual() -> void:
	position = pos.floor()
	_update_ghosts()
	if sprite_code == 0 or state == 0:
		sprite.visible = false
		return
	var pal := index
	if invincible_timer > 0 and (Engine.get_physics_frames() >> 2) & 1:
		pal = 1
	Sprites.show(sprite, _anahtar(pal), facing_left)


## v1.8: running rows of the soldier looks (6 frames each, see
## araclar/grafik/oyuncu_asker.py) by the classic sprite code
const KOS_SATIR := {0x01: "n", 0x02: "n", 0x03: "n", 0x04: "n", 0x05: "n",
	0x06: "f", 0x07: "f", 0x08: "f", 0x09: "f", 0x0a: "f",
	0x0c: "u", 0x0d: "u", 0x0e: "u", 0x0f: "u", 0x10: "u",
	0x11: "d", 0x12: "d", 0x13: "d", 0x14: "d", 0x15: "d"}
## aim direction -> letter of the in-air aiming frames
const HAVA_NISAN := ["y", "u", "f", "d", "f", "f", "a", "f", "f", "d", "f", "u", "y"]


## Sprite key for the current frame in the chosen look (AYARLAR > KARAKTER).
func _anahtar(pal: int) -> String:
	var pre: String = Ayar.karakter_onek()
	if tirman:
		if pre == "pg":
			if recoil_timer > 0:
				return "pg_merdiven_ates_%d" % pal
			return "pg_merdiven_%d_%d" % [(tirman_adim / 8) % 4, pal]
		return "%s_18_%d" % [pre, pal]
	if pre == "p":
		return "p_%02x_%d" % [sprite_code, pal]
	var shooting := recoil_timer > 0
	if state == 2 and jump_status & 0x80 and surface != 4:
		return "%s_%s_%s_%d" % [pre, "ziplaa" if shooting else "zipla", HAVA_NISAN[clampi(aim_dir, 0, 12)], pal]
	var moving := (ctrl & (LEFT | RIGHT)) != 0
	if state == 2 and moving and jump_status == 0 and dash_timer == 0 and surface != 4 \
			and KOS_SATIR.has(sprite_code):
		var row: String = KOS_SATIR[sprite_code]
		if row == "f":
			shooting = true
		var kare := (kos_sayac / 5) % 8 if pre == "pg" else anim_frame % 6
		return "%s_%s_%s_%d_%d" % [pre, "kosa" if shooting else "kos", row, kare, pal]
	return "%s_%02x_%d" % [pre, sprite_code, pal]


# ------------------------------------------------------------ states ----

## state 1: drop in from the top of the screen
func _state_spawn() -> void:
	_init_attributes()
	level.before_respawn()
	pos.y = level.cam.y + 0x60
	pos.x = level.cam.x + 0x48 - (int(level.cam.x) & 0x0f) + (0x18 if no == 2 else 0)
	if _keep_life and level.safe_x >= 0:
		# pit rescue: back where the player last stood, a step away from the edge
		var back := clampf(level.safe_x - 20, level.cam.x + 0x18, level.cam.x + Level.VIEW.x - 0x20)
		if level.ground_below(back, pos.y) and _ici_bos(back):
			pos.x = back
	pos.x = _find_drop_in_x(pos.x)
	# v3.6 co-op: with a partner on screen, drop in beside them (the screen
	# may be far from where this player fell: up a tower, past a pit)
	var es: Player = null
	for o in level.oyuncular:
		if o != self and o.state == 2 and o.jump_status == 0:
			es = o
	if es:
		# beside them at the same height when nothing is in between, else
		# right where they stand
		var yan := -18.0 if no == 2 else 18.0
		var x := clampf(es.pos.x + yan, level.cam.x + 0x18, level.cam.x + Level.VIEW.x - 0x20)
		var bos := true
		for k in range(-16, 20, 4):
			for t in [0.25, 0.5, 0.75, 1.0]:
				if level.is_wall(lerpf(es.pos.x, x, t), es.pos.y + k):
					bos = false
		if not bos or level.bg_collision_code(x, es.pos.y + LANDING_TEST + 2) == 0:
			x = es.pos.x
		pos = Vector2(x, es.pos.y - 4.0)
		_partner_yaninda = true
	if _keep_life:
		_keep_life = false
	else:
		lives -= 1
		hp = hp_max
	new_life_timer = Ayar.d("dogus_koruma")
	if _partner_yaninda:
		# dropping into a fight beside the partner: a second longer shield
		new_life_timer += 60
		_partner_yaninda = false
	state = 2


func _init_attributes() -> void:
	vel = Vector2.ZERO
	jump_status = 0
	jump_input = 0
	surface = 0
	anim_frame = 0
	anim_timer = 0
	recoil_timer = 0
	facing_left = false
	dash_timer = 0
	dash_cool = 0
	dash_guard = 0
	air_dash_used = false
	_eridi = false
	tirman = false
	platform = null
	isi = 0.0
	isi_kilit = 0


## Drop-in X: the last X if there is ground below, else the first ground from
## the left. v1.9: not right at the edge of a pit (a player holding right
## while dropping in would drift into it): ground a little to the right too.
func _find_drop_in_x(x: float) -> float:
	if _safe_drop(x):
		return x
	var sx := 0x28 - (int(level.cam.x) & 0x0f)
	while sx < Level.VIEW.x - 0x20:
		if _safe_drop(level.cam.x + sx):
			return level.cam.x + sx
		sx += 0x10
	if _ici_bos(x) and level.ground_below(x, pos.y):
		return x
	sx = 0x28 - (int(level.cam.x) & 0x0f)
	while sx < Level.VIEW.x - 0x20:
		if _ici_bos(level.cam.x + sx) and level.ground_below(level.cam.x + sx, pos.y):
			return level.cam.x + sx
		sx += 0x10
	return x


func _safe_drop(x: float) -> bool:
	return _ici_bos(x) and level.ground_below(x, pos.y) and level.ground_below(x + 16, pos.y) \
		and level.ground_below(x + 30, pos.y) and level.ground_below(x - 8, pos.y)


## v4.0: the drop-in point itself is not inside a wall (in a shaft the top
## of the screen can be inside a pillar: the player got stuck in it).
func _ici_bos(x: float) -> bool:
	for k in [-14.0, -4.0, 6.0, 16.0]:
		var c: int = level.bg_collision_code(x, pos.y + k)
		if c >= 2 and c != 4:
			return false
	return true


## state 2: normal alive state
func _state_alive() -> void:
	if tirman:
		_tirmanma()
		return
	_handle_weapon_fire()
	_handle_movement()
	_calc_sprite()
	_set_aim_dir()
	_tirmanma_basla()


# ------------------------------------------------- v3.6: ladders, ropes --

## Up on a ladder / rope (or jumping into one while holding up) grabs it;
## down on the ground right above one climbs down onto it.
func _tirmanma_basla() -> void:
	if level.tirmanma.is_empty() or dash_timer > 0 or surface == 4 or state != 2:
		return
	var ayak := pos.y + LANDING_TEST
	var tut := false
	if ctrl & UP and (level.tirmanilir(pos.x, pos.y) or level.tirmanilir(pos.x, ayak - 10)):
		# not when just jumping up past the top of it
		tut = not (jump_status & 0x80 and vel.y < -1.5)
	elif ctrl & DOWN and jump_status == 0 and level.tirmanilir(pos.x, ayak + 8) \
			and not level.tirmanilir(pos.x, ayak - 2):
		tut = true
		pos.y += 8.0
	if not tut:
		return
	tirman = true
	pos.x = floorf(pos.x / 16.0) * 16.0 + 8.0
	vel = Vector2.ZERO
	jump_status = 0
	jump_input = 0
	surface = 0
	platform = null
	action_state = 0xff
	sprite_code = 0x18


## One frame on a ladder: up / down climbs, left / right turns, fire shoots
## sideways, jump lets go. Off the top onto the floor above, off the bottom
## onto the ground.
func _tirmanma() -> void:
	if new_life_timer > 0:
		new_life_timer -= 1
	if invincible_timer > 0:
		invincible_timer -= 1
	if recoil_timer > 0:
		recoil_timer -= 1
	if ctrl & LEFT:
		facing_left = true
	elif ctrl & RIGHT:
		facing_left = false
	aim_dir = nisan(0, facing_left, false, false)
	_handle_weapon_fire()
	action_state = 0xff
	sprite_code = 0x18
	if ctrl_diff & A:
		tirman = false
		vel.y = JUMP_VEL * 0.7
		jump_status = 0x80
		jump_input = ctrl & (LEFT | RIGHT)
		anim_frame = 0
		return
	var dy := 0.0
	if ctrl & UP:
		dy = -TIRMAN_HIZ
	elif ctrl & DOWN:
		dy = TIRMAN_HIZ
	var ayak := pos.y + LANDING_TEST
	# v3.7: a knock on every rung
	if dy != 0.0 and Engine.get_physics_frames() % 14 == 0:
		level.sound("ladder")
	if dy < 0.0:
		var bacak := ayak - 10.0
		if not level.tirmanilir(pos.x, bacak):
			# past the top of the ladder: climb on until the feet are on the
			# floor it leads to, then stand there
			var code: int = level.bg_collision_code(pos.x, bacak)
			if code != 0 and code != 4:
				var hedef: float = level.landing_y(pos.x, bacak, code, LANDING_TEST)
				if pos.y + dy <= hedef:
					tirman = false
					jump_status = 0
					vel = Vector2.ZERO
					pos.y = hedef
					surface = code
					return
			else:
				dy = 0.0          # the top of a rope in the open: hang there
		elif level.head_blocked(pos.x, pos.y - 10):
			dy = 0.0
	elif dy > 0.0:
		var code: int = level.bg_collision_code(pos.x, ayak + 1)
		if code != 0 and code != 1 and not level.tirmanilir(pos.x, ayak + 1):
			# solid ground under the feet: stand on it
			tirman = false
			_check_landing()
			return
		if not level.tirmanilir(pos.x, ayak - 10) and not level.tirmanilir(pos.x, ayak + 2):
			tirman = false
			_set_fall_from_ledge()
			return
	pos.y += dy
	if dy != 0.0:
		tirman_adim += 1


## state 3: hit, start falling back
func _state_hit() -> void:
	jump_status = 0x80
	vel.y = -2.25
	anim_frame = 0
	anim_timer = 6
	sprite_code = DEATH_SPRITES[0]
	_apply_x()
	state = 4


## state 4: falling back
func _state_dying() -> void:
	vel.x = -1.25 if not facing_left else 1.25
	if screen_pos().y >= 0xf0:
		sprite_code = 0
		_dead_on_ground()
		return
	vel.y += 0.125   # v4.0: knock-back fall
	if vel.y >= 4.0:
		vel.y = 4.0
	_animate_death()
	_apply_x()
	if surface != 0:
		_dead_on_ground()


func _dead_on_ground() -> void:
	vel = Vector2.ZERO
	state_timer = 0x60
	state = 5


## state 5: lying on the ground, then a new life or game over
func _state_dead() -> void:
	if _eridi:
		sprite_code = 0
	else:
		_animate_death()
	vel = Vector2.ZERO
	state_timer -= 1
	if state_timer > 0:
		return
	if lives <= 0:
		state = 0
		sprite_code = 0
		level.player_game_over(self)
		return
	if not Ayar.d("silah_kalir"):
		weapon = Weapon.REGULAR
		rapid = false
		dron_kaybet()
	state = 1


func _animate_death() -> void:
	anim_timer -= 1
	if anim_timer > 0:
		return
	anim_timer = 6
	anim_frame = min(anim_frame + 1, 5)
	sprite_code = DEATH_SPRITES[anim_frame]


## Hit by an enemy or a bullet (`cause` names what hit, for the test log)
func kill(cause := "") -> void:
	if state != 2 or new_life_timer > 0 or invincible_timer > 0:
		return
	var pit := cause in ["dusme", "lav", "asit"]   # lava and acid work like a pit
	if (dash_guard > 0 or submerged()) and not pit:
		return
	var fatal: bool = hp <= 1 or (pit and not Ayar.d("cukur_guvenli"))
	level.log_hit(self, cause, fatal)
	if not fatal:
		# armour: lose a heart, blink for a moment; a pit puts you back on screen
		hp -= 1
		new_life_timer = 90
		level.sound("player_hurt")
		if pit:
			_keep_life = true
			state = 1
		return
	if level.god_mode:
		# test mode: count the death, then respawn like after a real one
		# without using up a life
		lives += 1
		if not Ayar.d("silah_kalir"):
			weapon = Weapon.REGULAR
			rapid = false
			dron_kaybet()
		state = 1
		return
	tirman = false
	level.sound("player_death")
	if cause == "asit":
		# burnt up: nothing falls back, the steam rises, then a new life
		_eridi = true
		sprite_code = 0
		_dead_on_ground()
		return
	state = 3


# ---------------------------------------------------------- movement ----

## Walking, jumping, dropping through platforms
func _handle_movement() -> void:
	if surface == 4 and ctrl & DOWN:
		ctrl &= ~(LEFT | RIGHT)
	if new_life_timer > 0:
		new_life_timer -= 1
	if invincible_timer > 0:
		invincible_timer -= 1
	if dash_guard > 0:
		dash_guard -= 1
	if dash_cool > 0:
		dash_cool -= 1
	if jump_status == 0:
		air_dash_used = false
	if dash_timer > 0:
		_dash_step()
		return
	if ctrl_diff & DASH and _can_dash():
		_start_dash()
		return
	var lr := ctrl
	if jump_status == 0:
		if ctrl_diff & A:
			if (ctrl & 0x0f) == DOWN and surface == 1:
				# fall through a floating platform
				pos.y += 0x10
				_set_fall_from_ledge()
			elif (ctrl & 0x0f) == DOWN and Ayar.asagi_zipla_atil and _can_dash():
				# down + jump on solid ground: a dash (for pads without LB / RB)
				_start_dash()
				return
			else:
				vel.y = JUMP_VEL_WATER if surface == 4 else JUMP_VEL
				anim_frame = 0
				jump_status = 0x80
				jump_input = ctrl
			lr = _apply_gravity_and_air_control()
		else:
			var yh := yuruyus(surface, ctrl)
			if surface < 6 and level.buzda(pos.x, pos.y + LANDING_TEST):
				# v2.0: ice: speed builds up and dies away slowly
				vel.x = move_toward(vel.x, yh.x, BUZ_IVME if yh.x != 0.0 else BUZ_SURTUNME)
				vel.y = 0.0
			else:
				vel = yh
	else:
		lr = _apply_gravity_and_air_control()
	# @set_player_sprite_attr: face the pressed direction (right wins)
	if lr & RIGHT:
		facing_left = false
	elif lr & LEFT:
		facing_left = true
	_apply_x()


func _can_dash() -> bool:
	if dash_cool > 0 or surface == 4:
		return false
	return jump_status == 0 or not air_dash_used


func _start_dash() -> void:
	if ctrl & RIGHT:
		dash_dir = 1.0
	elif ctrl & LEFT:
		dash_dir = -1.0
	else:
		dash_dir = -1.0 if facing_left else 1.0
	facing_left = dash_dir < 0
	dash_timer = ATIL_SURE
	dash_guard = ATIL_KORUMA
	if jump_status != 0:
		air_dash_used = true
		# an air dash flies level; gravity starts again when it ends
		jump_status = 0x80
	vel = Vector2.ZERO
	level.sound("dash")
	_dash_step()


## One frame of a dash: straight sideways, stopped by walls and the screen
## edges, leaving after-images.
func _dash_step() -> void:
	dash_timer -= 1
	vel.y = 0.0
	vel.x = ATIL_HIZ * dash_dir
	var ty := pos.y + (4 if jump_status == 0 else 8)
	var left := ATIL_HIZ
	while left > 0.0:
		var dx := minf(1.0, left) * dash_dir
		if level.wall_in_range(pos.x + 10.0 * dash_dir + dx, ty):
			break
		var sx: float = pos.x + dx - level.cam.x
		if sx < 0x14 or sx >= Level.VIEW.x - 0x14:
			break
		pos.x += dx
		left -= 1.0
	if dash_timer % 3 == 0:
		_leave_ghost()
	if dash_timer <= 0:
		dash_cool = ATIL_BEKLEME
		vel.x = 0.0
		jump_input = ctrl & (LEFT | RIGHT)


func _leave_ghost() -> void:
	for g in ghosts:
		if g[1] <= 0:
			var s: Sprite2D = g[0]
			s.region_rect = sprite.region_rect
			s.offset = sprite.offset
			s.flip_h = sprite.flip_h
			s.global_position = global_position
			s.visible = sprite.visible
			g[1] = 12
			return


func _update_ghosts() -> void:
	for g in ghosts:
		var s: Sprite2D = g[0]
		if g[1] > 0:
			g[1] -= 1
			s.modulate = Color(0.45, 0.95, 1.6, g[1] / 16.0)
		s.visible = g[1] > 0


func _apply_gravity_and_air_control() -> int:
	var k: float = level.yercekimi_k(pos.x)
	vel.y += GRAVITY * k
	var en_cok := MAX_FALL if k >= 1.0 else MAX_FALL * 0.7
	if vel.y >= en_cok:
		vel.y = en_cok
	if ctrl & (LEFT | RIGHT):
		jump_input = ctrl & (LEFT | RIGHT)
	vel.x = 1.0 if jump_input & RIGHT else (-1.0 if jump_input & LEFT else 0.0)
	return jump_input


## Horizontal move, stopped by walls and the screen edges
func _apply_x() -> void:
	if vel.x != 0.0:
		var ty := pos.y + (4 if jump_status == 0 else 8)
		var tx := pos.x + (10 if vel.x > 0 else -10)
		if level.wall_in_range(tx, ty):
			vel.x = 0.0
	if vel.x == 0.0:
		return
	var sx := floori(pos.x - level.cam.x)
	if vel.x < 0 and sx < 0x14:
		return
	if vel.x > 0 and sx >= Level.VIEW.x - 0x14:
		return
	pos.x += vel.x


func _set_fall_from_ledge() -> void:
	jump_status = 0x40
	jump_input = ctrl


## Falling off the bottom of the screen kills
func _apply_y_vel_check_bottom() -> void:
	if screen_pos().y >= 0xe0:
		new_life_timer = 0
		invincible_timer = 0
		kill("dusme")
		return
	_apply_y_vel()


## apply_y_vel: moving up stops under a ceiling (velocity keeps decaying)
func _apply_y_vel() -> void:
	if vel.y == 0.0:
		return
	if vel.y < 0:
		if level.head_blocked(pos.x, pos.y - 10):
			return
		if screen_pos().y < 0x12 and not level.can_scroll_up():
			return
	pos.y += vel.y


## Stand on whatever is under the feet (ground, platform, slope, water)
func _check_landing() -> void:
	surface = 0
	if jump_status & 0x80 and floori(vel.y) <= 0:
		platform = null
		return
	# v3.6: lifts, moving platforms and conveyor belts
	var pl = level.platform_bul(pos.x, pos.y + LANDING_TEST, vel.y) if not level.platformlar.is_empty() else null
	if pl:
		if jump_status != 0:
			level.sound("land")
		surface = 1
		jump_status = 0
		jump_input = 0
		vel.y = 0.0
		pos.y = pl.ust + 3.0 - LANDING_TEST
		var tas: float = pl.dx + pl.itme
		if tas != 0.0 and not level.wall_in_range(pos.x + signf(tas) * 10.0, pos.y + 4):
			var sx: float = pos.x + tas - level.cam.x
			if sx >= 0x10 and sx < Level.VIEW.x - 0x10:
				pos.x += tas
		platform = pl
		return
	platform = null
	var tx := pos.x
	var ty := pos.y + LANDING_TEST
	var code: int = level.bg_collision_code(tx, ty)
	surface = code
	if code == 0:
		if jump_status == 0:
			_set_fall_from_ledge()
		return
	if jump_status != 0 and code != 4:
		level.sound("land")
	jump_status = 0
	jump_input = 0
	vel.y = 0.0
	pos.y = level.landing_y(tx, ty, code, LANDING_TEST)


# ----------------------------------------------------------- sprite ----

## Picks the animation frame (sprite code) for the current pose
func _calc_sprite() -> void:
	action_state = 0xff
	if recoil_timer > 0:
		recoil_timer -= 1
	var code := 0
	if surface == 4:
		action_state = 0x7f
		var y := 2 if ctrl & DOWN else 0
		if recoil_timer > 0 and y == 0:
			y = 4
			if ctrl & UP:
				y = 6 if ctrl & (LEFT | RIGHT) else 5
		code = WATER_TBL[y]
	elif jump_status & 0x80:
		action_state = 0x1f
		anim_timer += 1
		if anim_timer >= 5:
			anim_timer = 0
			anim_frame += 1
			if anim_frame >= 4:
				anim_frame = 0
		code = 0x1a + anim_frame
	elif dash_timer > 0:
		code = SPRITE_TBL[3]
	elif jump_status & 0x40:
		code = 0x01
	else:
		if ctrl & (LEFT | RIGHT):
			kos_sayac += 1
			anim_timer += 1
			if anim_timer >= 6:
				anim_timer = 0
				anim_frame += 1
				if anim_frame >= 6:
					anim_frame = 0
		else:
			anim_timer = 0
			anim_frame = 2
		var moving := (ctrl & (LEFT | RIGHT)) != 0
		if ctrl & (DOWN | UP):
			var base := 0x0c if ctrl & DOWN else 0x06
			if moving:
				code = SPRITE_TBL[base + anim_frame]
			else:
				var s := 0 if ctrl & DOWN else 2
				if ctrl & DOWN:
					if surface >= 6:
						action_state = 0x5f
						s = 4
					else:
						action_state = 0x3f
				if recoil_timer > 0:
					s += 1
				code = PRONE_UP_TBL[s]
		elif recoil_timer > 0:
			code = SPRITE_TBL[0x12 + anim_frame] if moving else 0x0b
		else:
			code = SPRITE_TBL[anim_frame] if moving else SPRITE_TBL[0x12 + anim_frame]
	# set_player_sprite: blink while the new life invincibility lasts
	if new_life_timer > 0 and Engine.get_physics_frames() & 1:
		code = 0
	sprite_code = code


## Aim direction from the d-pad
func _set_aim_dir() -> void:
	aim_dir = nisan(ctrl, facing_left, (jump_status & 0x80) != 0, surface >= 6)


## v4.0: the walking velocity on a surface for the pressed buttons: along
## the flat, or along a slope (surfaces 6-8 rise to the right, 9-11 fall).
static func yuruyus(yuzey: int, tuslar: int) -> Vector2:
	var yon := 1.0 if tuslar & RIGHT else (-1.0 if tuslar & LEFT else 0.0)
	if yon == 0.0:
		return Vector2.ZERO
	if yuzey >= 6 and yuzey <= 0x0b:
		var yukselir := yuzey <= 8          # going right climbs
		var dy := -EGIM_YURU * EGIM_ORAN * yon * (1.0 if yukselir else -1.0)
		return Vector2(EGIM_YURU * yon, dy)
	return Vector2(YURU * yon, 0.0)


## v4.0: the aim (0..12, see PlayerBullet.AIMS) for the pressed d-pad: up,
## up-diagonal, ahead, down-diagonal, lying (on a slope / flat), down in
## the air; 7..12 are the same facing left.
static func nisan(tuslar: int, sola: bool, havada: bool, egimde: bool) -> int:
	var yukari := (tuslar & UP) != 0
	var asagi := (tuslar & DOWN) != 0
	var yatay := (tuslar & (LEFT | RIGHT)) != 0
	var i := 2
	if yukari and asagi:
		i = 2
	elif asagi and yatay:
		i = 3
	elif asagi:
		i = 6 if havada else (4 if egimde else 5)
	elif yukari:
		i = 1 if yatay else 0
	return 12 - i if sola else i


# ----------------------------------------------------------- weapons ----

## Fires the current weapon
func _handle_weapon_fire() -> void:
	if surface == 4 and ctrl & DOWN:
		return
	if isi_kilit > 0:
		if ctrl_diff & B:
			_isi_bosalt_dene()
		return
	match weapon:
		Weapon.M:
			if ctrl & B:
				m_fire_delay -= 1
				if m_fire_delay >= 0:
					return
				m_fire_delay = 6
				_create_bullets()
			else:
				m_fire_delay = 0
		Weapon.L:
			if ctrl & B and level.player_bullet_count(self) == 0:
				_create_bullets()
			elif ctrl_diff & B:
				level.clear_player_bullets(self)
				_create_bullets()
		_:
			if ctrl_diff & B:
				oto_ates = OTO_ARA[weapon]
				_create_bullets()
			elif (Ayar.otomatik_ates or ctrl & TURBO) and ctrl & B:
				# v2.0 turbo: holding fire keeps firing at the weapon's own pace
				oto_ates -= 1
				if oto_ates <= 0:
					oto_ates = OTO_ARA[weapon]
					_create_bullets()


## Frames between autofire shots, by weapon (REGULAR, M, S, L, F, G, R).
const OTO_ARA := [6, 6, 10, 10, 10, 12, 20]
## Bullets on screen at most, by weapon.
const MERMI_SINIR := [4, 6, 10, 5, 2, 3, 2]


func _create_bullets() -> void:
	if isi_kilit > 0:
		return
	recoil_timer = 0x11 if surface == 4 or ctrl & (LEFT | RIGHT) else 0x05
	var on_incline := weapon != Weapon.S and surface >= 6 and surface <= 0x0b
	var count := 5 if weapon == Weapon.S or weapon == Weapon.L else 1
	var limit: int = MERMI_SINIR[weapon]
	for i in count:
		if level.player_bullet_count(self) >= limit:
			break
		level.spawn_player_bullet(self, i, on_incline)
	_isi_ekle()
	if dron and is_instance_valid(dron):
		dron.ates()


# ------------------------------------------------------- v4.0: heat ----
## heat added by one shot / volley, by weapon (REGULAR, M, S, L, F, G, R)
const ISI_ATIS := [1.6, 1.2, 2.8, 4.0, 2.2, 2.8, 4.5]
const ISI_KIZGIN := 65.0      # above this the shots burn hotter
const ISI_SOGUMA := 0.55      # per frame once the gun has rested a moment
const ISI_ATISTA := 0.1       # per frame while still firing
const ISI_DINLEN := 16        # frames after a shot before it cools fast
const ISI_KILIT := 96         # frames locked after overheating
const ISI_CEZA := 30          # a missed vent locks it this much longer
const ISI_DALGA := 60.0       # the vent blast's reach (px)


func isi_acik() -> bool:
	return Ayar.isi_sistemi


func kizgin() -> bool:
	return isi_acik() and isi >= ISI_KIZGIN and isi_kilit == 0


## Where the marker is on the bar while locked (0..1).
func isi_isaret() -> float:
	return clampf(1.0 - float(isi_kilit) / float(maxi(1, isi_kilit_bas)), 0.0, 1.0)


func _isi_adim() -> void:
	if not isi_acik() or state != 2:
		isi = 0.0
		isi_kilit = 0
		return
	if isi_kilit > 0:
		isi_kilit -= 1
		if Engine.get_physics_frames() % 5 == 0:
			Parcacik.duman(pos + Vector2(-9.0 if facing_left else 9.0, -2), 1)
		if isi_kilit == 0:
			isi = 70.0                  # cooled down a little, still hot
			_son_atis = 0
			level.sound("lift_stop")
		return
	_son_atis += 1
	isi = maxf(0.0, isi - (ISI_SOGUMA if _son_atis > ISI_DINLEN else ISI_ATISTA))


func _isi_ekle() -> void:
	if not isi_acik():
		return
	_son_atis = 0
	isi += ISI_ATIS[weapon]
	if isi >= 100.0:
		isi = 100.0
		isi_kilit = ISI_KILIT
		isi_kilit_bas = ISI_KILIT
		isi_denendi = false
		var a := randf_range(0.32, 0.62)
		isi_pencere = Vector2(a, a + 0.16)
		level.sound("overheat")
		level.popup("AŞIRI ISINDI!", pos + Vector2(0, -38), Color("ff8a50"))


## Fire pressed while locked: in the window it vents (a blast), else it
## stays locked longer.
func _isi_bosalt_dene() -> void:
	if isi_denendi:
		return
	isi_denendi = true
	var m := isi_isaret()
	if m >= isi_pencere.x and m <= isi_pencere.y:
		isi = 0.0
		isi_kilit = 0
		_son_atis = 99
		isi_bosaltti = true
		level.isi_dalgasi(self, ISI_DALGA)
		level.popup("SOĞUTMA DALGASI!", pos + Vector2(0, -38), Color("8ae0ff"))
	else:
		isi_kilit += ISI_CEZA
		isi_kilit_bas += ISI_CEZA
		level.sound("hit")


## v2.0: the helper drone (D capsule) - lost when the player dies.
func dron_al() -> void:
	if dron and is_instance_valid(dron):
		return
	dron = YardimciDron.new()
	dron.kur(level, self)


func dron_kaybet() -> void:
	if dron and is_instance_valid(dron):
		dron.git()
	dron = null
