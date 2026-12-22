## Asansör: iki halata asılı 3 hücrelik platform. Altta bekler, `attrs`
## hücre (0 = 6) yükselir, tepede bekler, iner.
extends HareketliZemin

const HIZ := 0.75
const BEKLE := 70

var _alt := 0.0
var _tepe := 0.0
var _yon := -1.0
var _bekle := 40
var _kablo: Kablo


class Kablo extends Node2D:
	var tepe := 0.0
	var genis := 48.0

	func _draw() -> void:
		if Ayar.evren == 64:
			for x in [6.5, genis - 6.5]:
				draw_line(Vector2(x, tepe), Vector2(x, 0), Color(0.05, 0.04, 0.08), 2.2, true)
				draw_line(Vector2(x, tepe), Vector2(x, 0), Color(0.55, 0.58, 0.68), 1.1, true)
			CizHD.levha(self, Rect2(0, tepe - 8, genis, 8), Color("9aa6c4"), Color("30364e"), 1.4)
			for x in [6.5, genis - 6.5]:
				CizHD.pul(self, Vector2(x, tepe - 3), 2.6, Color("d99a40"))
			return
		for x in [6.0, genis - 7.0]:
			draw_rect(Rect2(x - 1, tepe, 3, -tepe), Color(0.05, 0.04, 0.08))
			draw_rect(Rect2(x, tepe, 1, -tepe), Color(0.55, 0.58, 0.68))
		draw_rect(Rect2(0, tepe - 8, genis, 8), Color(0.08, 0.06, 0.12))
		draw_rect(Rect2(1, tepe - 7, genis - 2, 6), Color(0.3, 0.32, 0.45))
		draw_rect(Rect2(1, tepe - 7, genis - 2, 1), Color(0.6, 0.64, 0.78))
		for x in [6.0, genis - 7.0]:
			draw_rect(Rect2(x - 2, tepe - 5, 5, 4), Color(0.85, 0.6, 0.25))


func kur_mekanik() -> void:
	var n := attrs if attrs > 0 else 6
	_alt = position.y
	_tepe = position.y - n * 16.0
	_kablo = Kablo.new()
	_kablo.genis = genis
	add_child(_kablo)
	var s := Sprite2D.new()
	Sprites.mekanik_ver(s, "asansor")
	s.centered = false
	add_child(s)


func adim() -> void:
	if _bekle > 0:
		_bekle -= 1
		if _bekle == 0:
			ses("lift")
	else:
		position.y += HIZ * _yon
		if position.y <= _tepe:
			position.y = _tepe
			_yon = 1.0
			_bekle = BEKLE
			ses("lift_stop")
		elif position.y >= _alt:
			position.y = _alt
			_yon = -1.0
			_bekle = BEKLE
			ses("lift_stop")
	_kablo.tepe = _tepe - position.y - 2.0
	_kablo.queue_redraw()
