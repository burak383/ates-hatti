## Test bot (v1.9.3): a copy of the player's movement (player.gd, state 2:
## walking, slopes, jumping, air control, the dash, dropping through
## platforms, water, lava and acid) that runs without touching the real
## player. The bot tries a jump here first, frame by frame, and only does it
## when the copy lands where it should.
##
## Keep in step with player.gd: if the player's movement changes, change it
## here too (the bot reports "FİZİK FARKI" when the real player ends up
## somewhere else than this copy said).
class_name BotFizik
extends RefCounted

const A := Player.A
const DOWN := Player.DOWN
const LEFT := Player.LEFT
const RIGHT := Player.RIGHT
const DASH := Player.DASH
const LR := Player.LEFT | Player.RIGHT

var lv                       # the Level
var x := 0.0
var y := 0.0
var vx := 0.0
var vy := 0.0
var js := 0                  # jump_status: 0 on the ground, 0x80 jumping, 0x40 falling
var ji := 0                  # jump_input: the direction kept in the air
var surface := 0
var ctrl := 0
var yuz_sol := false         # facing left
var dash_timer := 0
var dash_dir := 1.0
var dash_cool := 0
var air_dash_used := false
var olum := ""               # "" alive, else what killed it: dusme, lav, asit
## Camera (cam_x < 0: no camera, the screen edges are ignored - planning)
var cam_x := -1.0
var cam_y := 0.0
var cam_max := INF           # level.cam_max_x (a boss holds the camera)
var duraklar := PackedVector2Array()   # level.camera_stops
var asagi_kayar := true      # the camera follows the player down
var kare := 0
var iz_tut := false          # keep every frame's position in `iz`
var iz := PackedVector2Array()


func kur(level, px: float, py: float) -> BotFizik:
	lv = level
	x = px
	y = py
	return self


## The real player's state (and the camera with it).
func oyuncudan(level, p, kamerali := true) -> BotFizik:
	lv = level
	x = p.pos.x
	y = p.pos.y
	vx = p.vel.x
	vy = p.vel.y
	js = p.jump_status
	ji = p.jump_input
	surface = p.surface
	ctrl = p.ctrl
	yuz_sol = p.facing_left
	dash_timer = p.dash_timer
	dash_dir = p.dash_dir
	dash_cool = p.dash_cool
	air_dash_used = p.air_dash_used
	if kamerali:
		cam_x = level.cam.x
		cam_y = level.cam.y
		asagi_kayar = level.allow_scroll_down
		cam_max = level.cam_max_x
		duraklar = level.camera_stops
	return self


func kopya() -> BotFizik:
	var k := BotFizik.new()
	k.lv = lv
	k.x = x
	k.y = y
	k.vx = vx
	k.vy = vy
	k.js = js
	k.ji = ji
	k.surface = surface
	k.ctrl = ctrl
	k.yuz_sol = yuz_sol
	k.dash_timer = dash_timer
	k.dash_dir = dash_dir
	k.dash_cool = dash_cool
	k.air_dash_used = air_dash_used
	k.olum = olum
	k.cam_x = cam_x
	k.cam_y = cam_y
	k.cam_max = cam_max
	k.duraklar = duraklar
	k.asagi_kayar = asagi_kayar
	k.kare = kare
	return k


func yerde() -> bool:
	return js == 0 and olum == ""


# --------------------------------------------------------- one frame ----

func adim(inp: int) -> void:
	if olum != "":
		return
	kare += 1
	var diff := inp & ~ctrl
	ctrl = inp
	_hareket(diff)
	# _apply_y_vel_check_bottom
	if cam_x >= 0:
		if y - cam_y >= 0xe0:
			olum = "dusme"
			return
	elif y >= lv.level_size.y + 8:
		olum = "dusme"
		return
	_y_hiz()
	_inis()
	# level.gd after player.step: lava and acid
	if lv.lav_mi(Vector2(x, y + 0x15 - 13)):
		olum = "lav"
		return
	if lv.asit and surface == 4:
		olum = "asit"
		return
	if cam_x >= 0:
		_kamera()
	if iz_tut:
		iz.append(Vector2(x, y))


func _hareket(diff: int) -> void:
	if surface == 4 and ctrl & DOWN:
		ctrl &= ~LR
	if dash_cool > 0:
		dash_cool -= 1
	if js == 0:
		air_dash_used = false
	if dash_timer > 0:
		_dash_adim()
		return
	if diff & DASH and _atilabilir():
		_atil()
		return
	var lr := ctrl
	if js == 0:
		if diff & A:
			if (ctrl & 0x0f) == DOWN and surface == 1:
				y += 0x10
				js = 0x40
				ji = ctrl
			elif (ctrl & 0x0f) == DOWN and Ayar.asagi_zipla_atil and _atilabilir():
				_atil()
				return
			else:
				vy = Player.JUMP_VEL_WATER if surface == 4 else Player.JUMP_VEL
				js = 0x80
				ji = ctrl
			lr = _hava()
		else:
			var r := 0x04
			var l := 0x08
			if surface >= 6 and surface <= 0x0b:
				r = Player.INCLINE_RIGHT_IDX[surface - 6]
				l = Player.INCLINE_LEFT_IDX[surface - 6]
			var idx := 0
			if ctrl & RIGHT:
				idx = r
			elif ctrl & LEFT:
				idx = l
			if surface < 6 and lv.buzda(x, y + Player.LANDING_TEST):
				var hedef: float = Player.VEL_TBL[idx]
				vx = move_toward(vx, hedef, Player.BUZ_IVME if hedef != 0.0 else Player.BUZ_SURTUNME)
				vy = 0.0
			else:
				vx = Player.VEL_TBL[idx]
				vy = Player.VEL_TBL[idx + 2]
	else:
		lr = _hava()
	if lr & RIGHT:
		yuz_sol = false
	elif lr & LEFT:
		yuz_sol = true
	_x_hiz()


func _hava() -> int:
	var k: float = lv.yercekimi_k(x)
	vy += Player.GRAVITY * k
	var en_cok := Player.MAX_FALL if k >= 1.0 else Player.MAX_FALL * 0.7
	if vy >= en_cok:
		vy = en_cok
	if ctrl & LR:
		ji = ctrl & LR
	vx = 1.0 if ji & RIGHT else (-1.0 if ji & LEFT else 0.0)
	return ji


func _x_hiz() -> void:
	if vx != 0.0:
		var ty := y + (4.0 if js == 0 else 8.0)
		var tx := x + (10.0 if vx > 0 else -10.0)
		if lv.wall_in_range(tx, ty):
			vx = 0.0
	if vx == 0.0:
		return
	if cam_x >= 0:
		var sx := floori(x - cam_x)
		if vx < 0 and sx < 0x14:
			return
		if vx > 0 and sx >= Level.VIEW.x - 0x14:
			return
	x += vx


func _y_hiz() -> void:
	if vy == 0.0:
		return
	if vy < 0:
		if lv.head_blocked(x, y - 10):
			return
		if cam_x >= 0:
			if y - cam_y < 0x12 and cam_y <= 0:
				return
		elif y < 0x12:
			return
	y += vy


func _inis() -> void:
	surface = 0
	if js & 0x80 and floori(vy) <= 0:
		return
	var ty := y + Player.LANDING_TEST
	var code: int = lv.bg_collision_code(x, ty)
	surface = code
	if code == 0:
		if js == 0:
			js = 0x40
			ji = ctrl
		return
	js = 0
	ji = 0
	vy = 0.0
	y = lv.landing_y(x, ty, code, Player.LANDING_TEST)


func _atilabilir() -> bool:
	if dash_cool > 0 or surface == 4:
		return false
	return js == 0 or not air_dash_used


func _atil() -> void:
	if ctrl & RIGHT:
		dash_dir = 1.0
	elif ctrl & LEFT:
		dash_dir = -1.0
	else:
		dash_dir = -1.0 if yuz_sol else 1.0
	yuz_sol = dash_dir < 0
	dash_timer = Player.ATIL_SURE
	if js != 0:
		air_dash_used = true
		js = 0x80
	vx = 0.0
	vy = 0.0
	_dash_adim()


func _dash_adim() -> void:
	dash_timer -= 1
	vy = 0.0
	vx = Player.ATIL_HIZ * dash_dir
	var ty := y + (4.0 if js == 0 else 8.0)
	var left := Player.ATIL_HIZ
	while left > 0.0:
		var dx := minf(1.0, left) * dash_dir
		if lv.wall_in_range(x + 10.0 * dash_dir + dx, ty):
			break
		if cam_x >= 0:
			var sx: float = x + dx - cam_x
			if sx < 0x14 or sx >= Level.VIEW.x - 0x14:
				break
		x += dx
		left -= 1.0
	if dash_timer <= 0:
		dash_cool = Player.ATIL_BEKLEME
		vx = 0.0
		ji = ctrl & LR


## level.gd _update_camera, horizontally (the bot only needs where the
## screen's edges are) and vertically.
func _kamera() -> void:
	var sx := x - cam_x
	if sx > Level.TAKIP_X:
		var limit := maxf(cam_max, cam_x)
		for st in duraklar:
			var kenar := st.x + Level.VIEW.x - 0x20
			if cam_x <= st.x and x < st.y and (x < kenar or js != 0):
				limit = minf(limit, st.x)
		cam_x = minf(x - Level.TAKIP_X, limit)
	var sy := y - cam_y
	if sy < 0x60:
		cam_y = maxf(0.0, y - 0x60)
	elif sy > 0xa0 and asagi_kayar:
		cam_y = y - 0xa0


# ------------------------------------------------------------ helpers ----

## Plays an input plan: [[frame, bits], ...] (bits held from that frame on)
## until it lands (after leaving the ground), dies or `en_cok` frames pass.
## Returns the number of frames used (-1 if it never landed).
func oyna(plan: Array, en_cok := 200, havada_bitir := false) -> int:
	var i := 0
	var bits := 0
	var havalandi := js != 0
	for f in en_cok:
		while i < plan.size() and plan[i][0] <= f:
			bits = plan[i][1]
			i += 1
		adim(bits)
		if olum != "":
			return -1
		if js != 0:
			havalandi = true
		elif havalandi and f > 0:
			return f + 1
		if havada_bitir and havalandi and js == 0:
			return f + 1
	return -1
