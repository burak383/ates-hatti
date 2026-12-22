## Hidrolik pres: tavandan sarkar ("}" altındaki hücrede), aşağıdaki zemine
## defalarca iner. İnmeden önce titrer ve tıslar: yukarıdayken geç.
## Yok edilemez. attrs: başlama gecikmesi (yarım saniye adımlarla).
extends Dusman

const BEKLE := 96
const UYAR := 26
const DUS_HIZ := 7.0
const ALTTA := 28
const KALK_HIZ := 1.0
const BAS_H := 22.0

var _tepe := 0.0
var _dip := 0.0
var _bas_y := 0.0
var _evre := 0
var _t := 0
var _kolon: Sprite2D
var _bas: Sprite2D
var _alan: Area2D


func kur() -> void:
	can.zirhli = true
	var cx := floorf(global_position.x / 16.0)
	var cy := floorf(global_position.y / 16.0)
	global_position = Vector2(cx * 16.0 - 8.0, cy * 16.0)
	_tepe = global_position.y + 2.0
	var y := cy + 1
	while y < cy + 14 and dunya.col_at(cx * 16 + 8, y * 16 + 8) == 0:
		y += 1
	_dip = y * 16.0 + 6.0 - BAS_H
	_bas_y = _tepe
	_t = 30 + attrs * 30
	_kolon = Sprite2D.new()
	Sprites.mekanik_ver(_kolon, "pres_kolon")
	_kolon.centered = false
	_kolon.region_enabled = true
	_kolon.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(_kolon)
	_bas = Sprite2D.new()
	Sprites.mekanik_ver(_bas, "pres_bas")
	_bas.centered = false
	add_child(_bas)
	if Ayar.evren == 64:      # tavan bağlantısı: ekranın üstünden gelen iki kiriş ve plaka
		var baglanti := Node2D.new()
		baglanti.draw.connect(func():
			for x in [4, 24]:
				CizHD.levha(baglanti, Rect2(x, -96, 4, 96), Color("6d7894"), Color("3a4260"), 0.4)
			CizHD.levha(baglanti, Rect2(0, -5, 32, 7), Color("8f9bbb"), Color("454e6e"), 1.2))
		add_child(baglanti)
	_alan = tehlike(Rect2(3, 0, 26, BAS_H + 2), "pres")


func _ekran_disi() -> bool:
	return global_position.x - dunya.cam.x < -64


func _gorunur() -> bool:
	var sx: float = global_position.x - dunya.cam.x
	return sx > -32 and sx < Dunya.VIEW.x + 16


func davran(_delta: float) -> void:
	_t -= 1
	match _evre:
		0:
			if _t <= 0:
				_evre = 1
				_t = UYAR
				if _gorunur():
					dunya.ses("charge")
		1:
			if _t <= 0:
				_evre = 2
		2:
			_bas_y = minf(_dip, _bas_y + DUS_HIZ)
			if _bas_y >= _dip:
				_evre = 3
				_t = ALTTA
				if _gorunur():
					dunya.ses("slam")
					dunya.salla(8 / 60.0)
					Parcacik.duman(Vector2(global_position.x + 16, _dip + BAS_H), 6)
					EfektKare.oynat(dunya.efektler, Vector2(global_position.x + 16, _dip + BAS_H), "fx_toz", 6, 4, 8, false,
						Color(1, 1, 1, 0.9), 1.2)    # v5.54: pres darbesi tozu
					Parcacik.kivilcim(Vector2(global_position.x + 16, _dip + BAS_H), Vector2(0, -1), 5)
		3:
			if _t <= 0:
				_evre = 4
		4:
			_bas_y = maxf(_tepe, _bas_y - KALK_HIZ)
			if _bas_y <= _tepe:
				_evre = 0
				_t = ates_arasi(BEKLE)
	_alan.monitorable = _evre == 2 or (_evre == 3 and _t > ALTTA - 10)
	var sallan := 1.0 if _evre == 1 and (_t >> 1) & 1 else 0.0
	var boy := maxf(0.0, _bas_y - global_position.y)
	Kutular.boyutla(_alan, Rect2(3, boy, 26, BAS_H + 2))
	_kolon.position = Vector2(sallan, 0)
	_kolon.region_rect = Rect2(0, 0, 32, boy)
	_kolon.visible = boy > 0.5
	_bas.position = Vector2(sallan, boy)
	anahtar = "-"
