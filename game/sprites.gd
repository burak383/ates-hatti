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
	return atlas != null and not index.is_empty()


func make_sprite() -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = atlas
	s.region_enabled = true
	s.centered = false
	s.visible = false
	return s


func has(key: String) -> bool:
	return index.has(key)


## Shows frame `key` on `s` (mirrored around the origin when flipped);
## hides the sprite if there is no such frame.
func show(s: Sprite2D, key: String, flip_h := false, flip_v := false) -> void:
	var o = index.get(key)
	if o == null:
		s.visible = false
		return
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
