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
## --frames N (quit), --shots DIR --shot-every N, --trace FILE, --x PX
## (start further in) with --y ROW (standing on that row),
## --ekran bitti|son (show the game-over / ending screen), --konum X,Y[,CAMX]
## (the player starts at that world point).
## Test bot (v1.9.3): --test-botu plays all the levels by itself and writes a
## report of the bugs it finds (game/bot/). Options: --bolumler 1,3 (only
## these), --hiz N (N times faster), --gercek (lives count; default: the bot
## cannot run out of lives), --rapor DIR, --bot-sure MINUTES (per level),
## --acma (do not open the report at the end).
extends Node

const ACTIONS := {
	"right": Player.RIGHT, "left": Player.LEFT, "down": Player.DOWN, "up": Player.UP,
	"start": Player.START, "select": Player.SELECT, "fire": Player.B, "jump": Player.A,
	"dash": Player.DASH, "turbo": Player.TURBO | Player.B,
}
## Default gamepad buttons (SDL / Xbox layout): A or Y jump, X fire, B turbo
## fire (v2.0, like the NES turbo buttons), LB or RB (or a trigger) dash.
const DEFAULT_PAD := {"jump": [0, 3], "fire": [2], "turbo": [1], "start": [6], "select": [4], "dash": [9, 10]}
const BuilderScript := preload("res://addons/bolum_araci/bolum_yapici.gd")
const SURUM := "v4.0"
var ilk_baslik := true        # v3.6: the START page only on the first title screen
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
var bot                       # v1.9.3: --test-botu (TestBotu; v5 motorunda Bot)
var bot2                      # v3.6 co-op: the second player's bot (--iki-oyuncu)
var denetci                   # Denetci (v5 motorunda Denetci5)
var bot_bolumler: Array = []   # level numbers the bot plays, in order
var bot_gercek := false


func _ready() -> void:
	args = _parse_args()
	_setup_input()
	if not OS.has_feature("editor") and not args.has("windowed") and not args.has("input") and Ayar.tam_ekran:
		get_window().mode = Window.MODE_FULLSCREEN
	if args.has("bolum-yap"):
		print(BuilderScript.build_all())
		get_tree().quit()
		return
	_find_levels()
	continues = int(Ayar.d("devam"))
	if args.has("test-botu"):
		_bot_kur()
		return
	if args.has("kontrol-ekrani"):
		# test option (v3.6): show the controls screen (--kontrol-ekrani 1 / 2)
		Ayar.oyuncu_sayisi = clampi(int(args["kontrol-ekrani"]), 1, 2)
		_kontrol_goster.call_deferred()
		return
	if args.has("sahne"):
		_sahne_testi(str(args.sahne))
		return
	if args.has("ekran"):
		# test option: --ekran bitti|son shows the game-over or ending screen
		if args.ekran == "son":
			_ending()
		else:
			_game_over()
	elif args.has("bolum"):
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
		if k in ["baslik-sayfa", "kontrol-ekrani", "input", "frames", "shots", "shot-every", "trace", "bolum", "x", "otopilot", "silah", "vurulma-log", "beceri", "pencere-resmi", "ekran", "y", "karakter", "konum",
				"bolumler", "hiz", "rapor", "bot-sure", "tohum", "zorluk", "sahne", "grafik"] and i + 1 < a.size():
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
	if args.has("yeni-motor"):
		_yeni_motor()
		return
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
	if args.has("silah"):
		# test option (v2.0): --silah G|R|D|M|S|L|F gives that weapon at the start
		_test_silah.call_deferred(str(args.silah).to_upper())
	if args.has("konum"):
		var k := str(args.konum).split(",")
		level.test_konum = Vector2(float(k[0]), float(k[1]))
		if k.size() > 2:
			level.test_konum_kamera = float(k[2])
		args.erase("konum")
	elif args.has("x"):
		level.test_start_x = float(args.x)
		args.erase("x")
		if args.has("y"):
			level.test_start_y = float(args.y)
			args.erase("y")
	elif resume.get("level", -1) == level_i:
		level.test_start_x = float(resume.x) - 0x48
	level.checkpoint.connect(func(x): resume = {"level": level_i, "x": x})
	level.input_source = _read_input
	if _iki_oyuncu():
		level.iki_oyuncu = true
		level.input_source2 = _read_input2
	# v3.6: training tasks until a new player has done them all once
	level.bolum_no = levels[level_i].n
	level.egitim = Ayar.egitim and not Ayar.egitim_bitti and not bot and not pilot \
		and script_steps.is_empty() and not args.has("sahnesiz") or args.has("egitim")
	if level.egitim:
		pass   # the training tasks teach the moves (no hint line then)
	elif levels[level_i].n == 1 and not resume.has("x"):
		# v3.7: the down + jump shortcut only when it is on (AYARLAR / kontroller.cfg)
		level.ipucu = "KAÇIŞ: C / LB-RB" + (" / AŞAĞI+ZIPLA" if Ayar.asagi_zipla_atil else "") + " = ATIL"
	elif levels[level_i].n == 3 and not resume.has("x"):
		level.ipucu = "LAZER IŞINI: YERE YAT, ALTINDAN GEÇER"
	level.finished.connect(_on_finished)
	if hit_log:
		hit_log.store_line("#bolum,%d" % levels[level_i].n)
		level.hit_log = hit_log
	add_child(level)
	if bot:
		level.god_mode = not bot_gercek
		level.ipucu = ""
		denetci.bolum_basladi(level, levels[level_i].n, _level_adi(level_i))


# ------------------------------------------------- v5 motoru (deneme) ----

var dunya: Dunya = null


## v5 motoru: bölümü yeniden yazılan motorda (oyun/) açar. Taşınan can /
## silah / puan, kontrol noktasından devam, eğitim ve ipucu eski bölümle aynı.
func _yeni_motor() -> void:
	_clear_screen()
	_bolumu_kapat()
	var d: Dictionary = levels[level_i]
	if not d.has("scene"):
		_message_screen("BÖLÜM %d OKUNAMADI" % d.n, "yeni motor yalnızca .tscn bölümleri açar")
		return
	var sahne = (load(d.scene) as PackedScene).instantiate()
	dunya = Dunya.new()
	dunya.bolum_no = d.n
	dunya.tasinan = carry
	if args.has("x"):
		dunya.test_x = float(args.x)
		args.erase("x")
	elif resume.get("level", -1) == level_i:
		dunya.test_x = float(resume.x) - 72.0
	dunya.kur(sahne, _iki_oyuncu(), [_read_input, _read_input2])
	dunya.kontrol_noktasi.connect(func(x): resume = {"level": level_i, "x": x})
	dunya.egitim = Ayar.egitim and not Ayar.egitim_bitti and not bot and not pilot \
		and script_steps.is_empty() and not args.has("sahnesiz") or args.has("egitim")
	if not dunya.egitim and not resume.has("x"):
		if d.n == 1:
			dunya.ipucu = "KAÇIŞ: C / LB-RB" + (" / AŞAĞI+ZIPLA" if Ayar.asagi_zipla_atil else "") + " = ATIL"
		elif d.n == 3:
			dunya.ipucu = "LAZER IŞINI: YERE YAT, ALTINDAN GEÇER"
	dunya.bitti.connect(_on_finished)
	if bot:
		dunya.god_mode = not bot_gercek
		dunya.ipucu = ""
	add_child(dunya)
	if bot:
		denetci.bolum_basladi(dunya, d.n, _level_adi(level_i))
	if args.has("silah"):
		var harf := str(args.silah).to_upper()
		for i in Silahlar.tum().size():
			if Silahlar.al(i).harf == harf or (harf == "M" and i == Silahlar.HIZLI) or (harf == "S" and i == Silahlar.YAYILIM) or (harf == "F" and i == Silahlar.ALEV):
				for o in dunya.oyuncular:
					o.silah_no = i
		args.erase("silah")


## Açık bölümü (hangi motorda olursa) kapatır.
func _bolumu_kapat() -> void:
	if level and is_instance_valid(level):
		level.queue_free()
	level = null
	if dunya and is_instance_valid(dunya):
		dunya.queue_free()
	dunya = null


func _on_finished(result: String) -> void:
	if bot:
		_bot_bolum_bitti(result)
		return
	if result == "menu":
		_show_title()
		return
	if result == "clear":
		var n: int = levels[level_i].n
		var ist: Dictionary = dunya.istatistik() if dunya else level.istatistik()
		carry = dunya.sonraki_icin() if dunya else level.state_for_next()
		resume = {}
		if level_i + 1 < levels.size():
			Ayar.bolum_acildi(levels[level_i + 1].n)
		await _wait_frames(150 if not _sahnesiz() else 300)
		if not _sahnesiz():
			_bolumu_kapat()
			# v2.0: the numbers, then (after the last level) the end of the story
			await _zafer_goster(n, ist, int(carry.get("score", 0)))
			if n == 10:
				await _hikaye_goster(Hikaye.SAHNE.get("son", []))
			elif n == 20:
				await _hikaye_goster(Hikaye.SAHNE.get("son2", []))
		level_i += 1
		if level_i >= levels.size():
			_ending()
		else:
			_bolume_git(level_i)
	else:
		await _wait_frames(150)
		_game_over()


# ----------------------------------------------- story and map (v2.0) ----

func _sahnesiz() -> bool:
	return bot != null or args.has("sahnesiz")


## Before a level (from the menu, or after the one before): its part of the
## story, the map with the way there, then the level.
func _bolume_git(i: int) -> void:
	level_i = i
	var n: int = levels[i].n
	if not _sahnesiz():
		await _hikaye_goster(Hikaye.brifing(n))
		await _harita_goster(n)
	_start_level()


## A story / map / clear screen, in its own layer above a level (whose
## camera would move it).
func _sahne_ekle(node: Node) -> void:
	_clear_screen()
	var cl := CanvasLayer.new()
	cl.layer = 15
	cl.add_child(node)
	screen = cl
	add_child(cl)


func _hikaye_goster(sahne: Array) -> void:
	if sahne.is_empty():
		return
	var h := HikayeEkrani.new()
	h.sahne = sahne
	h.input_source = _read_input
	_sahne_ekle(h)
	await h.bitti


func _harita_goster(n: int) -> void:
	if not HaritaEkrani.YER.has(n):
		return
	var h := HaritaEkrani.new()
	h.hedef = n
	h.input_source = _read_input
	_sahne_ekle(h)
	await h.bitti


func _zafer_goster(n: int, ist: Dictionary, toplam: int) -> void:
	var z := ZaferEkrani.new()
	z.bolum = n
	z.ist = ist
	z.toplam = toplam
	z.karakter = Ayar.karakter
	z.input_source = _read_input
	_sahne_ekle(z)
	await z.bitti


## Test option --sahne hikaye:brifing_5 | harita:5 | zafer:3 | son
func _sahne_testi(s: String) -> void:
	var p := s.split(":")
	match p[0]:
		"hikaye":
			await _hikaye_goster(Hikaye.SAHNE.get(p[1], []))
		"harita":
			await _harita_goster(int(p[1]))
		"zafer":
			await _zafer_goster(int(p[1]), {"puan": 24300, "sure": 9000, "olum": 1, "oldurulen": 57,
				"atis": 420, "isabet": 260}, 128400)
		"son":
			_ending()
			return
	get_tree().quit()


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


func _text(parent: Node, t: String, pos: Vector2, color := Color.WHITE, buyuk := false) -> Yazi:
	var y := Yazi.new()
	y.text = t
	y.position = pos
	y.color = color
	y.boyut = Yazi.BUYUK if buyuk else Yazi.KUCUK
	y.hiza = Yazi.Hiza.ORTA
	parent.add_child(y)
	return y


## "2. BÖLÜM: DEMİR FABRİKA" for the level at index i (title screen).
func _level_adi(i: int) -> String:
	var d: Dictionary = levels[i]
	var ad := "BÖLÜM %d" % d.n
	var alt := ""
	if d.has("txt"):
		for line in FileAccess.get_file_as_string(d.txt).split("\n"):
			var l := line.strip_edges()
			if l.begins_with("ad:"):
				ad = l.substr(3).strip_edges()
			elif l.begins_with("alt_baslik:"):
				alt = l.substr(11).strip_edges()
	elif ResourceLoader.exists(d.scene):
		var st := (load(d.scene) as PackedScene).get_state()
		for k in st.get_node_property_count(0):
			match st.get_node_property_name(0, k):
				"bolum_adi": ad = str(st.get_node_property_value(0, k))
				"alt_baslik": alt = str(st.get_node_property_value(0, k))
	return ad + (": " + alt if alt != "" else "")


func _show_title() -> void:
	_clear_screen()
	_bolumu_kapat()
	carry = {}
	resume = {}
	# levels that can be picked: up to the highest one reached
	var pickable := 0
	for i in levels.size():
		if levels[i].n <= Ayar.acik_bolum:
			pickable = i
	level_i = clampi(level_i, 0, pickable)
	var b := BaslikEkrani.new()
	b.input_source = _read_input
	b.pickable = pickable
	b.level_i = level_i
	b.surum = SURUM
	b.giris_atla = args.has("menu") or not ilk_baslik
	ilk_baslik = false
	for i in pickable + 1:
		b.level_adlari.append(_level_adi(i))
	b.secim.connect(_baslik_secim.bind(b))
	screen = b
	add_child(b)
	Ses.song("baslik")


func _baslik_secim(ne: String, b: BaslikEkrani) -> void:
	if ne == "cikis":
		get_tree().quit()
		return
	if ne == "testbotu":
		Ayar.kaydet()
		_bot_kur()
		return
	level_i = b.level_i
	Ayar.kaydet()
	continues = int(Ayar.d("devam"))
	# v3.6: which button does what, while the level loads; START goes on
	await _kontrol_goster()
	_bolume_git(level_i)


## v3.6: the controls / loading screen before a game.
func _kontrol_goster() -> void:
	var k := KontrolEkrani.new()
	k.iki = Ayar.oyuncu_sayisi == 2
	k.input_source = _read_input
	k.yukle_yolu = str(levels[level_i].get("scene", "")) if level_i < levels.size() else ""
	_sahne_ekle(k)
	await k.bitti


## Esc from ekran.gd: menus use it as "back". True when handled.
func esc() -> bool:
	if bot:
		_bot_durdur()
		return true
	if screen is BaslikEkrani:
		return screen.esc()
	return false


func _game_over() -> void:
	var root := Node2D.new()
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.08, 0.85)
	dim.size = Level.VIEW
	root.add_child(dim)
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.add_child(root)
	_text(root, "OYUN BİTTİ", Vector2(ORTA, 78), Color("ff6a5a"), true)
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
	_bolumu_kapat()
	# v2.0: the credits roll (game/sahne/jenerik.gd)
	var j := Jenerik.new()
	j.puan = int(carry.get("score", 0))
	j.asama2 = level_i > 0 and levels[mini(level_i, levels.size()) - 1].n >= 20
	j.input_source = _read_input
	screen = j
	add_child(j)
	await j.bitti
	if screen == j:
		_show_title()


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
		"dash": [KEY_C, KEY_SPACE], "turbo": [KEY_V]}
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
## [gamepad] jump="0,3"  fire="2"  turbo="1"  start="6"  select="4"  dash="9,10"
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


func _iki_oyuncu() -> bool:
	if bot:
		return bot2 != null
	return Ayar.oyuncu_sayisi == 2 or args.has("iki-oyuncu")


## v3.6 co-op: the buttons of one player when two play: player 1 the
## keyboard's arrows / Z X C V and the first gamepad, player 2 I J K L /
## U O P Y and the second gamepad.
const TUSLAR_2P := [
	{"right": KEY_RIGHT, "left": KEY_LEFT, "down": KEY_DOWN, "up": KEY_UP, "jump": KEY_Z, "fire": KEY_X,
		"dash": KEY_C, "turbo": KEY_V, "start": KEY_ENTER, "select": KEY_BACKSLASH},
	{"right": KEY_L, "left": KEY_J, "down": KEY_K, "up": KEY_I, "jump": KEY_U, "fire": KEY_O,
		"dash": KEY_P, "turbo": KEY_Y, "start": KEY_7, "select": KEY_8},
]
var _pad_ayar := {}


func _oyuncu_tuslari(i: int) -> int:
	var bits := 0
	for action in TUSLAR_2P[i]:
		if Input.is_physical_key_pressed(TUSLAR_2P[i][action]):
			bits |= ACTIONS[action]
	var pads := Input.get_connected_joypads()
	if i < pads.size():
		var dev: int = pads[i]
		if _pad_ayar.is_empty():
			_pad_ayar = _load_pad_config()
		for action in _pad_ayar:
			for b in _pad_ayar[action]:
				if Input.is_joy_button_pressed(dev, b):
					bits |= ACTIONS[action]
		var dp := {JOY_BUTTON_DPAD_RIGHT: Player.RIGHT, JOY_BUTTON_DPAD_LEFT: Player.LEFT,
			JOY_BUTTON_DPAD_DOWN: Player.DOWN, JOY_BUTTON_DPAD_UP: Player.UP}
		for b in dp:
			if Input.is_joy_button_pressed(dev, b):
				bits |= dp[b]
		var ax := Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
		var ay := Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)
		if ax > 0.5:
			bits |= Player.RIGHT
		elif ax < -0.5:
			bits |= Player.LEFT
		if ay > 0.5:
			bits |= Player.DOWN
		elif ay < -0.5:
			bits |= Player.UP
		if Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT) > 0.5 or Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT) > 0.5:
			bits |= Player.DASH
	if bits & Player.LEFT and bits & Player.RIGHT:
		bits &= ~(Player.LEFT | Player.RIGHT)
	if bits & Player.UP and bits & Player.DOWN:
		bits &= ~(Player.UP | Player.DOWN)
	return bits


func _read_input2() -> int:
	if bot2:
		return bot2.input(_aktif_bolum())
	if bot or pilot or not script_steps.is_empty():
		return 0
	return _oyuncu_tuslari(1)


func _read_input() -> int:
	if bot:
		return bot.input(_aktif_bolum())
	if pilot:
		return pilot.input(level if level and is_instance_valid(level) else null)
	if not script_steps.is_empty():
		return script_held
	if level and is_instance_valid(level) and level.iki_oyuncu and not level.done:
		return _oyuncu_tuslari(0)
	var bits := 0
	for action in ACTIONS:
		if Input.is_action_pressed(action):
			bits |= ACTIONS[action]
	if bits & Player.LEFT and bits & Player.RIGHT:
		bits &= ~(Player.LEFT | Player.RIGHT)
	if bits & Player.UP and bits & Player.DOWN:
		bits &= ~(Player.UP | Player.DOWN)
	return bits


# ----------------------------------------------------------- test bot ----

## Oynanan bölüm (eski Level ya da v5 Dunya), yoksa null.
func _aktif_bolum():
	if dunya and is_instance_valid(dunya):
		return dunya
	if level and is_instance_valid(level):
		return level
	return null


func _bot_kur() -> void:
	var yeni := args.has("yeni-motor")
	bot = Bot.new(int(args.get("tohum", "1"))) if yeni else TestBotu.new(int(args.get("tohum", "1")))
	if args.has("iki-oyuncu") or Ayar.oyuncu_sayisi == 2:
		# v3.6 co-op: a second bot plays player 2 at the same time
		bot2 = Bot.new(int(args.get("tohum", "1")) + 7) if yeni else TestBotu.new(int(args.get("tohum", "1")) + 7)
		bot2.no = 2
	bot_gercek = args.has("gercek")
	var hiz := clampi(int(args.get("hiz", "1")), 1, 16)
	Engine.physics_ticks_per_second = 60 * hiz
	Engine.max_physics_steps_per_frame = maxi(8, hiz * 2)
	if yeni:
		# v5 motoru süreyle (delta) çalışır: hızlandırmak için zaman ölçeği
		# (bir fizik karesi yine 1/60 s olsun)
		Engine.time_scale = hiz
	var kok := ""
	if args.has("rapor"):
		kok = str(args.rapor)
	elif not OS.has_feature("editor"):
		kok = OS.get_executable_path().get_base_dir().path_join("test_raporu")
	else:
		kok = ProjectSettings.globalize_path("user://test_raporu")
	var ad := Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_")
	var klasor := kok.path_join(ad)
	if DirAccess.make_dir_recursive_absolute(klasor) != OK:
		klasor = ProjectSettings.globalize_path("user://test_raporu").path_join(ad)
	denetci = Denetci5.new(klasor, SURUM) if yeni else Denetci.new(klasor, SURUM)
	denetci.bot = bot
	denetci.hiz = hiz
	denetci.mod = "gerçek (canlar sayılır)" if bot_gercek else "ölümsüz"
	if args.has("bot-sure"):
		denetci.sure_siniri = int(float(args["bot-sure"]) * 3600)
	bot.denetci = denetci
	if bot2:
		bot2.denetci = denetci
		denetci.mod += ", 2 oyuncu (iki bot)"
	for i in levels.size():
		bot_bolumler.append(levels[i].n)
	if args.has("bolumler"):
		bot_bolumler = []
		for n in str(args.bolumler).split(",", false):
			bot_bolumler.append(int(n))
	print("TEST BOTU: bölümler %s, hız %dx, rapor %s" % [str(bot_bolumler), hiz, klasor])
	if not _bot_bolume_gec(0):
		_bot_bitir()


## Starts the first level in bot_bolumler from position `sira` on that
## exists. False when there is none left.
func _bot_bolume_gec(sira: int) -> bool:
	for j in range(sira, bot_bolumler.size()):
		for i in levels.size():
			if levels[i].n == bot_bolumler[j]:
				level_i = i
				_start_level()
				return true
	return false


func _bot_bolum_bitti(result: String) -> void:
	var lv = _aktif_bolum()
	denetci.bolum_bitti(lv, result)
	carry = (lv.sonraki_icin() if lv is Dunya else lv.state_for_next()) if result == "clear" else {}
	resume = {}
	var n: int = levels[level_i].n
	await _wait_frames(90)
	var sira := bot_bolumler.find(n) + 1
	if _bot_bitti:
		return
	if not _bot_bolume_gec(sira):
		_bot_bitir()


var _bot_bitti := false


## Esc / Select while the bot plays: stop and write the report so far.
func _bot_durdur() -> void:
	if _bot_bitti:
		return
	var lv = _aktif_bolum()
	if lv is Dunya and not lv.tamam:
		lv.tamam = true
		denetci.bolum_bitti(lv, "durduruldu")
	elif lv and not lv is Dunya and not lv.done:
		lv.done = true
		denetci.bolum_bitti(lv, "durduruldu")
	_bot_bitir()


func _bot_bitir() -> void:
	if _bot_bitti:
		return
	_bot_bitti = true
	_bolumu_kapat()
	var yol: String = denetci.rapor_yaz()
	var tam := ProjectSettings.globalize_path(yol)
	print("TEST BOTU RAPORU: " + tam)
	var root := Node2D.new()
	root.add_child(_backdrop())
	_text(root, "TEST BOTU BİTTİ", Vector2(ORTA, 70), Color("fff2a0"), true)
	_text(root, "RAPOR TARAYICIDA AÇILIYOR", Vector2(ORTA, 110))
	_text(root, "test_raporu klasöründe index.html", Vector2(ORTA, 130), Color("a890d0"))
	screen = root
	add_child(root)
	if DisplayServer.get_name() != "headless" and not args.has("acma"):
		OS.shell_open(tam)
		await _wait_frames(240)
	get_tree().quit()


# ------------------------------------------------------------ testing ----

func _test_silah(s: String) -> void:
	await _wait_frames(5)
	if level == null or level.player == null:
		return
	var p: Player = level.player
	match s:
		"G": p.weapon = Player.Weapon.G
		"R": p.weapon = Player.Weapon.R
		"M": p.weapon = Player.Weapon.M
		"S": p.weapon = Player.Weapon.S
		"L": p.weapon = Player.Weapon.L
		"F": p.weapon = Player.Weapon.F
		"D": p.dron_al()
		"GD": 
			p.weapon = Player.Weapon.G
			p.dron_al()
		"RD":
			p.weapon = Player.Weapon.R
			p.dron_al()


func _load_script(path: String) -> void:
	var names := {"A": Player.A, "B": Player.B, "SELECT": Player.SELECT, "START": Player.START, "C": Player.DASH,
		"UP": Player.UP, "DOWN": Player.DOWN, "LEFT": Player.LEFT, "RIGHT": Player.RIGHT, "T": Player.TURBO | Player.B}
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
	if bot and Input.is_action_just_pressed("select"):
		_bot_durdur()
	if bot and dunya and is_instance_valid(dunya) and not dunya.tamam:
		denetci.kare(dunya)
		if denetci.sure_doldu(dunya):
			denetci.bulgu(dunya, "BÖLÜM SÜRE İÇİNDE BİTMEDİ", Denetci.HATA,
				"Bot bölümü %d dakikada bitiremedi; sıradaki bölüme geçiliyor." % (denetci.sure_siniri / 3600),
				dunya.oyuncular[0].global_position)
			dunya.tamam = true
			_on_finished("sure")
	elif bot and level and is_instance_valid(level) and not level.done:
		denetci.kare(level)
		if denetci.sure_doldu(level):
			denetci.bulgu(level, "BÖLÜM SÜRE İÇİNDE BİTMEDİ", Denetci.HATA,
				"Bot bölümü %d dakikada bitiremedi; sıradaki bölüme geçiliyor." % (denetci.sure_siniri / 3600),
				level.player.pos)
			level.done = true
			_on_finished("sure")
	if trace_file and level and is_instance_valid(level) and level.player:
		var p := level.player
		trace_file.store_line("%d,%.3f,%.3f,%.1f,%.1f,%d,%d,%d" % [frame, p.pos.x, p.pos.y, level.cam.x,
			level.cam.y, p.surface, p.jump_status, p.state])
	frame += 1


## Test output: boss hit points (and each weapon's) and routine.
func _boss_ozet(b) -> String:
	if b == null or not is_instance_valid(b):
		return "-"
	var out := "%d/r%d" % [b.hp, b.routine]
	if "parcalar" in b:
		for pp in b.parcalar:
			out += ",%s:%d" % [pp.ad, pp.hp]
	return out


func _process(_delta: float) -> void:
	if shot_dir != "" and shot_every > 0 and frame % shot_every == 0 and frame > 0:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_dir.path_join("f_%05d.png" % frame))
	if frames_limit >= 0 and frame >= frames_limit:
		if dunya and is_instance_valid(dunya):
			var o = dunya.oyuncular[0]
			print("RESULT5 frame=%d level=%d player=(%.2f,%.2f) state=%s lives=%d cam=(%.0f,%.0f) deaths=%d score=%d silah=%d done=%s" % [
				frame, dunya.bolum_no, o.global_position.x, o.global_position.y, o.dm.ad, o.canlar,
				dunya.cam.x, dunya.cam.y, dunya.olum, dunya.puan, o.silah_no, str(dunya.tamam)])
		if level and is_instance_valid(level) and level.player:
			print("RESULT frame=%d level=%d player=(%.2f,%.2f) state=%d lives=%d cam=(%.0f,%.0f) hits=%d score=%d boss=%s done=%s" % [
				frame, levels[level_i].n, level.player.pos.x, level.player.pos.y, level.player.state,
				level.player.lives, level.cam.x, level.cam.y, level.hits, level.score,
				_boss_ozet(level.boss), str(level.done)])
		get_tree().quit()
