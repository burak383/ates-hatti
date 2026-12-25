## Sinyal kirişi (tren hattı): yaklaşınca ekranın sağ kenarında kırmızı "!"
## yanıp söner, sonra baş hizasında alçak bir çelik kiriş sağdan süpürür.
## Altından yatarak geçilir. Yok edilemez.
## 12.36: kiriş en yakın oyuncunun bastığı yüksekliğe iner; platformda duran da yatarak kurtulur.
extends Dusman

const HIZ := 300.0
const KILIT_UZAKLIK := 80.0    # bundan yakında yükseklik artık değişmez

var _t := 0
var _evre := 0
var _zemin := 0.0
var _isaret: Yazi
var _dikme: ColorRect
var _alan: Area2D


func kur() -> void:
	can.zirhli = true
	yere_otur(0)
	_zemin = floorf((global_position.y + 15.0) / 16.0) * 16.0
	_isaret = Yazi.new()
	_isaret.text = "!"
	_isaret.boyut = Yazi.BUYUK
	_isaret.color = Color("ff4a3a")
	_isaret.top_level = true
	_isaret.visible = false
	add_child(_isaret)
	_dikme = ColorRect.new()
	_dikme.color = Color(0.17, 0.18, 0.23)
	_dikme.color.a = 0.0
	_dikme.draw.connect(func(): CizHD.levha(_dikme, Rect2(0, -4, 8, _dikme.size.y + 7), Color(0.36, 0.39, 0.48), Color(0.2, 0.22, 0.3), 0.6))
	_dikme.top_level = true
	_dikme.visible = false
	add_child(_dikme)
	_alan = tehlike(Rect2(0, 0, 1, 1), "kiris")


func _ekran_disi() -> bool:
	return _evre == 2 and global_position.x - dunya.cam.x < -60


func _yuksekligi_sec() -> void:
	var o = en_yakin_oyuncu()
	if o and o.is_on_floor() and (_evre == 1 or global_position.x - o.global_position.x > KILIT_UZAKLIK):
		_zemin = move_toward(_zemin, o.global_position.y - 5.0, 4.0)
		if _evre == 2:
			global_position.y = _zemin - 25.0


func davran(delta: float) -> void:
	if _evre > 0:
		_yuksekligi_sec()
	match _evre:
		0:
			var o = en_yakin_oyuncu()
			if o and global_position.x - o.global_position.x < 230:
				_evre = 1
				_t = 56 if Ayar.zorluk == Ayar.ZOR else 84
				dunya.ses("warning")
		1:
			_t -= 1
			_isaret.visible = Erisim.bit(_t, 3) == 0
			_isaret.position = Vector2(dunya.cam.x + Dunya.VIEW.x - 22, _zemin - 44)
			if _t <= 0:
				_isaret.visible = false
				_evre = 2
				global_position = Vector2(dunya.cam.x + Dunya.VIEW.x + 30, _zemin - 25)
				_alan.monitorable = true
				dunya.ses("dash")
		2:
			global_position.x -= HIZ * delta
	sprite.visible = _evre == 2
	_dikme.visible = _evre == 2
	if _evre == 2:
		_dikme.position = Vector2(global_position.x - 4, dunya.cam.y - 4)
		_dikme.size = Vector2(8, global_position.y - 8 - dunya.cam.y + 4)
		var ust: float = dunya.cam.y - 10 - global_position.y
		Kutular.boyutla(_alan, Rect2(-22, ust, 44, _zemin - 15.0 - dunya.cam.y + 10))
		anahtar = "kiris_%d" % (Erisim.bit(dunya.frame, 3))
	else:
		anahtar = "-"
