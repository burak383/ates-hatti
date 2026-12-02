## Pixel text (v1.5) in the open pixel fonts Jersey 10 (small, capitals
## 10 px) and Jersey 15 (big, capitals 15 px), prepared by
## araclar/grafik/yazi_tipi.py into res://assets/yazi/. Letters have their
## own widths, Turkish capitals and small letters are real ones, and a dark
## outline keeps text readable on any background.
## Lines are separated by "\n"; the position is the top-left (or top-centre /
## top-right) of the first line's capitals.
@tool
class_name Yazi
extends Node2D

enum Hiza { SOL, ORTA, SAG }
enum { KUCUK, BUYUK }

@export_multiline var text := "":
	set(v):
		# v4.0: shown in the chosen language (Dil; Turkish as written)
		_ham = v
		text = v if Engine.is_editor_hint() else Dil.cevir(v)
		queue_redraw()
@export var color := Color.WHITE:
	set(v):
		color = v
		queue_redraw()
@export var hiza := Hiza.SOL:
	set(v):
		hiza = v
		queue_redraw()
## Font: KUCUK (small) or BUYUK (big).
@export var boyut := KUCUK:
	set(v):
		boyut = v
		queue_redraw()
## Pixel size multiplier.
@export_range(1, 4) var olcek := 1:
	set(v):
		olcek = v
		queue_redraw()
## Dark outline around the letters.
@export var cerceve := true:
	set(v):
		cerceve = v
		queue_redraw()
@export var cerceve_renk := Color(0.06, 0.03, 0.12):
	set(v):
		cerceve_renk = v
		queue_redraw()
## Extra drop shadow one pixel down-right of the outline.
@export var golge := false:
	set(v):
		golge = v
		queue_redraw()
## Extra pixels between letters.
@export var aralik := 0:
	set(v):
		aralik = v
		queue_redraw()

## v5.44: italik (0 = dik; 0,25 civarı hafif yatık): her satır taban çizgisinden yana kaydırılır.
@export var egik := 0.0:
	set(v):
		egik = v
		queue_redraw()

var _ham := ""                 # v5.53: çevrilmemiş metin (giriş türü değişince yeniden çevrilir)


func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		Dil.izle(_girdi_yenile)


func _girdi_yenile() -> void:
	if _ham != "" and Dil.cevir(_ham) != text:
		text = _ham


const DOSYA := ["kucuk", "buyuk"]
static var _fonts := {}


static func _font(b: int) -> Dictionary:
	var name: String = DOSYA[clampi(b, 0, 1)]
	if not _fonts.has(name):
		var f := {}
		var png := "res://assets/yazi/%s.png" % name
		f.tex = load(png) if ResourceLoader.exists(png) else null
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/yazi/%s.json" % name))
		f.meta = d if d is Dictionary else {"cap": 10, "line": 16, "cell_h": 16, "glyphs": {}}
		_fonts[name] = f
	return _fonts[name]


static func upper_tr(s: String) -> String:
	return s.replace("i", "İ").replace("ı", "I").to_upper()


static func _glyph(meta: Dictionary, ch: String) -> Array:
	var g = meta.glyphs.get(ch)
	if g == null:
		g = meta.glyphs.get(upper_tr(ch), meta.glyphs.get("?"))
	return g


static func _line_width(meta: Dictionary, line: String, extra: int) -> int:
	var w := 0
	for i in line.length():
		w += int(_glyph(meta, line[i])[5]) + extra
	return maxi(0, w - extra - 1)


## Width in pixels of the widest line of `s`.
static func width_of(s: String, b := KUCUK, scale := 1, extra := 0) -> int:
	if not Engine.is_editor_hint():
		s = Dil.cevir(s)
	var meta: Dictionary = _font(b).meta
	var w := 0
	for line in s.split("\n"):
		w = maxi(w, _line_width(meta, line, extra))
	return w * scale


## Distance between lines.
static func line_height(b := KUCUK, scale := 1) -> int:
	return int(_font(b).meta.line) * scale


## Height of the capitals.
static func cap_height(b := KUCUK, scale := 1) -> int:
	return int(_font(b).meta.cap) * scale


func _draw() -> void:
	var f := _font(boyut)
	var tex: Texture2D = f.tex
	if tex == null:
		return
	var meta: Dictionary = f.meta
	var ch_h := int(meta.cell_h)
	var s := float(olcek)
	var lines := text.split("\n")
	for pass_i in 3:
		if pass_i == 0 and not golge:
			continue
		if pass_i <= 1 and not cerceve:
			continue
		for li in lines.size():
			var line: String = lines[li]
			var w := _line_width(meta, line, aralik)
			var x := 0.0
			if hiza == Hiza.ORTA:
				x = -floorf(w * s / 2.0)
			elif hiza == Hiza.SAG:
				x = -w * s
			var y := li * float(meta.line) * s
			if egik != 0.0:
				var taban := y + float(meta.cap) * s
				draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-egik, 1), Vector2(egik * taban, 0)))
			for i in line.length():
				var g: Array = _glyph(meta, line[i])
				if int(g[1]) > 0:
					var pos := Vector2(x + float(g[3]) * s, y + float(g[4]) * s)
					if pass_i == 2:
						draw_texture_rect_region(tex, Rect2(pos, Vector2(g[1], g[2]) * s),
							Rect2(int(g[0]) + 1, 1, g[1], g[2]), color)
					else:
						var off := Vector2(s, s) if pass_i == 0 else Vector2.ZERO
						var c := cerceve_renk
						c.a *= color.a * (0.7 if pass_i == 0 else 1.0)
						draw_texture_rect_region(tex, Rect2(pos - Vector2(s, s) + off, Vector2(int(g[1]) + 2, int(g[2]) + 2) * s),
							Rect2(int(g[0]), ch_h, int(g[1]) + 2, int(g[2]) + 2), c)
				x += (float(g[5]) + aralik) * s
		if egik != 0.0:
			draw_set_transform_matrix(Transform2D.IDENTITY)
