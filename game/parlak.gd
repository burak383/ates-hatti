## Glowing bullet pictures (v1.4): assets/mermi/<name>.png, chosen from the
## bullet pack the player added and shrunk by araclar/grafik/mermiler.py.
## kontroller.cfg [ekran] mermiler="klasik" switches back to the old small
## bullets (then `ac()` is false).
class_name Parlak
extends RefCounted

static var _cache := {}
static var _ac := -1


static func ac() -> bool:
	if _ac < 0:
		_ac = 1
		var cfg := ConfigFile.new()
		for path in [OS.get_executable_path().get_base_dir().path_join("kontroller.cfg"), "res://kontroller.cfg"]:
			if cfg.load(path) == OK:
				_ac = 0 if str(cfg.get_value("ekran", "mermiler", "parlak")).to_lower() == "klasik" else 1
				break
	return _ac == 1


static func doku(name: String) -> Texture2D:
	var path := "res://assets/mermi/%s.png" % name
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]


## A sprite for glowing bullets: centred and smooth when turned.
static func sprite() -> Sprite2D:
	var s := Sprite2D.new()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.visible = false
	return s


## Shows picture `name` on `s` pointing along `dir` (the pictures point
## right); a long streak is shifted so its bright head is on the bullet.
static func goster(s: Sprite2D, name: String, dir := Vector2.ZERO) -> void:
	var t := doku(name)
	if t == null:
		s.visible = false
		return
	s.texture = t
	s.visible = true
	s.rotation = dir.angle() if dir != Vector2.ZERO else 0.0
	var w := t.get_width()
	s.offset = Vector2(-w / 2.0 + 4.0, 0.0) if w > t.get_height() * 1.6 else Vector2.ZERO
