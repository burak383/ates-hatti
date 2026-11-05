## Yürüyen bant: üstündekini ">" sağa, "<" sola iter (zeminin hızı:
## Godot'nun platform hızı). attrs: hücre sayısı + "<" için 100.
extends HareketliZemin

const ITME := 36.0             # px/s

var _parcalar: Array[Sprite2D] = []
var _t := 0
var _itme := ITME


func kur_mekanik() -> void:
	var n := attrs % 100
	if n <= 0:
		n = 1
	genis = n * 16.0
	_itme = -ITME if attrs >= 100 else ITME
	# zeminin 1 px üstünde: ayak bantta dursun, alttaki karoda değil
	position.y -= 1.0
	constant_linear_velocity = Vector2(_itme, 0)
	var tex: Texture2D = load("res://assets/v36/mekanik/bant.png")
	for i in n:
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.region_enabled = true
		s.position = Vector2(i * 16, 0)
		add_child(s)
		_parcalar.append(s)


func _ready() -> void:
	super._ready()
	# bant yerinden oynamaz; itme sabit doğrusal hızla
	sync_to_physics = false


func adim() -> void:
	_t += 1
	if _t % 20 == 0:
		for o in dunya.oyuncular:
			if o.canli() and o.is_on_floor() and o.get_last_slide_collision() \
					and o.get_last_slide_collision().get_collider() == self:
				ses("belt")
				break
	var f := (_t / 5) % 4
	if _itme < 0:
		f = 3 - f
	var n := _parcalar.size()
	for i in n:
		var col := 1 + (i % 2)
		if i == 0:
			col = 0
		elif i == n - 1:
			col = 3
		_parcalar[i].region_rect = Rect2(col * 16, f * 16, 16, 16)
