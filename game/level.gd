## A playable level: the root node of a level scene (levels/bolum1.tscn, ...).
##
## The scene holds:
##   Tiles     TileMapLayer with the ground (16x16 cells; the tile's custom
##             data "col" is its collision code, see below)
##   Dekor     optional TileMapLayer drawn 6 px lower: bushes, signs, lamps
##   Arka      optional TileMapLayer behind everything: base walls, doors
##   ArkaPlan  optional parallax background (game/arka_plan.gd)
##   Enemies   enemy spawn markers (game/enemy_spawn.gd)
##   PlayerStart  where the player drops in
## Edit those in the Godot editor to change or make levels.
##
## Collision codes: 0 empty, 1 floating platform (jump through from below,
## drop through with down+jump), 2 solid ground/wall, 4 water, 6-8 rising
## incline, 9-11 falling incline (paint the "rampa" tiles as in level 1).
class_name Level
extends Node2D

signal finished(result: String)
## A checkpoint flag was reached (x of the flag in world pixels).
signal checkpoint(x: float)

## Shown when the level starts.
@export var bolum_adi := "BÖLÜM 1"
@export var alt_baslik := ""
## Song (assets/music/<name>.ogg) and boss song.
@export var muzik := "bolum1"
@export var boss_muzik := "boss"
## Look of the level (tile set + background), set by the level tool.
@export var tema := "gunbatimi"
## Enemy colour set: "" normal, "f" factory robots (sprite keys f_XX_p).
@export var dusman_seti := ""
## Reaching this X (world pixels) finishes the level. 0 = the level ends when
## its boss is destroyed, or at the right edge when there is no boss.
@export var end_x := 0.0
## Whether the camera follows the player back down.
@export var allow_scroll_down := true
## v1.9.2: the level's water is acid (level 2's green liquid, header line
## "su: asit"): falling in burns the player up like lava. Not ground to
## stand on, to drop in on or to come back to after a fall.
@export var asit := false
## v2.0: weather over the level: "kar", "kum", "yaprak", "kivilcim" (header
## "hava: kar", or "hava: kar 0:120" for those columns only)
@export var hava := ""
## v2.0: header "kaygan: evet" (kept for the level files; ice comes from
## the "buz" tiles, see buzda)
@export var kaygan := false
## v2.0: header "yercekimi: 0.55 140:190" - gravity times 0.55 between
## columns 140 and 190 (outside the orbital station)
@export var yercekimi := ""
var buz := PackedByteArray()   # 1 where an icy tile is (slippery to walk on)
var _g_k := 1.0
var _g_x0 := -1.0
var _g_x1 := -1.0
## Player bullets and enemy bullets stop at inclines.
@export var incline_bullet_collision := true
## Lives including the first one (when the level is started on its own).
@export var start_lives := 3
## Vertical auto-scroll: when the camera's X passes x, the camera glides 1 px
## per frame to Y = y (world pixels).
@export var camera_autoscroll := PackedVector2Array()
## v1.7: horizontal camera stops (x = left edge of the screen in pixels,
## y = the stop holds until the player gets past this x). Used by the
## shaft of level 3 so the whole shaft stays on screen while climbing.
@export var camera_stops := PackedVector2Array()

## Size of the game screen in pixels (16:9). ekran.gd scales it to the window.
const VIEW := Vector2(426, 240)
## While scrolling right the camera keeps the player at this screen X.
const TAKIP_X := 176.0
const INCLINE_POS := [0, 0, 8, 0, 0, 8]
# landing_y incline tables, indexed by collision code - 6
## v4.0: the slope tiles' surface: for codes 6..11 the height (px below the
## cell's top) at the cell's left edge; it rises (6-8) or falls (9-11) one
## pixel every two across. 7 / 10 belong to the cell above, 8 / 11 below.
const EGIM_TABAN := [9, 1, 17, 2, -6, 10]

const ENEMY_SCRIPTS := {
	# v3.6: lifts, moving platforms, conveyor belts, presses
	"asansor": preload("res://game/enemies/asansor.gd"),
	"yatay_platform": preload("res://game/enemies/yatay_platform.gd"),
	"bant": preload("res://game/enemies/bant.gd"),
	"pres": preload("res://game/enemies/pres.gd"),
	"soldier": preload("res://game/enemies/soldier.gd"),
	"sniper": preload("res://game/enemies/sniper.gd"),
	"flying_capsule": preload("res://game/enemies/flying_capsule.gd"),
	"weapon_item": preload("res://game/enemies/weapon_item.gd"),
	"soldier_generator": preload("res://game/enemies/soldier_generator.gd"),
	"grenade_generator": preload("res://game/enemies/grenade_generator.gd"),
	"grenade": preload("res://game/enemies/grenade.gd"),
	"grenade_thrower": preload("res://game/enemies/grenade_thrower.gd"),
	"sandbag_sniper": preload("res://game/enemies/sandbag_sniper.gd"),
	"turret": preload("res://game/enemies/turret.gd"),
	"drone": preload("res://game/enemies/drone.gd"),
	"boss_mech": preload("res://game/enemies/boss_mech.gd"),
	"shockwave": preload("res://game/enemies/shockwave.gd"),
	"boss_tank": preload("res://game/enemies/boss_tank.gd"),
	"boss_gun": preload("res://game/enemies/boss_gun.gd"),
	"zehir_gazi": preload("res://game/enemies/zehir_gazi.gd"),
	"tank_mermisi": preload("res://game/enemies/tank_mermisi.gd"),
	"ara_kaya": preload("res://game/enemies/ara_kaya.gd"),
	"ara_tirpan": preload("res://game/enemies/ara_tirpan.gd"),
	"kaya_tasi": preload("res://game/enemies/kaya_tasi.gd"),
	"lazer_taret": preload("res://game/enemies/lazer_taret.gd"),
	"orumcek_bot": preload("res://game/enemies/orumcek_bot.gd"),
	"ara_muhafiz": preload("res://game/enemies/ara_muhafiz.gd"),
	"boss_drake": preload("res://game/enemies/boss_drake.gd"),
	"yumurta_taret": preload("res://game/enemies/yumurta_taret.gd"),
	"ara_komiser": preload("res://game/enemies/ara_komiser.gd"),
	"boss_akbaba": preload("res://game/enemies/boss_akbaba.gd"),
	"akbaba_fuze": preload("res://game/enemies/akbaba_fuze.gd"),
	# v2.0: levels 5-10
	"dusen": preload("res://game/enemies/dusen.gd"),
	"alev_jeti": preload("res://game/enemies/alev_jeti.gd"),
	"gaz_bacasi": preload("res://game/enemies/gaz_bacasi.gd"),
	"kiris": preload("res://game/enemies/kiris.gd"),
	"elektrik_zemin": preload("res://game/enemies/elektrik_zemin.gd"),
	"uzayli": preload("res://game/enemies/uzayli.gd"),
	"yaratik": preload("res://game/enemies/yaratik.gd"),
	"boss_tohum_kovani": preload("res://game/enemies/boss_tohum_kovani.gd"),
	"ara_kristal_dev": preload("res://game/enemies/ara_kristal_dev.gd"),
	"boss_yuruyen_kovan": preload("res://game/enemies/boss_yuruyen_kovan.gd"),
	"boss_kanal_yiyici": preload("res://game/enemies/boss_kanal_yiyici.gd"),
	"ara_kurbaga_kral": preload("res://game/enemies/ara_kurbaga_kral.gd"),
	"boss_derin_kraken": preload("res://game/enemies/boss_derin_kraken.gd"),
	"boss_ana_yengec": preload("res://game/enemies/boss_ana_yengec.gd"),
	"ara_dev_salyangoz": preload("res://game/enemies/ara_dev_salyangoz.gd"),
	"boss_orman_ruhu": preload("res://game/enemies/boss_orman_ruhu.gd"),
	"boss_kadim_bekci": preload("res://game/enemies/boss_kadim_bekci.gd"),
	"ara_ele_gecmis_avci": preload("res://game/enemies/ara_ele_gecmis_avci.gd"),
	"boss_asansor_kapisi": preload("res://game/enemies/boss_asansor_kapisi.gd"),
	"ara_kovan_muhafizi": preload("res://game/enemies/ara_kovan_muhafizi.gd"),
	"boss_kovan_cekirdegi": preload("res://game/enemies/boss_kovan_cekirdegi.gd"),
	"boss_kovan_zihni": preload("res://game/enemies/boss_kovan_zihni.gd"),
	"ara_kar_mekanigi": preload("res://game/enemies/ara_kar_mekanigi.gd"),
	"boss_buzul_tanki": preload("res://game/enemies/boss_buzul_tanki.gd"),
	"ara_iki_ayakli": preload("res://game/enemies/ara_iki_ayakli.gd"),
	"boss_kum_solucani": preload("res://game/enemies/boss_kum_solucani.gd"),
	"ara_bataklik_yaratigi": preload("res://game/enemies/ara_bataklik_yaratigi.gd"),
	"boss_biyo_cekirdek": preload("res://game/enemies/boss_biyo_cekirdek.gd"),
	"ara_avci_gemisi": preload("res://game/enemies/ara_avci_gemisi.gd"),
	"boss_lokomotif": preload("res://game/enemies/boss_lokomotif.gd"),
	"ara_savas_gemisi": preload("res://game/enemies/ara_savas_gemisi.gd"),
	"boss_yorunge_lazeri": preload("res://game/enemies/boss_yorunge_lazeri.gd"),
	"ara_son_muhafiz": preload("res://game/enemies/ara_son_muhafiz.gd"),
	"boss_demir_zihin": preload("res://game/enemies/boss_demir_zihin.gd"),
}
const MAX_ENEMIES := 20

var cam := Vector2()
var tiles: TileMapLayer
var grid := PackedByteArray()
var gw := 0
var gh := 0
var level_size := Vector2()
var player: Player
## v3.6 co-op: the second player (null when one plays) and both in a list
var player2: Player = null
var oyuncular: Array = []
var input_source2: Callable
var iki_oyuncu := false
var egitim := false     # v3.6: show the training tasks (main.gd decides)
var bolum_no := 0       # v3.7: the level's number (main.gd sets it)
var _merdiven_ipucu := false
var actors: Node2D
var enemies: Array = []
var bullets: Array = []
var spawns: Array = []
var camera: Camera2D
var hud
var input_source: Callable
var score := 0
var paused := false
var done := false
var sound_player: Callable
var god_mode := false   # test option: the player cannot be killed
var dusmansiz := false  # test option --dusmansiz: no enemies (jump tests)
var denetci = null      # v1.9.3: the test bot's inspector (Denetci), when it runs
var son_kare_usec := 0  # how long the last game frame took (for the test bot)
## v2.0: the numbers shown when the level is cleared
var atis := 0           # player bullets fired
var isabet := 0         # of them that hit an enemy
var oldurulen := 0      # enemies destroyed
var bas_puan := 0       # score when the level started
var carry := {}         # lives / weapon / score from the previous level
var has_boss := false
var boss = null
var cam_max_x := INF    # the boss arena stops the camera here
var cam_kilit_y := -1.0 # v1.7: a boss can also hold the camera at this height
var shake := 0
## v3.6: moving platforms, lifts and belts standing in the level (HareketliPlatform)
var platformlar: Array = []
## v3.6: ladder and rope cells (Vector2i -> 0 ladder, 1 rope), from the
## level tool's "tirmanma" metadata ("|" and ":" in the level file)
var tirmanma := {}
var frame := 0
var test_start_x := -1.0  # start with the camera's left edge here (continue / test)
var test_start_y := -1.0  # test option --y: start standing on this row
var test_konum := Vector2(-1, -1)  # test option --konum X,Y[,CAMX]: the player starts here
var test_konum_kamera := -1.0
var flags: Array = []        # checkpoints: {x, sprite, reached}
var lava := PackedByteArray() # v1.7: 1 where a "Lav" layer cell is (kills on touch)
var titrek: Array = []       # v1.7: flickering platforms: {cells, atlas, phase}
var ipucu := ""              # a hint shown once a little after the level starts


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	tiles = get_node("Tiles")
	_build_grid()
	_lav_ve_titrek()
	_collect_spawns()
	actors = Node2D.new()
	actors.name = "Actors"
	add_child(actors)
	camera = Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(camera)
	camera.make_current()
	var start := Vector2(0x48, level_size.y - VIEW.y + 0x60)
	god_mode = OS.get_cmdline_user_args().has("--god")
	dusmansiz = OS.get_cmdline_user_args().has("--dusmansiz")
	var marker := get_node_or_null("PlayerStart")
	if marker:
		start = marker.position
		marker.visible = false
	if test_start_x >= 0:
		# test option (--x): start further into the level (world x in pixels)
		var x := test_start_x
		var top := level_size.y
		for y in gh:
			if col_at(x + 0x48, y * 16) != 0:
				top = y * 16
				break
		if test_start_y >= 0:
			top = test_start_y * 16
		start = Vector2(x + 0x48, top - 176 + 0x60)
		while _autoscroll_next < camera_autoscroll.size() and camera_autoscroll[_autoscroll_next].x <= x:
			_autoscroll_next += 1
	if test_konum.x >= 0:
		# test option (--konum X,Y): the player starts at this world point,
		# the camera with it at the usual place on the screen
		start = test_konum
		while _autoscroll_next < camera_autoscroll.size() and camera_autoscroll[_autoscroll_next].x <= start.x - TAKIP_X:
			_autoscroll_next += 1
		cam = (start - Vector2(TAKIP_X, 0x60)).clamp(Vector2.ZERO, (level_size - VIEW).max(Vector2.ZERO))
	else:
		cam = (start - Vector2(0x48, 0x60)).clamp(Vector2.ZERO, (level_size - VIEW).max(Vector2.ZERO))
	safe_cam_y = cam.y
	if end_x <= 0 and not has_boss:
		end_x = level_size.x - 0x60
	player = Player.new()
	player.level = self
	player.lives = carry.get("lives", Ayar.d("can"))
	player.hp_max = Ayar.d("zirh")
	player.hp = player.hp_max
	player.weapon = carry.get("weapon", Player.Weapon.REGULAR)
	player.rapid = carry.get("rapid", false)
	score = carry.get("score", 0)
	bas_puan = score
	player.state = 1
	actors.add_child(player)
	oyuncular = [player]
	if iki_oyuncu:
		player2 = Player.new()
		player2.no = 2
		player2.level = self
		player2.lives = carry.get("lives2", Ayar.d("can"))
		player2.hp_max = Ayar.d("zirh")
		player2.hp = player2.hp_max
		player2.weapon = carry.get("weapon2", Player.Weapon.REGULAR)
		player2.rapid = carry.get("rapid2", false)
		player2.state = 1
		actors.add_child(player2)
		oyuncular.append(player2)
	if test_konum.x >= 0:
		isinla(test_konum)
		if test_konum_kamera >= 0:
			cam.x = test_konum_kamera
			camera.position = cam.floor()
		player.lives -= 1
		player.new_life_timer = Ayar.d("dogus_koruma")
	# v3.0 (retro review G4): back walls a step darker than the floors you
	# stand on, so it is always clear what is solid
	var arka := get_node_or_null("Arka") as CanvasItem
	if arka:
		arka.modulate = Color(0.72, 0.7, 0.78)
	# v3.0 HD-2D: lights, depth haze and HD particles
	HDIsik.aktif = null
	Parcacik.aktif = null
	if HDIsik.hd():
		var isik := HDIsik.new()
		add_child(isik)
		isik.kur(self)
		add_child(Parcacik.new())
	# v3.6: ladders and ropes
	for c in get_meta("tirmanma", []):
		tirmanma[Vector2i(c.x, c.y)] = c.z
	if not tirmanma.is_empty():
		var md := Merdivenler.new()
		add_child(md)
		move_child(md, tiles.get_index() + 1)
		md.kur(self)
	# v3.0: posts under bridges and catwalks (they no longer float)
	var ds := Destek.new()
	add_child(ds)
	move_child(ds, tiles.get_index())
	ds.kur(self)
	# v3.0: the armoured train's cars get wheels and details
	if tema == "tren":
		var tv := TrenVagon.new()
		add_child(tv)
		move_child(tv, tiles.get_index() + 1)
		tv.kur(self)
	if hava != "":
		var hv := Hava.new()
		add_child(hv)
		hv.kur(self, hava)
	hud = preload("res://game/hud.gd").new()
	hud.level = self
	# v3.0: drawn into the HUD's own viewport (no lights or glow on it)
	if Ekran.arayuz_vp != null:
		hud.custom_viewport = Ekran.arayuz_vp
	add_child(hud)
	camera.position = cam
	hud.show_title(bolum_adi, alt_baslik)
	if egitim:
		var eg := Egitim.new()
		hud.add_child(eg)
		eg.kur(self)
	Ses.song(muzik)


## Test option --konum and the test bot (when it is stuck): put the player at
## a world point, falling, with the camera at the usual place around it.
func isinla(p: Vector2, kim: Player = null) -> void:
	var o: Player = kim if kim else player
	o.pos = p
	o.vel = Vector2.ZERO
	o.state = 2
	o.jump_status = 0x40
	o.jump_input = 0
	o.dash_timer = 0
	o.tirman = false
	# v3.6 co-op: the partner comes along (else the screen could not move on)
	for diger in oyuncular:
		if diger != o and diger.state == 2:
			diger.pos = p
			diger.vel = Vector2.ZERO
			diger.jump_status = 0x40
			diger.tirman = false
	cam = (p - Vector2(TAKIP_X, 0x60)).clamp(Vector2.ZERO, (level_size - VIEW).max(Vector2.ZERO))
	safe_cam_y = cam.y
	safe_x = p.x
	if camera:
		camera.position = cam.floor()


func _build_grid() -> void:
	var used := tiles.get_used_rect()
	gw = max(used.end.x, 1)
	gh = max(used.end.y, 1)
	grid.resize(gw * gh)
	grid.fill(0)
	for c in tiles.get_used_cells():
		if c.x < 0 or c.y < 0:
			continue
		var td := tiles.get_cell_tile_data(c)
		if td:
			grid[c.y * gw + c.x] = int(td.get_custom_data("col"))
	level_size = Vector2(gw * 16, gh * 16)


## v1.7: lava cells (layer "Lav") and flickering platforms (tile "titrek").
func _lav_ve_titrek() -> void:
	lava.resize(gw * gh)
	lava.fill(0)
	buz.resize(gw * gh)
	buz.fill(0)
	for c in tiles.get_used_cells():
		var td2 := tiles.get_cell_tile_data(c)
		if td2 and str(td2.get_custom_data("ad")).begins_with("buz") and c.x >= 0 and c.y >= 0:
			buz[c.y * gw + c.x] = 1
	var gp := yercekimi.split(" ", false)
	if gp.size() >= 1:
		_g_k = float(gp[0])
		if gp.size() >= 2 and gp[1].contains(":"):
			_g_x0 = float(gp[1].get_slice(":", 0)) * 16.0
			_g_x1 = float(gp[1].get_slice(":", 1)) * 16.0
	var lav_layer := get_node_or_null("Lav") as TileMapLayer
	if lav_layer:
		for c in lav_layer.get_used_cells():
			if c.x >= 0 and c.y >= 0 and c.x < gw and c.y < gh:
				lava[c.y * gw + c.x] = 1
	var runs := {}
	for c in tiles.get_used_cells():
		var td := tiles.get_cell_tile_data(c)
		if td and str(td.get_custom_data("ad")) == "titrek":
			# platforms side by side flicker together
			var start := c
			while tiles.get_cell_tile_data(start - Vector2i(1, 0)) != null \
					and str(tiles.get_cell_tile_data(start - Vector2i(1, 0)).get_custom_data("ad")) == "titrek":
				start -= Vector2i(1, 0)
			if not runs.has(start):
				runs[start] = []
			runs[start].append(c)
	for start in runs:
		titrek.append({"cells": runs[start], "atlas": tiles.get_cell_atlas_coords(start),
			"phase": (start.x * 37 + start.y * 11) % TITREK_DONGU, "on": true})


const TITREK_DONGU := 260     # frames: solid, then blinking, then gone
const TITREK_YOK := 70        # gone for this long at the end of the cycle
const TITREK_UYARI := 50      # blinks this long before it goes


func _titrek_isle() -> void:
	for t in titrek:
		var k: int = (frame + t.phase) % TITREK_DONGU
		var solid := k < TITREK_DONGU - TITREK_YOK
		var shown := solid and not (k >= TITREK_DONGU - TITREK_YOK - TITREK_UYARI and (k >> 2) & 1 == 1)
		for c in t.cells:
			grid[c.y * gw + c.x] = 1 if solid else 0
			if shown:
				tiles.set_cell(c, 0, t.atlas)
			else:
				tiles.erase_cell(c)


## v2.0: is the ground under these feet icy?
func buzda(x: float, feet_y: float) -> bool:
	var cx := floori(x) >> 4
	var cy := floori(feet_y) >> 4
	if cx < 0 or cy < 0 or cx >= gw or cy >= gh:
		return false
	return buz[cy * gw + cx] == 1


## v2.0: gravity multiplier at this x (1.0 almost everywhere).
func yercekimi_k(x: float) -> float:
	if _g_x0 < 0:
		return _g_k
	return _g_k if x >= _g_x0 and x < _g_x1 else 1.0


## Is there lava at this point?
func lav_mi(p: Vector2) -> bool:
	var cx := floori(p.x) >> 4
	var cy := floori(p.y) >> 4
	if cx < 0 or cy < 0 or cx >= gw or cy >= gh:
		return false
	return lava[cy * gw + cx] == 1


func _collect_spawns() -> void:
	var holder := get_node_or_null("Enemies")
	if holder == null:
		return
	for m in holder.get_children():
		if m is Node2D:
			var t := str(m.get("enemy_type"))
			if t == "kontrol":
				_add_flag(m.position)
				m.visible = false
				continue
			spawns.append({"type": t, "attrs": int(m.get("attrs")), "pos": m.position, "done": false})
			if t.begins_with("boss_"):
				has_boss = true
		m.visible = false


func _add_flag(p: Vector2) -> void:
	var spr := Sprites.make_sprite()
	spr.position = p
	spr.z_index = -1
	add_child(spr)
	flags.append({"x": p.x, "sprite": spr, "reached": false})
	flags.sort_custom(func(a, b): return a.x < b.x)


## Flags at or behind the resume point start raised; passing a flag raises it.
func _check_flags() -> void:
	for f in flags:
		if not f.reached and (f.x <= test_start_x + 0x48 + 1 or _biri_gecti(f.x)):
			f.reached = true
			if f.x > test_start_x + 0x48 + 1:
				sound("checkpoint")
				hud.show_note("KONTROL NOKTASI")
				checkpoint.emit(f.x)
		var key := "bayrak_0"
		if f.reached:
			key = "bayrak_%d" % (1 + ((frame >> 3) & 1))
		Sprites.show(f.sprite, key)


# ---------------------------------------------------------------- frame --

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or done:
		return
	frame += 1
	var input: int = input_source.call() if input_source.is_valid() else 0
	var input2: int = input_source2.call() if player2 and input_source2.is_valid() else 0
	var t0 := Time.get_ticks_usec()   # the game's own work (not the test bot's thinking)
	var girdiler := [input, input2]
	for i in oyuncular.size():
		var o: Player = oyuncular[i]
		var g: int = girdiler[i]
		if g & Player.START and not (o.ctrl & Player.START):
			if o.alive():
				paused = not paused
				hud.set_paused(paused)
				sound("pause")
				Ses.pause_song(paused)
			elif not paused and o.state == 0 and oyuncular.size() > 1:
				_can_odunc(o)
		if paused and g & Player.SELECT and not (o.ctrl & Player.SELECT):
			# pause menu: SELECT goes back to the title screen
			paused = false
			Ses.pause_song(false)
			done = true
			finished.emit("menu")
	if paused or done:
		for i in oyuncular.size():
			oyuncular[i].ctrl = girdiler[i]
		return
	for i in oyuncular.size():
		oyuncular[i].step(girdiler[i])
	if not titrek.is_empty():
		_titrek_isle()
	# the lava surface is 11 px down its cell; feet 2 px into it burn
	for o in oyuncular:
		if o.alive() and o.state == 2 and lav_mi(o.pos + Vector2(0, 0x15 - 13)):
			o.kill("lav")
	if asit:
		_asit_isle()
	_update_camera()
	_spawn_enemies()
	for i in range(bullets.size() - 1, -1, -1):
		if not bullets[i].step():
			bullets[i].queue_free()
			bullets.remove_at(i)
	for e in enemies.duplicate():
		if e.removed:
			continue
		e.step()
		if asit and not e.removed and not e.dying and e.kind() in ASIT_YANAR \
				and col_at(e.pos.x, e.pos.y + 0x12) == 4:
			_dusman_eridi(e)
		if not e.removed:
			_enemy_collisions(e)
	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i].removed:
			enemies[i].queue_free()
			enemies.remove_at(i)
	var off := Vector2.ZERO
	if shake > 0:
		shake -= 1
		off = Vector2(0, 2 if (shake >> 1) & 1 else -2)
	camera.position = cam.floor() + off
	_check_flags()
	# v3.6: the first ladder or rope on screen: how to use it, once
	if not _merdiven_ipucu and not tirmanma.is_empty() and frame % 10 == 0 and player.alive():
		for c in tirmanma:
			if absf(c.x * 16 + 8 - player.pos.x) < 72 and absf(c.y * 16 - player.pos.y) < 64:
				_merdiven_ipucu = true
				hud.show_note("MERDİVEN: YUKARI İLE TUTUN, ZIPLA İLE BIRAK")
				break
	if frame == 170 and ipucu != "":
		hud.show_note(ipucu)
	_update_popups()
	hud.refresh()
	son_kare_usec = Time.get_ticks_usec() - t0
	for o in oyuncular:
		if o.alive() and end_x > 0 and o.pos.x >= end_x:
			level_clear()
			break


func level_clear() -> void:
	if done:
		return
	if hit_log and boss_frame >= 0:
		hit_log.store_line("#boss,%d,%d" % [frame - boss_frame, deaths])
		hit_log.flush()
	done = true
	for o in oyuncular:
		o.ctrl = 0
	Ses.song("bolum_sonu", false)
	hud.show_clear()
	finished.emit("clear")


func _enemy_collisions(e: Enemy) -> void:
	for b in bullets:
		var once: int = e.hp
		if b.can_hit() and e.hit_by_bullet(b):
			isabet += 1
			# v3.0: armour sends sparks back ("tink"), flesh and metal flash
			if e.hp == once and not e.dying:
				Parcacik.kivilcim(b.pos, -b.vel, 5, Color(1.0, 0.95, 0.7))
				HDIsik.parla(b.pos, Color(1.0, 0.9, 0.6), 0.35, 5, 0.9)
			else:
				Parcacik.kivilcim(b.pos, -b.vel, 3, Color(1.0, 0.55, 0.3))
			if denetci:
				denetci.dusman_vuruldu(self, e)
			b.explode()
			if e.removed or e.dying:
				break
	for o in oyuncular:
		if e.removed:
			break
		if o.alive() and e.touches_player(o):
			if e.has_method("picked_up"):
				e.picked_up(o)
			else:
				o.kill(e.cause_name())


## Keeps the player at the horizontal centre while scrolling right (never
## back left), scrolls up when the player climbs above $60 and down below $a0.
func _update_camera() -> void:
	var p := _onde_olan()
	if boss != null and cam.x < cam_max_x:
		# a boss locked the screen ahead: glide there, pushing the players along
		cam.x = minf(cam.x + 2.0, cam_max_x)
		for o in oyuncular:
			if o.state == 2 and o.pos.x < cam.x + 0x14:
				o.pos.x = cam.x + 0x14
	if p == null or p.state == 0:
		return
	if p.state == 2 and p.jump_status == 0 and p.surface != 0 and not (asit and p.surface == 4):
		safe_cam_y = cam.y
		safe_x = p.pos.x
	var s := p.pos - cam
	if s.x > TAKIP_X:
		var limit := maxf(cam_max_x, cam.x)
		for st in camera_stops:
			# v1.9.3: the hold also ends when the player stands at the right
			# edge of the held screen. Before, only passing column st.y ended
			# it, but the screen's edge stops the player first: at the top of
			# the shaft (level 3) and of the tower (level 4) the player was
			# stuck for good (found by the test bot).
			var kenar := st.x + VIEW.x - 0x20
			if cam.x <= st.x and p.pos.x < st.y and (p.pos.x < kenar or p.jump_status != 0):
				limit = minf(limit, st.x)
		# v3.6 co-op: the screen waits for a partner at its left edge (as in
		# the NES game)
		for o in oyuncular:
			if o != p and o.state == 2:
				# (leaving the one behind room to step back for a run-up)
				limit = minf(limit, maxf(cam.x, o.pos.x - 0x40))
		cam.x = minf(p.pos.x - TAKIP_X, limit)
	_run_autoscroll()
	if cam_kilit_y >= 0:
		cam.y = move_toward(cam.y, cam_kilit_y, 2.0)
	else:
		# v3.6 co-op: up for the highest player, down for the leader only as
		# far as the highest one stays on screen
		var ust_y := p.pos.y
		for o in oyuncular:
			if o.state == 2 and o.pos.y < ust_y:
				ust_y = o.pos.y
		if ust_y - cam.y < 0x60:
			cam.y = ust_y - 0x60
		elif s.y > 0xa0 and allow_scroll_down and p.state == 2:
			cam.y = minf(p.pos.y - 0xa0, ust_y - 0x20)
	cam = cam.clamp(Vector2.ZERO, (level_size - VIEW).max(Vector2.ZERO))


## v3.6 co-op: has any player got to this x?
func _biri_gecti(x: float) -> bool:
	for o in oyuncular:
		if o.alive() and o.pos.x >= x:
			return true
	return false


## v3.6 co-op: the camera follows the player furthest on (alive, else any)
func _onde_olan() -> Player:
	var en: Player = null
	for o in oyuncular:
		if o.state == 0 or o.state >= 3:
			continue
		if en == null or o.pos.x > en.pos.x:
			en = o
	if en == null:
		en = player
		for o in oyuncular:
			if o.state != 0:
				en = o
				break
	return en


## v3.6 co-op: a player out of lives presses START to take one from the
## partner (who must keep one).
func _can_odunc(o: Player) -> void:
	for d in oyuncular:
		if d != o and d.lives > 1:
			d.lives -= 1
			o.lives = 1
			o.hp = o.hp_max
			o.state = 1
			sound("extra_life")
			hud.flash_lives()
			return


var safe_cam_y := -1.0   # camera height the last time the player stood on something
var safe_x := -1.0       # and where they stood


## A new life (or a pit rescue) drops in from the top of the screen: when the
## camera followed the player down a pit, bring it back up first.
func before_respawn() -> void:
	if allow_scroll_down and safe_cam_y >= 0 and cam.y > safe_cam_y:
		cam.y = safe_cam_y
		camera.position = cam.floor()


var _autoscroll_next := 0
var _autoscroll_target := -1.0


func _run_autoscroll() -> void:
	while _autoscroll_next < camera_autoscroll.size() and cam.x >= camera_autoscroll[_autoscroll_next].x:
		_autoscroll_target = camera_autoscroll[_autoscroll_next].y
		_autoscroll_next += 1
	if _autoscroll_target < 0:
		return
	if cam.y == _autoscroll_target:
		_autoscroll_target = -1.0
	else:
		cam.y = move_toward(cam.y, _autoscroll_target, 1.0)


## Enemies appear as the camera reaches their spawn point
## v3.6: parts of the level, not enemies: they come with --dusmansiz and
## during boss fights too
const MEKANIK := ["asansor", "yatay_platform", "bant", "pres"]


func _spawn_enemies() -> void:
	for s in spawns:
		if s.done:
			continue
		if dusmansiz and not s.type in MEKANIK:
			continue
		var p: Vector2 = s.pos
		var reach := -48.0 if s.type.begins_with("boss_") or s.type.begins_with("ara_") else 8.0
		var dikey := 16.0
		if s.type in MEKANIK:
			reach = 64.0
			dikey = 240.0
		if p.x > cam.x + VIEW.x + reach or p.y < cam.y - dikey or p.y > cam.y + VIEW.y + dikey:
			continue
		if boss != null and not (s.type.begins_with("boss_") or s.type.begins_with("ara_") \
				or s.type == "flying_capsule" or s.type in MEKANIK):
			continue   # nothing else joins a boss fight (they come after it)
		s.done = true
		if p.x < cam.x - 16:
			continue
		spawn_enemy(s.type, p, s.attrs)


# --------------------------------------------------------------- spawning --

func spawn_enemy(type_name: String, p: Vector2, attrs: int) -> Enemy:
	if not ENEMY_SCRIPTS.has(type_name) or enemies.size() >= MAX_ENEMIES:
		return null
	var e: Enemy = ENEMY_SCRIPTS[type_name].new()
	actors.add_child(e)
	e.setup(self, p, attrs)
	enemies.append(e)
	return e


func spawn_enemy_bullet(p: Vector2, v: Vector2) -> EnemyBullet:
	if enemies.size() >= MAX_ENEMIES:
		return null
	var e := EnemyBullet.new()
	actors.add_child(e)
	e.setup(self, p, 0)
	e.vel = v * Ayar.mermi_carpani()
	enemies.append(e)
	return e


## A stand-alone explosion animation
func spawn_explosion(p: Vector2, big := false) -> void:
	var e := Enemy.new()
	actors.add_child(e)
	e.setup(self, p, 0)
	e.circular_explosion = big
	e.start_explosion()
	enemies.append(e)
	HDIsik.parla(p, Color(1.0, 0.62, 0.28), 2.4 if big else 1.4, 24 if big else 14, 1.7 if big else 1.2)
	Parcacik.kor(p, 12 if big else 5)
	Parcacik.duman(p, 4 if big else 1)


func spawn_player_bullet(p: Player, s_index: int, on_incline: bool, from := Vector2.INF, silah := -1) -> void:
	atis += 1
	var b := PlayerBullet.new()
	b.level = self
	actors.add_child(b)
	b.setup(p, s_index, on_incline, silah)
	if from != Vector2.INF:
		b.pos = from     # v2.0: the helper drone's shots
	bullets.append(b)
	if s_index == 0:
		HDIsik.parla(b.pos, PlayerBullet.renk(b.weapon), 0.6, 4, 0.9)


func player_bullet_count(p: Player) -> int:
	var n := 0
	for b in bullets:
		if b.owner_player == p:
			n += 1
	return n


func clear_player_bullets(p: Player) -> void:
	for i in range(bullets.size() - 1, -1, -1):
		if bullets[i].owner_player == p:
			bullets[i].queue_free()
			bullets.remove_at(i)


func closest_player(from: Vector2):
	var en = null
	var en_d := INF
	for o in oyuncular:
		if not o.alive():
			continue
		var d: float = absf(o.pos.x - from.x) + absf(o.pos.y - from.y) * 0.5
		if d < en_d:
			en_d = d
			en = o
	return en


func destroy_all_enemies() -> void:
	for e in enemies:
		if e.hp < 0xf0 and not e.dying and not e.bullets_pass and not e.is_boss:
			e.on_destroyed()




## Test log of every hit on the player (--vurulma-log FILE): frame, level x,
## y, cause. main.gd opens the file.
var hit_log: FileAccess
var hits := 0


var deaths := 0


func log_hit(p: Player, cause: String, fatal := true) -> void:
	hits += 1
	if fatal:
		deaths += 1
	if denetci:
		denetci.oyuncu_vuruldu(self, p, cause, fatal)
	if hit_log:
		hit_log.store_line("%d,%d,%d,%s,%d" % [frame, int(p.pos.x), int(p.pos.y), cause, int(fatal)])
		hit_log.flush()


## Pause between enemy volleys scaled by the difficulty.
func ates_arasi(frames: int) -> int:
	return maxi(1, roundi(frames * float(Ayar.d("ates_arasi"))))


## Delay before a freshly appeared enemy's first shot.
func ilk_ates(frames: int) -> int:
	return frames + int(Ayar.d("ilk_ates"))


func add_score(n: int) -> void:
	var before := score
	score += n
	var step := Ayar.ekstra_can()
	if player and (player.state != 0 or (player2 and player2.state != 0)):
		for i in score / step - before / step:
			extra_life()


## +1 life (every Ayar.ekstra_can() points); on easy the hearts refill too.
func extra_life() -> void:
	sound("extra_life")
	for o in oyuncular:
		if o.state == 0 and o.lives <= 0 and oyuncular.size() > 1:
			continue
		o.lives += 1
		var refill: bool = o.hp < o.hp_max
		o.hp = o.hp_max
		popup("+1 CAN", o.pos + Vector2(0, -30), Color("7dff8a"))
		if refill:
			popup("KALPLER DOLDU", o.pos + Vector2(0, -42), Color("ff9a9a"))
	hud.flash_lives()


var _popups: Array = []
var _buhar: Array = []     # v1.9.2: acid steam puffs [Sprite2D, pos, vel, life, max life, flame]


## v1.9.2: the player touched the acid: a sizzle and a burst of green steam,
## then it counts like a fall into a pit (on easy: a heart and back on the
## edge). Spawn protection does not help, as with pits.
func _asit_isle() -> void:
	for p in oyuncular:
		_asit_oyuncu(p)
	# now and then a bubble of steam rises from the acid on screen
	if frame % 6 == 0:
		var x := cam.x + randf() * VIEW.x
		var y := floorf(cam.y / 16.0) * 16.0
		while y < cam.y + VIEW.y:
			if col_at(x, y) == 4 and col_at(x, y - 16) == 0:
				buhar(Vector2(x, y + 3), Vector2(randf_range(-0.1, 0.1), -0.3), 40)
				break
			y += 16
	_buhar_isle()


func _asit_oyuncu(p: Player) -> void:
	if p.alive() and p.state == 2 and p.surface == 4:
		var at := Vector2(p.pos.x, floorf((p.pos.y + 0x15) / 16.0) * 16.0 + 2)
		sound("acid")
		for k in 12:
			buhar(at + Vector2(randf_range(-9, 9), randf_range(-2, 2)),
				Vector2(randf_range(-0.5, 0.5), randf_range(-1.1, -0.35)), randi_range(30, 56))
		for k in 5:
			buhar(at + Vector2(-10 + k * 5, randf_range(-3, 1)),
				Vector2(randf_range(-0.1, 0.1), randf_range(-0.6, -0.2)), randi_range(16, 26), true)
		p.new_life_timer = 0
		p.invincible_timer = 0
		p.kill("asit")


## v1.9.2: enemies that run on the ground burn up in the acid too.
const ASIT_YANAR := ["soldier", "grenade_thrower"]


func _dusman_eridi(e) -> void:
	var at := Vector2(e.pos.x, floorf((e.pos.y + 0x12) / 16.0) * 16.0 + 2)
	for k in 8:
		buhar(at + Vector2(randf_range(-7, 7), randf_range(-2, 2)),
			Vector2(randf_range(-0.4, 0.4), randf_range(-0.9, -0.3)), randi_range(26, 46))
	var sp: Vector2 = e.pos - cam
	if sp.x > -8 and sp.x < VIEW.x + 8 and sp.y < VIEW.y + 8:
		sound("acid")
	e.removed = true


func buhar(at: Vector2, v: Vector2, life: int, alev := false) -> void:
	if _buhar.size() >= 48:
		return
	var s := Sprites.make_sprite()
	s.z_index = 6 if alev else 5
	s.modulate = Color(0.85, 1.0, 0.45) if alev else Color(0.62, 1.0, 0.38, 0.85)
	actors.add_child(s)
	_buhar.append([s, at, v, 0, life, alev])


func _buhar_isle() -> void:
	for i in range(_buhar.size() - 1, -1, -1):
		var d: Array = _buhar[i]
		d[3] += 1
		if d[3] >= d[4]:
			d[0].queue_free()
			_buhar.remove_at(i)
			continue
		d[1] += d[2]
		d[2].y *= 0.985
		var k: float = float(d[3]) / d[4]
		d[0].position = d[1].floor()
		d[0].modulate.a = 0.85 * (1.0 - k * k)
		if d[5]:
			Sprites.show(d[0], "alev_%d" % ((d[3] >> 2) % 3))
		else:
			Sprites.show(d[0], "duman_%d" % mini(3, int(k * 4.0)))


## Floating text that rises and fades (world position).
## v4.0: a vented gun's blast: a ring of heat around the player that
## burns up enemy bullets and hurts the enemies it reaches (bosses' weapons
## take a few points too).
func isi_dalgasi(p, menzil: float) -> void:
	sound("vent")
	shake = maxi(shake, 6)
	var halka := IsiHalkasi.new()
	halka.position = p.pos.floor()
	halka.menzil = menzil
	actors.add_child(halka)
	Parcacik.kivilcim(p.pos, Vector2.UP, 10, Color(1.0, 0.75, 0.4))
	for e in enemies.duplicate():
		if e.removed or e.dying:
			continue
		var d: float = (e.pos - p.pos).length()
		if e is EnemyBullet:
			if d < menzil + 8.0:
				e.remove()
			continue
		if e.has_method("picked_up") or e.bullets_pass:
			continue
		if e.is_boss:
			# a boss only loses a little off one weapon (it never dies of the
			# blast: its own death sequence must run)
			if "parcalar" in e:
				for pp in e.parcalar:
					if pp.hp > 1 and d < menzil + 90.0:
						pp.hp = maxi(1, pp.hp - 3)
						break
			continue
		if d < menzil and e.hp < 0xf0:
			e.hasar_al(3)


## The vent blast's ring (v4.0).
class IsiHalkasi extends Node2D:
	var menzil := 60.0
	var t := 0

	func _ready() -> void:
		z_index = 5

	func _physics_process(_d: float) -> void:
		t += 1
		queue_redraw()
		if t > 16:
			queue_free()

	func _draw() -> void:
		var k := t / 16.0
		var r := menzil * (0.3 + 0.7 * k)
		var a := 1.0 - k
		draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(1.0, 0.8, 0.45, a), 3.0)
		draw_arc(Vector2.ZERO, r - 4, 0, TAU, 40, Color(1.0, 0.45, 0.2, a * 0.6), 2.0)


func popup(text: String, at: Vector2, color := Color.WHITE) -> void:
	var y := Yazi.new()
	y.text = text
	y.hiza = Yazi.Hiza.ORTA
	y.color = color
	y.position = at.floor()
	y.z_index = 10
	add_child(y)
	_popups.append([y, 90])


func _update_popups() -> void:
	for i in range(_popups.size() - 1, -1, -1):
		var pp: Array = _popups[i]
		pp[1] -= 1
		pp[0].position.y -= 0.4
		pp[0].modulate.a = clampf(pp[1] / 30.0, 0.0, 1.0)
		if pp[1] <= 0:
			pp[0].queue_free()
			_popups.remove_at(i)


func sound(name: String) -> void:
	if sound_player.is_valid():
		sound_player.call(name)
	else:
		Ses.play(name)


var boss_frame := -1


func boss_appears(b) -> void:
	boss = b
	boss_frame = frame
	# the boss fights alone: ordinary enemies on screen blow up
	for e in enemies:
		if e != b and not e.is_boss and not e.dying and not e.removed and not e.has_method("picked_up") \
				and e.hp < 0xf0 and not (e is EnemyBullet):
			e.start_explosion()
	cam_max_x = cam.x
	Ses.song(boss_muzik)
	hud.warning()
	hud.dosya_goster(b)
	sound("warning")


## A mid-boss is beaten: the screen scrolls on and the level's song returns.
func mid_boss_done(b) -> void:
	if hit_log and boss_frame >= 0:
		hit_log.store_line("#ara,%d,%d" % [frame - boss_frame, deaths])
		hit_log.flush()
	if boss == b:
		boss = null
		boss_frame = -1
	cam_max_x = INF
	Ses.song(muzik)
	hud.show_note("YOL AÇIK!")


## Locks the screen for a boss fight: the camera stops with its left edge at
## `want` (or where it already is, and never past the level's right end).
## Returns that left edge.
func lock_arena(want: float) -> float:
	cam_max_x = clampf(maxf(want, cam.x), 0.0, maxf(level_size.x - VIEW.x, 0.0))
	return cam_max_x


func player_game_over(_p: Player) -> void:
	# v3.6 co-op: the game is over when nobody is left (a partner out of
	# lives can still take one: START)
	for o in oyuncular:
		if o.state != 0 or o.lives > 0:
			return
	done = true
	Ses.song("oyun_bitti", false)
	finished.emit("game_over")


## v2.0: the level's numbers for the clear screen.
func istatistik() -> Dictionary:
	return {"puan": score - bas_puan, "sure": frame, "olum": deaths, "oldurulen": oldurulen,
		"atis": atis, "isabet": isabet}


func state_for_next() -> Dictionary:
	var out := {"lives": player.lives + (1 if player.state == 2 else 0), "weapon": player.weapon,
		"rapid": player.rapid, "score": score}
	if player2:
		out["lives2"] = maxi(1, player2.lives + (1 if player2.state == 2 else 0))
		out["weapon2"] = player2.weapon
		out["rapid2"] = player2.rapid
		if out["lives"] <= 0:
			out["lives"] = 1
	return out


# -------------------------------------------------------------- collision --

## v3.6: is there a ladder or a rope at this point?
func tirmanilir(x: float, y: float) -> bool:
	return tirmanma.has(Vector2i(floori(x) >> 4, floori(y) >> 4))


## v3.6: the moving platform whose top these feet are on (or null).
func platform_bul(x: float, ayak_y: float, vy: float):
	for p in platformlar:
		if is_instance_valid(p) and not p.removed and p.ustunde_mi(x, ayak_y, vy):
			return p
	return null


func col_at(x: float, y: float) -> int:
	var cx := floori(x) >> 4
	var cy := floori(y) >> 4
	if cx < 0 or cy < 0 or cx >= gw or cy >= gh:
		return 0
	return grid[cy * gw + cx]


## An incline's "main" cells only count in their lower half
func bg_collision_code(x: float, y: float) -> int:
	var code := col_at(x, y)
	if code >= 6 and code <= 0x0b and (floori(y) & 15) < INCLINE_POS[code - 6]:
		return 0
	return code


## Changes one cell's collision code at run time (doors, bridges...)
func set_collision(x: float, y: float, code: int) -> void:
	var cx := floori(x) >> 4
	var cy := floori(y) >> 4
	if cx >= 0 and cy >= 0 and cx < gw and cy < gh:
		grid[cy * gw + cx] = code


func is_wall(x: float, y: float) -> bool:
	var c := col_at(x, y)
	return c == 2 or c == 3


## The cell at (x, y) and, depending on where y is within its cell, the cells
## above it within `range` pixels
func wall_in_range(x: float, y: float, range := 0x0c) -> bool:
	if is_wall(x, y):
		return true
	var n := range - (floori(y) & 15)
	if n <= 0:
		return false
	for i in (n >> 4) + 1:
		if is_wall(x, y - 16 * (i + 1)):
			return true
	return false


## Does the background stop upward movement here
func head_blocked(x: float, y: float) -> bool:
	var code := bg_collision_code(x, y)
	if code >= 6:
		code = 2 if incline_bullet_collision else 0
	return code >= 2 and code <= 4


func ground_below(x: float, y: float) -> bool:
	var ty := y + 0x15
	while ty < cam.y + VIEW.y:
		var c := col_at(x, ty)
		if c != 0:
			return not (asit and c == 4)   # v1.9.2: acid is no place to land
		ty += 16
	return false


func can_scroll_up() -> bool:
	return cam.y > 0


## Object Y after landing with its test point `ty` (that many pixels, `off`,
## below the origin) in a cell with collision `code`
func landing_y(x: float, ty: float, code: int, off: float) -> float:
	var y06 := floori(ty)
	var offset_in_cell := y06 & 15
	var a := 9
	if code >= 6 and code <= 0x0b:
		var x04 := floori(x) & 15
		var e := code - 6
		a = EGIM_TABAN[e] + (-(x04 >> 1) if e < 3 else (x04 >> 1))
	return y06 + a - offset_in_cell - floori(off)
