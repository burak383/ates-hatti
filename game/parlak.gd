## Glowing bullet pictures (v1.4): assets/mermi/<name>.png, chosen from the
## bullet pack the player added and shrunk by araclar/grafik/mermiler.py.
## The AYARLAR menu (or kontroller.cfg [ekran] mermiler="klasik") switches
## back to the old small bullets (then `ac()` is false).
class_name Parlak
extends RefCounted

static var _cache := {}


static func ac() -> bool:
	return Ayar.mermi_parlak


static func doku(name: String) -> Texture2D:
	var hd := Sprites.oto_doku("mermi_" + name) if Ayar.evren == 64 else null
	if hd != null:
		return hd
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
