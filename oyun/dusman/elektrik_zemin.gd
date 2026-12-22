## Elektrikli zemin: işaretten sağa uzanan plakalar. Lambaları yanıp söner,
## çatırdar, sonra bir saniye üstlerinde şimşek çakar: o sırada üstünde (ya da
## havada değilsen) olma. Yok edilemez. attrs: genişlik (0 = 4) + 16 x evre.
extends Dusman

const KAPALI := 120
const UYAR := 48
const ACIK := 66

var _t := 0
var _evre := 0
var _genis := 4
var _parcalar: Array = []
var _alan: Area2D
var _isik: PointLight2D


func kur() -> void:
	can.zirhli = true
	yere_otur(0)
	global_position = Vector2(floorf(global_position.x / 16.0) * 16.0,
		floorf((global_position.y + 15.0) / 16.0) * 16.0)
	_genis = attrs & 15
	if _genis == 0:
		_genis = 4
	_t = 40 + (attrs >> 4) * 36
	for i in _genis:
		var s := Sprites.make_sprite()
		s.position = Vector2(i * 16, -10)      # zemin çizgisi
		add_child(s)
		_parcalar.append(s)
	_alan = tehlike(Rect2(2, -20, _genis * 16 - 4, 22), "elektrik_zemin")


func _ekran_disi() -> bool:
	return global_position.x - dunya.cam.x + _genis * 16 < -40


func davran(_delta: float) -> void:
	_t -= 1
	match _evre:
		0:
			if _t <= 0 and global_position.x - dunya.cam.x < Dunya.VIEW.x:
				_evre = 1
				_t = UYAR
				dunya.ses("charge")
		1:
			if _t <= 0:
				_evre = 2
				_t = ACIK
				dunya.ses("fire_3")
		2:
			if _t % 14 == 0:
				dunya.ses("hit")
			if _t <= 0:
				_evre = 0
				_t = ates_arasi(KAPALI)
	_alan.monitorable = _evre == 2 and ACIK - _t >= 3
	_goster()


func _goster() -> void:
	sprite.visible = false
	if _isik == null and HDIsik.hd():
		_isik = HDIsik.isik_ekle(self, Color(0.55, 0.75, 1.0), 0.6 + _genis * 0.25, 0.0, Vector2(_genis * 8, -18))
	if _isik:
		# v5.32: ARKA PLAN EFEKTLERİ: SAKİN: elektrik ışığı titremez, sabit ve sönük
		_isik.energy = ((0.4 if Erisim.sakin() else 0.5 + 0.25 * Parcacik.rng.randf())) if _evre == 2 else (0.2 if _evre == 1 and Erisim.bit(_t, 2) == 0 else 0.0)
		if _evre == 2 and dunya.frame % 4 == 0:
			Parcacik.kivilcim(global_position + Vector2(Parcacik.rng.randf() * _genis * 16, -14), Vector2.UP, 2, Color(0.7, 0.85, 1.0))
	for i in _parcalar.size():
		var s: Sprite2D = _parcalar[i]
		if _evre == 2:
			Sprites.show(s, "elektrik_%d" % (((dunya.frame >> (4 if Erisim.sakin() else 1)) + i * 3) & 3), i & 1 == 1)
			s.position.x = i * 16 + (16 if i & 1 else 0)      # çapa solda: ayna kareyi bir karo sola taşır
			s.modulate = Color.WHITE
			continue
		s.position.x = i * 16
		if _evre == 1 and Erisim.bit(_t, 2) == 0:
			Sprites.show(s, "elektrik_%d" % ((i + (_t >> 3)) & 3))
			s.modulate = Color(1, 1, 1, 0.35)
		else:
			Sprites.show(s, "elektrik_kapali")
			s.modulate = Color.WHITE
