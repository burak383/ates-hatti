## Bataklık uzaylısı: sana doğru sürünür, birkaç adım kalınca atılır. 4 isabet.
extends Dusman

const G := 720.0

var _t := 0
var _sola := true
var _havada := false


var _hazir := 0

func _draw() -> void:
	if not olu and _hazir>0:
		Takim.hamle_isareti(self,-1.0 if _sola else 1.0,_hazir)


func kur() -> void:
	puan = 500
	can.kur(4)
	kutular(0, Rect2(-16, -12, 32, 27), Rect2(-16, -12, 32, 27))
	govde_kur(15.0, 8.0, 20.0)
	yere_otur()
	_t = 40 + randi() % 40


func davran(delta: float) -> void:
	_t += 1
	var o = en_yakin_oyuncu()
	if _havada:
		velocity.y += G * delta
		move_and_slide()
		if is_on_floor() and velocity.y >= 0.0:
			_havada = false
			velocity = Vector2.ZERO
			_t = 0
		anahtar = "uzayli_zipla"
		kod_attr = 0x40 if _sola else 0
		return
	if _hazir>0:
		_hazir -= 1
		anahtar = "uzayli_hazir"
		queue_redraw()
		yuru(0.,0.,delta,15.,G)
		if _hazir==0 and is_on_floor():
			_havada = true
			if o:
				_sola = Takim.ongoru(self, o, 0.4).x < global_position.x      # 12.28: üstünden atlayanın ineceği yana
			velocity = Vector2((-1.0 if _sola else 1.0) * 120.0, -216.0)
			dunya.ses("creature_jump")
		return
	if o:
		_sola = o.global_position.x < global_position.x
	var yurudu := yuru(-1.0 if _sola else 1.0, 45.0, delta, 15.0, G)
	if o and _t > 70 and is_on_floor():
		var d: float = absf(o.global_position.x - global_position.x)
		if d < 110 and d > 30:
			_hazir = 12
			queue_redraw()
	anahtar = "uzayli_yuru_%d" % ((_t >> 3) % 6) if yurudu or not Sprites.has("uzayli_dur_0") else "uzayli_dur_%d" % ((_t >> 3) % 4)
	kod_attr = 0x40 if _sola else 0


func oldu() -> void:
	queue_redraw()
	patla()
