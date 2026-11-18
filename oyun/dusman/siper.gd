




## Kum torbası ardındaki nişancı: siper ona dokunmayı zararsız kılar,
## başını kaldırıp ikişer atar.
extends Dusman

enum { GIZLI, KALK, NISAN, ATES, IN }


const HD_SET:= ["c", "k", "m", "o", "t", "u", "x", "z"]
const HD_YER:= Vector2(9, -1)
const HD_KESIM:= -2.0
const HD_NAMLU:= Vector2(24, -11)

const TEK_KESIM:= { "": 1.0, "e": 1.0, "f": 1.0, "n": -2.0 }
const TEK_NAMLU:= Vector2(13, 1)
const KALKIS:= 8
const INIS:= 6

var _evre:= GIZLI
var _t:= 0
var _atis := 0
var _alev:= 0
var _hd:= false
var _kesim:= 1.0
var _torba: Sprite2D
var _torba_anahtar:= ""
var _kutu_ust:= INF


func kur() -> void:
	puan = 800
	can.kur(5)
	kutular(4)
	govde_kutu.monitorable = false
	var ds: String = dunya.dusman_seti
	_hd = ds in HD_SET
	_kesim = HD_KESIM if _hd else float(TEK_KESIM.get(ds, 1.0))
	_torba_anahtar = (ds if ds != "" else "e") + "_26t_1"
	kod = 39 if _hd else 38
	yere_otur()
	if Sprites.has(_torba_anahtar):
		_torba = Sprites.make_sprite()
		add_child(_torba)
	_t = ilk_ates(48) + randi() % 24
	_evre = GIZLI


func davran(_delta: float) -> void:
	kod_attr = 0x01 | (0x40 if oyuncu_solda() else 0)
	if _alev > 0:
		_alev -= 1
	_t -= 1
	if _t > 0:
		return
	match _evre:
		GIZLI:
			_evre = KALK
			_t = KALKIS
		KALK:
			_evre = NISAN
			_t = 10 + randi() % 12
		NISAN:
			_evre = ATES
			_atis = 0
			_t = 0
			_ates()
		ATES:
			if _atis < 2:
				_ates()
			else:
				_evre = IN
				_t = INIS
		IN:
			_evre = GIZLI
			_t = ates_arasi(72) + randi() % 30


func _ates() -> void:
	var sol:= kod_attr & 64 != 0
	var n: Vector2 = HD_NAMLU if _hd else TEK_NAMLU
	nisanla_ates(global_position + Vector2(-n.x if sol else n.x, n.y), 2)
	_alev = 5
	_atis += 1
	_t = 16 if _atis < 2 else 14



func vur(miktar: int, kaynak = null) -> bool:
	if not olu and _torba != null and _evre == GIZLI:
		if hedef_kutu == null or not hedef_kutu.monitorable:
			return false
		dunya.ses("hit")
		Parcacik.kivilcim(global_position + Vector2(0, -4), Vector2.UP, 4, Color(1.0, 0.9, 0.6))
		return true
	return super(miktar, kaynak)


func _ciz() -> void:
	if _hd and not olu:
		kod = 36 if _alev > 0 else 39
	super._ciz()
	if _torba == null:
		return
	var sol := kod_attr & 0x40 != 0
	if not olu:
		Sprites.show(_torba, _torba_anahtar, sol)
	if not sprite.visible:
		return
	var yer: Vector2 = HD_YER if _hd else Vector2.ZERO
	if olu and _hd:
		sprite.position = Vector2(-yer.x if sol else yer.x, yer.y)
		return

	var derin: float = _kesim - (yer.y + sprite.offset.y)
	var dy:= 0.0
	match _evre:
		GIZLI:
			dy = derin
		KALK:
			dy = derin * float(_t) / KALKIS
		IN:
			dy = derin * (1.0 - float(_t) / INIS)
	if olu:
		dy = 0.0
	sprite.position = Vector2(-yer.x if sol else yer.x, yer.y + dy)
	var ust: float = sprite.position.y + sprite.offset.y
	var r: Rect2 = sprite.region_rect if sprite.region_enabled \
			else Rect2(Vector2.ZERO, sprite.texture.get_size())
	var gorunur:= clampf(_kesim - ust, 0.0, r.size.y)
	if gorunur < 1.0:
		sprite.visible = false
	else:
		sprite.region_enabled = true
		sprite.region_rect = Rect2(r.position, Vector2(r.size.x, gorunur))
	if olu:
		return

	var kutu_ust: float = minf(-5.0, ust) if gorunur >= 4.0 else -5.0
	if kutu_ust != _kutu_ust:
		_kutu_ust = kutu_ust
		Kutular.boyutla(hedef_kutu, Rect2(-16, kutu_ust, 32, 14.0 - kutu_ust))


func oldu() -> void:
	if _torba != null:

		var g:= _torba.global_position
		_torba.top_level = true
		_torba.global_position = g
		_torba.reset_physics_interpolation()
	dusus_baslat(36 if _hd else 38)
