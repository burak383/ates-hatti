## Yer tareti: ekrana girince kapağı açılır, kubbe yükselir, namlusu
## oyuncuya döner (5 yön) ve gümüş mermi atar. attrs bit 0: hiç ateş etmez.
## Vurulunca birkaç kez patlar ve kararmış hâlde kalır.
extends Dusman

const YONLER := [Vector2(-1, 0), Vector2(-0.7071, -0.7071), Vector2(0, -1),
	Vector2(0.7071, -0.7071), Vector2(1, 0)]
const PIVOT := Vector2(0, 3)

var _evre := 1
var _bekle := 0
var _kare := 0
var _nisan := 0
var _donus := 0
var _patlama := 0
var _tepme := -1                  # v5.39: atıştan beri kare (geri tepme)
var _tepme_yon := Vector2.ZERO


func kur() -> void:
	puan = 1500
	can.kur(10)
	kutular(0, Rect2(-9, 0, 18, 15), Rect2(-9, 0, 18, 15))
	hedef_kutu.monitorable = false
	govde_kutu.monitorable = false
	yere_otur()
	kod = 0x40


func _istenen() -> int:
	var o = en_yakin_oyuncu()
	if o == null:
		return _nisan
	var d: Vector2 = (hedef_noktasi(o) + Vector2(0, -2)) - (global_position + PIVOT)
	var aci := rad_to_deg(atan2(-d.y, d.x))
	if aci < 0:
		aci = 0.0 if d.x > 0 else 180.0
	return clampi(roundi((180.0 - aci) / 45.0), 0, 4)


func davran(_delta: float) -> void:
	# v5.39: yaylı geri tepme (1-2 px, atışın tersine) ve düşük canda kızıl nabız
	if _tepme >= 0:
		_tepme += 1
		sprite.position = -_tepme_yon * TaretEfekt.tepme(_tepme)
		if _tepme > 30:
			_tepme = -1
			sprite.position = Vector2.ZERO
	if _evre == 3:
		renk = TaretEfekt.nabiz(dunya, can)
	match _evre:
		1:
			if global_position.x - dunya.cam.x < Dunya.VIEW.x - 32.0:
				_bekle = 16
				_evre = 2
				dunya.ses("door")
		2:
			_bekle -= 1
			if _bekle > 0:
				return
			_kare += 1
			kod = 0x40 + _kare
			_bekle = 8
			if _kare >= 3:
				_nisan = _istenen()
				kod = 0x43 + _nisan
				hedef_kutu.monitorable = true
				_bekle = ilk_ates(0x30)
				_evre = 3
		3:
			_donus -= 1
			var ist := _istenen()
			if ist != _nisan and _donus <= 0:
				_nisan += signi(ist - _nisan)
				_donus = 10
			kod = 0x43 + _nisan
			_bekle -= 1
			if _bekle > 0 or attrs & 1 or global_position.x - dunya.cam.x < 32.0:
				return
			if ist != _nisan:
				_bekle = 4
				return
			var d: Vector2 = YONLER[_nisan]
			var m = dunya.dusman_mermisi(global_position + PIVOT + d * 14.0, d * 120.0, tur, true)
			if m:
				dunya.ses("turret")
				TaretEfekt.alev(dunya, global_position + PIVOT + d * 15.0, d)
				_tepme = 0
				_tepme_yon = d
			_bekle = ates_arasi(0x58)


func oldu() -> void:
	olu = true
	dunya.ses("explosion")
	for i in 4:
		get_tree().create_timer(i * 7.0 / 60.0, false, true).timeout.connect(func():
			if is_instance_valid(self):
				dunya.patlama(global_position + Vector2(randi_range(-8, 8), randi_range(-4, 10))))
	kod = 0x40
	renk = Color(0.45, 0.45, 0.5)
	# v5.39: metal parçalar yay çizip düşer, kararmış gövde tüter
	sprite.position = Vector2.ZERO
	TaretEfekt.parcala(dunya, global_position + Vector2(0, 2), _vurus_yonu if _vurus_yonu != Vector2.ZERO else Vector2.UP, 12)
	TaretEfekt.duman_tuttur(self, Vector2(0, 2), 200)
