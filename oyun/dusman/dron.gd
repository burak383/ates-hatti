## Saldırı dronu: sağdan gelir, oyuncunun önünde ve yukarısında süzülür,
## nişanlı atar, arada oyuncuya pike yapıp geri tırmanır; bir süre sonra
## gider. attrs 1: daha saldırgan.
extends Dusman

const EN_HIZ := 78.0
const PIKE_HIZ := 144.0

var _t := 0
var _taraf := 1.0
var _salinim := 0.0
var _pike := 0
var _pike_yon := Vector2.ZERO
var _bekle := 0
var _ates := 0
var _evre := 1


func kur() -> void:
	puan = 400
	var kutu := Rect2(-9, -6, 18, 12)
	var n := 2
	if dunya.dusman_seti != "" and Sprites.kos_sayisi(dunya.dusman_seti) > 0:
		kutu = Sprites.ucan_kutu(dunya.dusman_seti)
		n = 3
	can.kur(n)
	kutular(0, kutu, kutu.grow(-3))
	_ates = ilk_ates(70)
	_pike = ates_arasi(200 if attrs & 1 == 0 else 130)
	_salinim = randf() * TAU
	kod = 0x50
	ekrandan_cikinca_git = false


## 12.28: üstüne gelen mermiden yana kaçar; iki dron oyuncunun iki yanını tutar.
var _kac := Vector2.ZERO
var _kac_t := 0                 # > 0 kaçıyor, < 0 yeniden bakana kadar bekliyor

func _kacin(delta: float) -> void:
	if _kac_t > 0:
		position += _kac * minf(_kac_t / 8.0, 1.0) * delta
		_kac_t = _kac_t - 1 if _kac_t > 1 else -60
	elif _kac_t < 0:
		_kac_t += 1
	elif _t % 3 == 0:
		_kac = Takim.kacis(self, 15.0, 0.26) * 130.0
		if _kac != Vector2.ZERO:
			_kac_t = 14 if randf() < 0.75 * Takim.zeka() else -30


func _yan_sec(op: Vector2) -> void:
	for e in get_tree().get_nodes_in_group("dusman"):
		if e != self and e is Dusman and e.tur == "drone" and e.dunya == dunya and not e.olu and e._evre == 1 and e._taraf == _taraf and e.get_index() < get_index():
			if op.x - dunya.cam.x > 120:
				_taraf = -_taraf
			return


func davran(delta: float) -> void:
	_t += 1
	var s: Vector2 = global_position - dunya.cam
	if s.x < -40 or s.x > Dunya.VIEW.x + 64 or s.y < -80 or s.y > 280:
		queue_free()
		return
	var o = en_yakin_oyuncu()
	var op: Vector2 = hedef_noktasi(o) if o else global_position
	match _evre:
		1:
			var hedef := global_position
			if o:
				if _t % 60 == 0:
					_yan_sec(op)
				_kacin(delta)
				hedef = Vector2(op.x + 64 * _taraf, op.y - 64)
				hedef.y = clampf(hedef.y, dunya.cam.y + 24, dunya.cam.y + 140)
				hedef.x = clampf(hedef.x, dunya.cam.x + 40, dunya.cam.x + Dunya.VIEW.x - 20)
			_salinim += 0.08
			hedef.y += sin(_salinim) * 6.0
			var d := hedef - global_position
			velocity = d.limit_length(EN_HIZ * delta) / delta if d.length() > 1.0 else Vector2.ZERO
			position += velocity * delta
			kod = 0x50 + ((_t >> 2) & 1)
			kod_attr = 0x40 if o and op.x < global_position.x else 0
			if _t >= 1100:
				_evre = 3
				return
			_ates -= 1
			if _ates <= 0 and o:
				nisanla_ates(global_position + Vector2(-18 if kod_attr & 0x40 else 18, 4), 1, _t % 2 == 0)
				_ates = ates_arasi(110)
			_pike -= 1
			if _pike <= 0 and o and absf(op.x - global_position.x) < 120:
				_pike_yon = (Takim.ongoru(self, o, global_position.distance_to(op) / PIKE_HIZ, 44.0) + Vector2(0, -8) - global_position).normalized()
				_bekle = 48
				_evre = 2
				dunya.ses("dive")
		2:
			_bekle -= 1
			if _bekle > 20:
				velocity = _pike_yon * PIKE_HIZ
				kod = 0x52
			else:
				velocity = velocity.lerp(Vector2(0, -72), 0.15)
				kod = 0x50 + ((_t >> 2) & 1)
			position += velocity * delta
			var c: int = dunya.fizik.kod_px(global_position + Vector2(0, 6))
			if c >= 2 and c != 4:
				global_position.y -= 2.0
				_bekle = mini(_bekle, 20)
			if _bekle <= 0:
				_pike = ates_arasi(220 if attrs & 1 == 0 else 140)
				_evre = 1
		3:
			position += Vector2(60, -96) * delta
			kod = 0x50 + ((_t >> 2) & 1)


func oldu() -> void:
	patla(true)


func _hd_goster() -> void:
	var n := (_t / 4) % 4
	if _evre == 2:
		if _bekle > 20:
			n = 4 if _bekle > 43 else (6 if _pike_yon.y > 0.65 else 5)
		elif _bekle > 14:
			n = 7
	_hd_poz(true,n,Vector2.ZERO)
