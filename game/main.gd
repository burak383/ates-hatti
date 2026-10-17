## Boot and game flow: title screen -> levels in order -> ending.
##
## Levels are res://levels/bolum1.tscn, bolum2.tscn, ... A text level
## (bolumN.txt, see levels/OKU_BENI.txt) placed in a "bolumler" folder next
## to the game is built at start-up and replaces / adds level N, so new
## levels can be made with nothing but a text editor.
##
## Options (after "--"): --bolum N (start at level N), --god, --sessiz,
## --windowed, --bolum-yap (rebuild levels/*.tscn from the .txt files and quit)
## Test options: --input FILE (lines "FRAME A+RIGHT", "-" releases),
## --frames N (quit), --shots DIR --shot-every N, --trace FILE.
extends Node

const ACTIONS := {
	"right": Player.RIGHT, "left": Player.LEFT, "down": Player.DOWN, "up": Player.UP,
	"start": Player.START, "select": Player.SELECT, "fire": Player.B, "jump": Player.A,
	"dash": Player.DASH,
}
## Default gamepad buttons (SDL / Xbox layout): A or Y jump, X or B fire,
## LB or RB (or a trigger) dash.
const DEFAULT_PAD := {"jump": [0, 3], "fire": [2, 1], "start": [6], "select": [4], "dash": [9, 10]}
const BuilderScript := preload("res://addons/bolum_araci/bolum_yapici.gd")
const SURUM := "v1.3.1"
const W := Level.VIEW.x
const ORTA := Level.VIEW.x / 2

var level: Level
var levels: Array = []          # [{"n": 1, "scene": PackedScene or "txt": path}]
var level_i := 0
var carry := {}
var resume := {}               # last checkpoint: {"level": index, "x": flag x}
var continues := 3
var screen: Node = null         # title / game over / ending screen
var args := {}
var script_steps: Array = []
var script_next := 0
var script_held := 0
var prev_input := 0
var frames_limit := -1
var shot_dir := ""
var shot_every := 0
var frame := 0
var trace_file: FileAccess
var pilot: TestPilotu
var hit_log: FileAccess


func _ready() -> void:
	args = _parse_args()
	_setup_input()
	if not OS.has_feature("editor") and not args.has("windowed") and not args.has("input"):
		get_window().mode = Window.MODE_FULLSCREEN
	if args.has("bolum-yap"):
		print(BuilderScript.build_all())
		get_tree().quit()
		return
	_find_levels()
	continues = int(Ayar.d("devam"))
	if args.has("bolum"):
		level_i = clampi(int(args.bolum) - 1, 0, max(levels.size() - 1, 0))
		_start_level()
	else:
		_show_title()


func _parse_args() -> Dictionary:
	var out := {}
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i < a.size():
		var k := a[i].trim_prefix("--")
		if k in ["input", "frames", "shots", "shot-every", "trace", "bolum", "x", "otopilot", "vurulma-log", "beceri", "pencere-resmi"] and i + 1 < a.size():
			out[k] = a[i + 1]
			i += 1
		else:
			out[k] = true
		i += 1
	if out.has("input"):
		_load_script(out.input)
	if out.has("trace"):
		trace_file = FileAccess.open(out.trace, FileAccess.WRITE)
		trace_file.store_line("frame,px,py,camx,camy,surface,jump,state")
	if out.has("frames"):
		frames_limit = int(out.frames)
	if out.has("otopilot"):
		pilot = TestPilotu.new(int(out.otopilot), float(out.get("beceri", "0.5")))
		pilot.dash_use = not out.has("atilsiz")
	if out.has("vurulma-log"):
		hit_log = FileAccess.open(out["vurulma-log"], FileAccess.WRITE)
	if out.has("shots"):
		shot_dir = out.shots
		shot_every = int(out.get("shot-every", "60"))
		DirAccess.make_dir_recursive_absolute(shot_dir)
	return out


# ------------------------------------------------------------- levels ----

func _level_number(file: String) -> int:
	return int(file.get_basename().trim_prefix("bolum"))


func _find_levels() -> void:
	var by_n := {}
	for f in ResourceLoader.list_directory("res://levels"):
		f = f.trim_suffix(".remap")
		if f.begins_with("bolum") and f.get_extension() == "tscn":
			by_n[_level_number(f)] = {"scene": "res://levels/" + f}
	var ext := OS.get_executable_path().get_base_dir().path_join("bolumler")
	if not OS.has_feature("editor") and DirAccess.dir_exists_absolute(ext):
		for f in DirAccess.get_files_at(ext):
			if f.begins_with("bolum") and f.get_extension() == "txt":
				by_n[_level_number(f)] = {"txt": ext.path_join(f)}
	var keys := by_n.keys()
	keys.sort()
	for n in keys:
		if n > 0:
			var d: Dictionary = by_n[n]
			d["n"] = n
			levels.append(d)


func _make_level() -> Level:
	var d: Dictionary = levels[level_i]
	if d.has("txt"):
		var b = BuilderScript.new()
		var root = b.make(d.txt)
		if root == null:
			push_error("bölüm okunamadı: %s" % ", ".join(b.errors))
			return null
		return root
	return (load(d.scene) as PackedScene).instantiate()


func _start_level() -> void:
	_clear_screen()
	if level:
		level.queue_free()
		level = null
	if levels.is_empty():
		_message_screen("BÖLÜM BULUNAMADI", "levels/bolum1.tscn yok")
		return
	level = _make_level()
	if level == null:
		_message_screen("BÖLÜM %d OKUNAMADI" % levels[level_i].n, "bolum dosyasini kontrol et")
		return
	level.carry = carry
	if args.has("x"):
		level.test_start_x = float(args.x)
		args.erase("x")
	elif resume.get("level", -1) == level_i:
		level.test_start_x = float(resume.x) - 0x48
	level.checkpoint.connect(func(x): resume = {"level": level_i, "x": x})
	level.input_source = _read_input
	if levels[level_i].n == 1 and not resume.has("x"):
		level.ipucu = "KAÇIŞ: C / LB-RB / AŞAĞI+ZIPLA = ATIL"
	level.finished.connect(_on_finished)
	if hit_log:
		hit_log.store_line("#bolum,%d" % levels[level_i].n)
		level.hit_log = hit_log
	add_child(level)


func _on_finished(result: String) -> void:
	if result == "menu":
		_show_title()
		return
	if result == "clear":
		carry = level.state_for_next()
		resume = {}
		if level_i + 1 < levels.size():
			Ayar.bolum_acildi(levels[level_i + 1].n)
		await _wait_frames(300)
		level_i += 1
		if level_i >= levels.size():
			_ending()
		else:
			_start_level()
	else:
		await _wait_frames(150)
		_game_over()


func _wait_frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


# ------------------------------------------------------------ screens ----

func _clear_screen() -> void:
	if screen:
		screen.queue_free()
		screen = null


func _backdrop() -> Node2D:
	var n := Node2D.new()
	for l in [["gok", 0], ["daglar", 118], ["tepeler", 150]]:
		var path := "res://assets/bg/%s.png" % l[0]
		if ResourceLoader.exists(path):
			var s := Sprite2D.new()
			s.texture = load(path)
			s.centered = false
			s.region_enabled = true
			s.region_rect = Rect2(0, 0, W, s.texture.get_height())
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			s.position = Vector2(0, l[1])
			n.add_child(s)
	return n


func _text(parent: Node, t: String, pos: Vector2, color := Color.WHITE, scale := 1) -> Yazi:
	var y := Yazi.new()
	y.text = t
	y.position = pos
	y.color = color
	y.olcek = scale
	y.hiza = Yazi.Hiza.ORTA
	parent.add_child(y)
	return y


const ZORLUK_ACIKLAMA := [
	"HER CANDA 3 VURUŞ, ÇUKUR ÖLDÜRMEZ,\nSİLAH GİTMEZ, SINIRSIZ DEVAM",
	"KLASİK: TEK VURUŞTA CAN GİDER,\n3 DEVAM HAKKI",
	"HIZLI MERMİLER, GÜÇLÜ PATRON,\nTEK DEVAM HAKKI",
]


func _show_title() -> void:
	_clear_screen()
	if level:
		level.queue_free()
		level = null
	var root := Node2D.new()
	root.add_child(_backdrop())
	var logo := Sprite2D.new()
	logo.texture = load("res://assets/baslik.png")
	logo.position = Vector2(ORTA, 56)
	root.add_child(logo)
	# the hero on a rock, watching the sunset
	var hero := Sprites.make_sprite()
	hero.position = Vector2(ORTA, 182)
	root.add_child(hero)
	Sprites.show(hero, "p_08_0")
	var floor := ColorRect.new()
	floor.color = Color("1f3c3e")
	floor.position = Vector2(0, 201)
	floor.size = Vector2(W, 39)
	root.add_child(floor)
	var row_z := _text(root, "", Vector2(ORTA, 108))
	var row_b := _text(root, "", Vector2(ORTA, 121))
	var info := _text(root, "", Vector2(ORTA, 136), Color("c8b8e8"))
	var press := _text(root, "START'A BAS", Vector2(ORTA, 210), Color("fff2a0"))
	_text(root, "YUKARI/AŞAĞI: SEÇ  SOL/SAĞ: DEĞİŞTİR", Vector2(ORTA, 226), Color("a890d0"))
	var ver := _text(root, SURUM, Vector2(W - 6, 4), Color("8070a0"))
	ver.hiza = Yazi.Hiza.SAG
	screen = root
	add_child(root)
	Ses.song("baslik")
	carry = {}
	resume = {}
	# levels that can be picked: up to the highest one reached
	var pickable := 0
	for i in levels.size():
		if levels[i].n <= Ayar.acik_bolum:
			pickable = i
	level_i = clampi(level_i, 0, pickable)
	var row := 0
	var held := _read_input()   # buttons still down from the previous screen don't count
	while true:
		var bold := Color("fff2a0")
		row_z.text = ("> " if row == 0 else "  ") + "ZORLUK: < %s >" % Ayar.ad()
		row_z.color = bold if row == 0 else Color.WHITE
		var n: int = levels[level_i].n if not levels.is_empty() else 1
		row_b.text = ("> " if row == 1 else "  ") + "BÖLÜM: < %d >" % n
		row_b.color = bold if row == 1 else Color.WHITE
		row_b.visible = pickable > 0
		info.text = ZORLUK_ACIKLAMA[Ayar.zorluk]
		await get_tree().physics_frame
		if screen != root:
			return
		press.visible = (frame >> 4) & 1 == 0
		var now := _read_input()
		var hit := now & ~held
		held = now
		if hit & (Player.UP | Player.DOWN) and pickable > 0:
			row = 1 - row
			Ses.play("menu")
		var step := (1 if hit & Player.RIGHT else 0) - (1 if hit & Player.LEFT else 0)
		if hit & Player.SELECT:
			step = 1
			row = 0
		if step != 0:
			if row == 0:
				Ayar.zorluk = wrapi(Ayar.zorluk + step, 0, Ayar.ADLAR.size())
			else:
				level_i = wrapi(level_i + step, 0, pickable + 1)
			Ses.play("menu")
		if hit & Player.START:
			Ayar.kaydet()
			continues = int(Ayar.d("devam"))
			Ses.play("start")
			Ses.stop_song()
			for i in 40:
				press.visible = (i >> 2) & 1 == 0
				await get_tree().physics_frame
			_start_level()
			return


func _game_over() -> void:
	var root := Node2D.new()
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.08, 0.85)
	dim.size = Level.VIEW
	root.add_child(dim)
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.add_child(root)
	_text(root, "OYUN BİTTİ", Vector2(ORTA, 80), Color("ff6a5a"), 2)
	var score: int = level.score if level else 0
	_text(root, "PUAN %d" % score, Vector2(ORTA, 112), Color("fff2a0"))
	var hint: Yazi
	if continues < 0:
		hint = _text(root, "START: DEVAM", Vector2(ORTA, 140))
	elif continues > 0:
		hint = _text(root, "START: DEVAM (%d HAKKIN VAR)" % continues, Vector2(ORTA, 140))
	else:
		hint = _text(root, "START: BAŞLIK EKRANI", Vector2(ORTA, 140))
	screen = layer
	add_child(layer)
	await _wait_frames(30)
	while true:
		await get_tree().physics_frame
		if screen != layer:
			return
		hint.visible = (frame >> 4) & 1 == 0
		if _pressed_start():
			if continues != 0:
				if continues > 0:
					continues -= 1
				carry = {}
				_start_level()
			else:
				_show_title()
			return


func _ending() -> void:
	if level:
		level.queue_free()
		level = null
	var root := Node2D.new()
	root.add_child(_backdrop())
	_text(root, "TEBRİKLER!", Vector2(ORTA, 60), Color("fff2a0"), 2)
	_text(root, "SINIR HATTI GÜVENDE.\nMAKİNE ORDUSU GERİ ÇEKİLDİ.", Vector2(ORTA, 100))
	_text(root, "PUAN %d" % int(carry.get("score", 0)), Vector2(ORTA, 140), Color("ffc868"))
	_text(root, "YENİ BÖLÜM YAPMAK İÇİN\nBOLUM_REHBERI.TXT DOSYASINA BAK", Vector2(ORTA, 170), Color("a890d0"))
	screen = root
	add_child(root)
	Ses.song("bolum_sonu", false)
	await _wait_frames(120)
	while true:
		await get_tree().physics_frame
		if screen != root:
			return
		if _pressed_start():
			_show_title()
			return


func _message_screen(title: String, sub: String) -> void:
	var root := Node2D.new()
	_text(root, title, Vector2(ORTA, 100), Color("ff6a5a"))
	_text(root, sub, Vector2(ORTA, 120))
	screen = root
	add_child(root)


func _pressed_start() -> bool:
	return (_read_input() & Player.START) != 0 and (prev_input & Player.START) == 0


# -------------------------------------------------------------- input ----

func _setup_input() -> void:
	var keys := {"right": [KEY_RIGHT], "left": [KEY_LEFT], "down": [KEY_DOWN], "up": [KEY_UP],
		"jump": [KEY_Z], "fire": [KEY_X], "start": [KEY_ENTER], "select": [KEY_BACKSLASH, KEY_SHIFT],
		"dash": [KEY_C, KEY_SPACE]}
	var pad := _load_pad_config()
	var dpad := {"right": JOY_BUTTON_DPAD_RIGHT, "left": JOY_BUTTON_DPAD_LEFT,
		"down": JOY_BUTTON_DPAD_DOWN, "up": JOY_BUTTON_DPAD_UP}
	for action in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.5)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
		var buttons: Array = pad.get(action, [])
		if dpad.has(action):
			buttons = [dpad[action]]
		for b in buttons:
			var jb := InputEventJoypadButton.new()
			jb.button_index = b
			jb.device = -1
			InputMap.action_add_event(action, jb)
	var axes := {"right": [JOY_AXIS_LEFT_X, 1.0], "left": [JOY_AXIS_LEFT_X, -1.0],
		"down": [JOY_AXIS_LEFT_Y, 1.0], "up": [JOY_AXIS_LEFT_Y, -1.0],
		"dash": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "dash2": [JOY_AXIS_TRIGGER_LEFT, 1.0]}
	for action in axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = axes[action][0]
		jm.axis_value = axes[action][1]
		jm.device = -1
		InputMap.action_add_event(action.trim_suffix("2"), jm)


## kontroller.cfg next to the game (or in the project) remaps gamepad buttons:
## [gamepad] jump="0,3"  fire="2,1"  start="6"  select="4"  dash="9,10"
## (Godot / SDL button numbers)
func _load_pad_config() -> Dictionary:
	var out := DEFAULT_PAD.duplicate(true)
	var cfg := ConfigFile.new()
	for path in [OS.get_executable_path().get_base_dir().path_join("kontroller.cfg"), "res://kontroller.cfg"]:
		if cfg.load(path) == OK:
			for action in out:
				if cfg.has_section_key("gamepad", action):
					var v := str(cfg.get_value("gamepad", action))
					out[action] = Array(v.split(",", false)).map(func(n): return int(n))
			break
	return out


func _read_input() -> int:
	if pilot:
		return pilot.input(level if level and is_instance_valid(level) else null)
	if not script_steps.is_empty():
		return script_held
	var bits := 0
	for action in ACTIONS:
		if Input.is_action_pressed(action):
			bits |= ACTIONS[action]
	if bits & Player.LEFT and bits & Player.RIGHT:
		bits &= ~(Player.LEFT | Player.RIGHT)
	if bits & Player.UP and bits & Player.DOWN:
		bits &= ~(Player.UP | Player.DOWN)
	return bits


# ------------------------------------------------------------ testing ----

func _load_script(path: String) -> void:
	var names := {"A": Player.A, "B": Player.B, "SELECT": Player.SELECT, "START": Player.START, "C": Player.DASH,
		"UP": Player.UP, "DOWN": Player.DOWN, "LEFT": Player.LEFT, "RIGHT": Player.RIGHT}
	for line in FileAccess.get_file_as_string(path).split("\n"):
		line = line.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var parts := line.split(" ", false)
		var bits := 0
		if parts.size() > 1 and parts[1] != "-":
			for n in parts[1].split("+"):
				bits |= names.get(n.to_upper(), 0)
		script_steps.append([int(parts[0]), bits])
	if script_steps.is_empty():
		script_steps.append([0, 0])


func _physics_process(_delta: float) -> void:
	prev_input = _read_input() if frame > 0 else 0
	while script_next < script_steps.size() and script_steps[script_next][0] <= frame:
		script_held = script_steps[script_next][1]
		script_next += 1
	if trace_file and level and is_instance_valid(level) and level.player:
		var p := level.player
		trace_file.store_line("%d,%.3f,%.3f,%.1f,%.1f,%d,%d,%d" % [frame, p.pos.x, p.pos.y, level.cam.x,
			level.cam.y, p.surface, p.jump_status, p.state])
	frame += 1


func _process(_delta: float) -> void:
	if shot_dir != "" and shot_every > 0 and frame % shot_every == 0 and frame > 0:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_dir.path_join("f_%05d.png" % frame))
	if frames_limit >= 0 and frame >= frames_limit:
		if level and is_instance_valid(level) and level.player:
			print("RESULT frame=%d level=%d player=(%.2f,%.2f) state=%d lives=%d cam=(%.0f,%.0f) hits=%d score=%d boss=%s done=%s" % [
				frame, levels[level_i].n, level.player.pos.x, level.player.pos.y, level.player.state,
				level.player.lives, level.cam.x, level.cam.y, level.hits, level.score,
				("%d/r%d" % [level.boss.hp, level.boss.routine]) if level.boss and is_instance_valid(level.boss) else "-", str(level.done)])
		get_tree().quit()
