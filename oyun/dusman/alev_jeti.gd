## Alev jeti: rafineri zeminindeki bir ağız. Tüter, kıvılcım saçar, sonra
## bir saniye kadar yükselen bir alev sütunu püskürtür. Yok edilemez.
## attrs: evre (x 24 kare).
extends Dusman

const DINLEN := 110
const UYAR := 42
const YAN := 64

var _t := 0
var _evre := 0
var _alev: Sprite2D
var _alan: Area2D
var _isik: PointLight2D


func kur() -> void:
	can.zirhli = true
	yere_otur(0)
	global_position.y = floorf((global_position.y + 15.0) / 16.0) * 16.0
	_t = 30 + attrs * 24
	_alev = Sprites.make_sprite()
	add_child(_alev)
	_alan = tehlike(Rect2(-6, -62, 12, 62), "alev_jeti")
	anahtar = "jet_agiz"
	sprite.position.y = -10.0      # zemin çizgisi


func _ekran_disi() -> bool:
	return global_position.x - dunya.cam.x < -64


func davran(_delta: float) -> void:
	_t -= 1
	match _evre:
		0:
			if _t <= 0 and global_position.x - dunya.cam.x < Dunya.VIEW.x - 8:
				_evre = 1
				_t = UYAR
				dunya.ses("gas")
		1:
			if _t % 6 == 0:
				dunya.patlama(global_position + Vector2(randf_range(-6, 6), -14 - randf() * 6))
			if _t <= 0:
				_evre = 2
				_t = YAN
				dunya.ses("fire_4")
				dunya.salla(0.05)
		2:
			if _t <= 0:
				_evre = 0
				_t = ates_arasi(DINLEN)
	var boy := 62.0 * clampf(_t / 14.0, 0.0, 1.0) if _t < 14 else 62.0
	_alan.monitorable = _evre == 2 and YAN - _t >= 4
	Kutular.boyutla(_alan, Rect2(-6, -maxf(boy, 1.0), 12, maxf(boy, 1.0)))
	_alev.visible = _evre == 2
	if _isik == null and HDIsik.hd():
		_isik = HDIsik.isik_ekle(self, Color(1.0, 0.55, 0.2), 1.3, 0.0, Vector2(0, -30))
	if _isik:
		_isik.energy = (1.3 + 0.2 * sin(dunya.frame * 0.9)) if _evre == 2 else (0.25 if _evre == 1 else 0.0)
		if _evre == 2 and dunya.frame % 3 == 0:
			Parcacik.kor(global_position + Vector2(0, -40), 1)
	if _evre == 2:
		Sprites.show(_alev, "jet_alev_%d" % ((dunya.frame >> 2) & 3))
		var k := clampf(_t / 14.0, 0.2, 1.0) if _t < 14 else minf(1.0, (YAN - _t) / 6.0 + 0.3)
		_alev.scale = Vector2(1.0, k)
		_alev.position = Vector2(0, -12)
