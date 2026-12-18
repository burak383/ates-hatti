## Sprite atlas: res://assets/sprites.png + sprites.json.
## Every frame is [x, y, w, h, ox, oy]: its region in the atlas and the pixel
## (ox, oy) inside it that sits on the object's position. Keys:
##   p_XX_d   player frame XX (d 0 normal, 1 gold flash)
##   e_XX_p   enemy / bullet / item frame XX in palette p (0-3)
##   boss_*   boss parts, hud_* HUD icons
## The images are drawn by araclar/grafik/*.py; edit those or the PNG.
extends Node

const DIR := "res://assets"

var atlas: Texture2D
var index := {}
## v5.12: atlas karelerinin yerine geçen ayrı resimler (Stable Diffusion
## çizimleri): assets/v57/sprite/<anahtar>.png, çapaları capalar.json'da
## ({"anahtar": [ox, oy]}). Varsa atlas yerine onlar gösterilir.
const UST_DIR := "res://assets/v57/sprite"
## v5.42: kullanıcının efekt sayfası (patlama_k_, isabet_k_, kapsul_, balon_, puf_): aynı biçim, ayrı klasör.
const EFEKT_DIR := "res://assets/v542/efekt"
## v5.43: kullanıcının eşya sayfası (esya_kapsul_, esya_sandik_, esya_kalkan_: 4 kareli parıltı döngüleri).
const ESYA_DIR := "res://assets/v543/esya"
## v5.54: kullanıcının taret sayfaları (taret_*, lzr_*, topcu_*): araclar/grafik/v554/taret.py.
const TARET_DIR := "res://assets/v554/taret"
## v5.45: yeni Mavi Komando (OyuncuGorunum.ESKI_MAVI_V545 false iken): eski pg_* kareleri kaldırılır, yerine
## assets/v545/oyuncu karelerine harita.json ile bağlı pg_* anahtarları gelir (eski + yeni karışmaz).
const MAVI_DIR := "res://assets/v545/oyuncu"
var ust := {}       # anahtar -> [Texture2D, ox, oy]

var eksik:= { }
var eksik_say:= false


func _init() -> void:
	setup()


func setup(dir := DIR) -> bool:
	var png := dir.path_join("sprites.png")
	var json := dir.path_join("sprites.json")
	if not FileAccess.file_exists(json):
		return false
	if ResourceLoader.exists(png):
		atlas = load(png)
	else:
		var img := Image.load_from_file(png)
		if img:
			atlas = ImageTexture.create_from_image(img)
	var data = JSON.parse_string(FileAccess.get_file_as_string(json))
	if data is Dictionary:
		index = data
	_ust_yukle()
	return atlas != null and not index.is_empty()


func _ust_yukle() -> void:
	ust.clear()
	for dizin in [UST_DIR, EFEKT_DIR, ESYA_DIR, TARET_DIR]:
		var cj: String = dizin.path_join("capalar.json")
		if not FileAccess.file_exists(cj):
			continue
		var c = JSON.parse_string(FileAccess.get_file_as_string(cj))
		if not c is Dictionary:
			continue
		for k in c:
			var yol: String = dizin.path_join(k + ".png")
			if ResourceLoader.exists(yol):
				ust[k] = [load(yol), float(c[k][0]), float(c[k][1])]
	preload("res://oyun/dusman/asker_sicrama.gd").new().kaydet(ust)
	preload("res://oyun/oyuncu/kizil_kareler.gd").new().kaydet(ust)
	if not OyuncuGorunum.ESKI_MAVI_V545:
		_mavi_yukle()


func _mavi_yukle() -> void:
	for k in ust.keys():
		if str(k).begins_with("pg_"):
			ust.erase(k)
	for k in index.keys():
		if str(k).begins_with("pg_"):
			index.erase(k)
	var cj: String = MAVI_DIR.path_join("capalar.json")
	var hj: String = MAVI_DIR.path_join("harita.json")
	if not FileAccess.file_exists(cj) or not FileAccess.file_exists(hj):
		return
	var c = JSON.parse_string(FileAccess.get_file_as_string(cj))
	var h = JSON.parse_string(FileAccess.get_file_as_string(hj))
	if not (c is Dictionary and h is Dictionary):
		return
	var ham := {}
	for k in c:
		var yol: String = MAVI_DIR.path_join(k + ".png")
		if ResourceLoader.exists(yol):
			ham[k] = [load(yol), float(c[k][0]), float(c[k][1])]
	for k in h:
		if ham.has(h[k]):
			ust[k] = ham[h[k]]


## v5.42: `ust` karesini bir CanvasItem'ın _draw()'ında `p` çapa noktasına çizer (silah kapsülü).
## Kare yoksa false döner.
func ust_ciz(ci: CanvasItem, key: String, p: Vector2, renk := Color.WHITE) -> bool:
	var u = ust.get(key)
	if u == null:
		return false
	ci.draw_texture(u[0], p + Vector2(-u[1], -u[2]), renk)
	return true


func make_sprite() -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = atlas
	s.region_enabled = true
	s.centered = false
	s.visible = false
	return s


## v2.0: enemy art sets. Frames of the set's running soldier (0 = the set
## only recolours some frames, see Enemy.sprite_key).
var _kos := {}


func kos_sayisi(ds: String) -> int:
	if not _kos.has(ds):
		var n := 0
		while has("%s_kos_%d" % [ds, n]):
			n += 1
		_kos[ds] = n
	return _kos[ds]


## Bir kare dizisinin ("<set>_uc", "<set>_kos", "<set>_pike") kare sayısı.
var _seri := {}


func seri_sayisi(on: String) -> int:
	if not _seri.has(on):
		var n := 0
		while has("%s_%d" % [on, n]):
			n += 1
		_seri[on] = n
	return _seri[on]


## The set whose flying frames ("<set>_uc_0..7", "<set>_pike_0..7") a set's
## drones use: its own, else level 3's Reaperbot.
func ucan_seti(ds: String) -> String:
	return ds if has(ds + "_uc_0") else "m"


## A set's drone body box.
func ucan_kutu(ds: String) -> Rect2:
	var u := ucan_seti(ds)
	if u == "m":
		return Rect2(-13, -16, 26, 30)
	var o = index.get(u + "_uc_0")
	return Rect2(-o[4] + 3, -o[5] + 3, o[2] - 6, o[3] - 6)


func has(key: String) -> bool:
	return index.has(key) or ust.has(key)


## Shows frame `key` on `s` (mirrored around the origin when flipped);
## hides the sprite if there is no such frame.
var _doku := {}
func _stil(s:Sprite2D, key:String)->void:
	if s.material != null and not _doku.values().has(s.material):
		return
	if Ayar.evren == 16 or key.begins_with("hud_"):
		s.material = null
		return
	if not _doku.has(Ayar.evren):
		var m := ShaderMaterial.new()
		m.shader = preload("res://game/evren_figuru.gdshader")
		m.set_shader_parameter("arsiv",Ayar.evren==8)
		_doku[Ayar.evren]=m
	s.material = _doku[Ayar.evren]

func show(s: Sprite2D, key: String, flip_h := false, flip_v := false) -> void:
	if Ayar.evren!=16 or not _doku.is_empty():
		_stil(s,key)
	var u = ust.get(key)
	if u != null:
		var t: Texture2D = u[0]
		s.texture = t
		s.region_enabled = false
		s.visible = true
		s.flip_h = flip_h
		s.flip_v = flip_v
		var w := float(t.get_width())
		var h := float(t.get_height())
		s.offset = Vector2(u[1] - w if flip_h else -u[1], u[2] - h if flip_v else -u[2])
		return
	var o = index.get(key)
	if o == null:
		s.visible = false
		if eksik_say and key != "" and key != "-":
			eksik[key] = int(eksik.get(key, 0)) + 1
		return
	if s.texture != atlas:
		s.texture = atlas
		s.region_enabled = true
	s.visible = true
	s.region_rect = Rect2(o[0], o[1], o[2], o[3])
	s.flip_h = flip_h
	s.flip_v = flip_v
	s.offset = Vector2(o[4] - o[2] if flip_h else -o[4], o[5] - o[3] if flip_v else -o[5])


func enemy_key(code: int, attr: int) -> String:
	return "e_%02x_%d" % [code & 0x7f, attr & 3]


## Draws frame `key` with its origin at `pos` on a CanvasItem (editor previews).
func draw_on(ci: CanvasItem, key: String, pos := Vector2.ZERO, modulate := Color.WHITE) -> bool:
	var o = index.get(key)
	if o == null or atlas == null:
		return false
	ci.draw_texture_rect_region(atlas, Rect2(pos - Vector2(o[4], o[5]), Vector2(o[2], o[3])),
		Rect2(o[0], o[1], o[2], o[3]), modulate)
	return true
