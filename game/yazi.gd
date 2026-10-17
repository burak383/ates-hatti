## Pixel text drawn with the game's 5x7 font (res://assets/font.png).
## Lines are separated by "\n"; lower case is shown in capitals.
@tool
class_name Yazi
extends Node2D

enum Hiza { SOL, ORTA, SAG }

@export_multiline var text := "":
	set(v):
		text = v
		queue_redraw()
@export var color := Color.WHITE:
	set(v):
		color = v
		queue_redraw()
@export var hiza := Hiza.SOL:
	set(v):
		hiza = v
		queue_redraw()
## Pixel size multiplier.
@export_range(1, 4) var olcek := 1:
	set(v):
		olcek = v
		queue_redraw()
@export var golge := true:
	set(v):
		golge = v
		queue_redraw()

const ADV := 6
const LINE := 10

static var _tex: Texture2D
static var _map := {}


static func _load() -> void:
	if _tex:
		return
	_tex = load("res://assets/font.png")
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/font.json"))
	if d is Dictionary:
		_map = d


static func upper_tr(s: String) -> String:
	return s.replace("i", "İ").replace("ı", "I").to_upper()


static func width_of(s: String, scale := 1) -> int:
	var w := 0
	for line in s.split("\n"):
		w = max(w, line.length() * ADV * scale - scale)
	return w


func _draw() -> void:
	_load()
	if _tex == null:
		return
	var lines := upper_tr(text).split("\n")
	for li in lines.size():
		var line: String = lines[li]
		var w := line.length() * ADV * olcek - olcek
		var x0 := 0.0
		if hiza == Hiza.ORTA:
			x0 = -floorf(w / 2.0)
		elif hiza == Hiza.SAG:
			x0 = -w
		var y := li * LINE * olcek
		for i in line.length():
			var idx = _map.get(line[i])
			if idx == null:
				idx = _map.get("?")
			var src := Rect2(idx * 8, 0, 8, 8)
			var dst := Rect2(x0 + i * ADV * olcek, y, 8 * olcek, 8 * olcek)
			if golge:
				draw_texture_rect_region(_tex, Rect2(dst.position + Vector2(olcek, olcek), dst.size), src,
					Color(0.05, 0.03, 0.1, color.a))
			draw_texture_rect_region(_tex, dst, src, color)
