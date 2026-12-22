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
			if str(k).begins_with("pg_") and not OyuncuGorunum.ESKI_MAVI_V545:
				continue    # yerini _mavi_yukle alır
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
	if Ayar.evren == 64:
		_doku[64] = PikselHD.malzeme
	elif not _doku.has(Ayar.evren):
		var m := ShaderMaterial.new()
		m.shader = preload("res://game/evren_figuru.gdshader")
		m.set_shader_parameter("arsiv",Ayar.evren==8)
		_doku[Ayar.evren]=m
	s.material = _doku[Ayar.evren]

func _show_now(s: Sprite2D, key: String, flip_h: bool, flip_v: bool) -> void:
	if Ayar.evren == 64 and _hd16_ciz(s, key, flip_h, flip_v):
		return
	if s.has_meta("hd16"):
		_hd16_birak(s)
	if Ayar.evren == 64 and _oto_ciz(s, key, flip_h, flip_v):
		return
	if s.has_meta("oto"):
		s.texture_filter = s.get_meta("oto")
		s.remove_meta("oto")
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


## Refresh HD-backed sprites when the selected universe changes. A few boss
## parts keep a stable texture between state changes, so they cannot rely on a
## future show() call to leave HD or enter HD.
var _hd16_shown: Dictionary = {}
var _hd16_evren := -1
var _hd16_calls := 0


func show(s: Sprite2D, key: String, flip_h := false, flip_v := false) -> void:
	_hd16_hazirla()
	var id := s.get_instance_id()
	if _hd16.has(key) or _oto.has(key) or s.has_meta("oto") or s.has_meta("hd16") or _hd16_shown.has(id):
		_hd16_shown[id] = [weakref(s), key, flip_h, flip_v]
	_hd16_calls += 1
	if _hd16_calls % 512 == 0:
		_hd16_temizle()
	if _hd16_evren != Ayar.evren:
		_hd16_evren = Ayar.evren
		var sil: Array[int] = []
		for sid in _hd16_shown:
			var kayit: Array = _hd16_shown[sid]
			var sprite_ref: Sprite2D = kayit[0].get_ref()
			if not is_instance_valid(sprite_ref):
				sil.append(sid)
				continue
			var was_visible := sprite_ref.visible
			_show_now(sprite_ref, kayit[1], kayit[2], kayit[3])
			sprite_ref.visible = was_visible
			sprite_ref.reset_physics_interpolation()
		for sid in sil:
			_hd16_shown.erase(sid)
	_show_now(s, key, flip_h, flip_v)


func _hd16_temizle() -> void:
	var sil: Array[int] = []
	for sid in _hd16_shown:
		var kayit: Array = _hd16_shown[sid]
		if not is_instance_valid(kayit[0].get_ref()):
			sil.append(sid)
	for sid in sil:
		_hd16_shown.erase(sid)


func enemy_key(code: int, attr: int) -> String:
	return "e_%02x_%d" % [code & 0x7f, attr & 3]


## v12.15: Ağır Mech, Giga-Drake ve Akbaba için HD kaplama (assets/hd/p16).
## tablo.json: anahtar -> [doku, ölçek, x0, y0, x1, y1 (eski karenin yerel kutusu), dönüş°, dikey çevir, r, g, b].
## Retro evrenlerde ve tabloda olmayan anahtarlarda eski kareler aynen çizilir.
const HD16_DIR := "res://assets/hd/p16/"
var _hd16 := {}
var _hd16_doku := {}


func _hd16_hazirla() -> void:
	if _hd16.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(HD16_DIR + "tablo.json"))
		_hd16 = j if j is Dictionary else {"-": null}
		var o = JSON.parse_string(FileAccess.get_file_as_string(OTO_DIR + "oto.json"))
		_oto = o if o is Dictionary else {}


func _hd16_texture(ad: String) -> Texture2D:
	var t: Texture2D = _hd16_doku.get(ad)
	if t == null:
		t = load(HD16_DIR + ad + ".png")
		_hd16_doku[ad] = t
	return t


func hd16_rotation(key: String, flip_h: bool = false, flip_v: bool = false) -> float:
	_hd16_hazirla()
	var v = _hd16.get(key)
	if not v is Array or Ayar.evren != 64:
		return 0.0
	# Reflection reverses the sign of a texture's authored angle. Match the
	# flip applied in _hd16_ciz(), including the table's built-in vertical flip.
	var mirrored: bool = flip_h != (flip_v != bool(v[7]))
	var angle := deg_to_rad(float(v[6]))
	return -angle if mirrored else angle


## HD texture and source crop corresponding to an old local hit rectangle.
## Returns [texture, source rect, scale, rotation, local position].
func hd16_bolge(key: String, r: Rect2) -> Array:
	_hd16_hazirla()
	var v = _hd16.get(key)
	if not v is Array:
		return []
	var t := _hd16_texture(str(v[0]))
	if t == null:
		return []
	var frame := Rect2(float(v[2]), float(v[3]), float(v[4]) - float(v[2]), float(v[5]) - float(v[3]))
	if frame.size.x <= 0.0 or frame.size.y <= 0.0:
		return []
	var clipped := r.intersection(frame)
	if clipped.size.x <= 0.0 or clipped.size.y <= 0.0:
		return []
	var sx := float(t.get_width()) / frame.size.x
	var sy := float(t.get_height()) / frame.size.y
	var region := Rect2((clipped.position - frame.position) * Vector2(sx, sy), clipped.size * Vector2(sx, sy))
	region = region.intersection(Rect2(Vector2.ZERO, Vector2(t.get_width(), t.get_height())))
	if region.size.x <= 0.0 or region.size.y <= 0.0:
		return []
	return [t, region, float(v[1]), deg_to_rad(float(v[6])), clipped.position]

func _hd16_ciz(s: Sprite2D, key: String, flip_h: bool, flip_v: bool) -> bool:
	_hd16_hazirla()
	var v = _hd16.get(key)
	if v == null:
		return false
	var t := _hd16_texture(str(v[0]))
	if t == null:
		return false
	var yeni := not s.has_meta("hd16")
	if yeni:
		s.set_meta("hd16", [s.scale, s.rotation, s.texture_filter, s.self_modulate, s.material])
	var eski: Array = s.get_meta("hd16")
	var k: float = v[1]
	if s.material == null or _doku.values().has(s.material):
		s.material = null
	s.texture = t
	s.region_enabled = false
	s.visible = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.flip_h = flip_h
	s.flip_v = flip_v != bool(v[7])
	s.scale = eski[0] * k
	s.rotation = deg_to_rad(float(v[6]))
	s.self_modulate = Color(v[8], v[9], v[10])
	var x0: float = v[2]
	var y0: float = v[3]
	var x1: float = v[4]
	var y1: float = v[5]
	s.offset = Vector2((-x1 if flip_h else x0) / k, (-y1 if flip_v else y0) / k)
	if yeni:      # ilk ölçek ara değerlenirse parça bir kare dev görünür
		s.reset_physics_interpolation.call_deferred()
	return true

func _hd16_birak(s: Sprite2D) -> void:
	var e: Array = s.get_meta("hd16")
	s.remove_meta("hd16")
	s.scale = e[0]
	s.rotation = e[1]
	s.texture_filter = e[2]
	s.self_modulate = e[3]
	s.material = e[4]


## v12.19: HD kareler (assets/hd/oto, üretim: araclar/grafik/hd_oto/uret.py). oto.json: anahtar -> [ox, oy, w, h].
## Doku 4-8 kat büyüktür ama oyun ölçüsünde (w x h) görünür: düğümün ölçeğine, dönüşüne ve malzemesine dokunulmaz.
const OTO_DIR := "res://assets/hd/oto/"
var _oto := {}
var _oto_doku := {}


func oto_doku(key: String) -> Texture2D:
	_hd16_hazirla()
	if _oto_doku.has(key):
		return _oto_doku[key]
	var v = _oto.get(key)
	if v == null:
		return null
	var t0 := Olcum.basla()
	var im: Image = load(OTO_DIR + key + ".png")
	if im == null:
		return null
	oto_koy(key, im)
	Olcum.bitir("oto yukle " + key, t0, 0.5)
	return _oto_doku.get(key)


## Önceden (arka planda) yüklenen kareyi dokuya çevirir (OnYukleyici).
func oto_koy(key: String, im: Image) -> void:
	var v = _oto.get(key)
	if v == null or _oto_doku.has(key):
		return
	var t := CizHD.doku(im)
	t.set_size_override(Vector2i(int(v[2]), int(v[3])))
	_oto_doku[key] = t


## Mekanik parça dokusu (assets/v36/mekanik); HD görünümde mek_<ad> karesi.
func mekanik(ad: String) -> Texture2D:
	var t := oto_doku("mek_" + ad) if Ayar.evren == 64 else null
	return t if t != null else load("res://assets/v36/mekanik/%s.png" % ad)


func mekanik_ver(s: Sprite2D, ad: String) -> void:
	s.texture = mekanik(ad)
	if s.texture is ImageTexture:
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _oto_ciz(s: Sprite2D, key: String, flip_h: bool, flip_v: bool) -> bool:
	var v = _oto.get(key)
	if v == null:
		return false
	var t := oto_doku(key)
	if t == null:
		return false
	if not s.has_meta("oto"):
		s.set_meta("oto", s.texture_filter)
	if _doku.values().has(s.material):
		s.material = null
	s.texture = t
	s.region_enabled = false
	s.visible = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.flip_h = flip_h
	s.flip_v = flip_v
	s.offset = Vector2(v[0] - v[2] if flip_h else -v[0], v[1] - v[3] if flip_v else -v[1])
	return true
