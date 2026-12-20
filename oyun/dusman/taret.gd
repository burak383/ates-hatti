## Yer tareti: ekrana girince namlusu oyuncuya döner (sağa bakan 8 poz, sola aynalanır) ve gümüş
## mermi atar. attrs bit 0: hiç ateş etmez. Vurulunca patlar (fx_bpat + fx_duman) ve moloz kalır.
##
## v5.54: kullanıcının taret sayfası (araclar/grafik/v554/taret.py -> assets/v554/taret):
##   taret_bekle_0..2 (bekleme), taret_nisan_0..7 (düz ... dik yukarı), taret_ates_0..3 (yatay ateş),
##   taret_enkaz (moloz). Nişan: oyuncuya olan açı, en yakın pozun açısına yuvarlanır (POZ_ACI, kareden ölçüldü);
##   namlu ucu pozdan pozdan değişir (POZ_NAMLU). Namlu alevini oyunun NamluAlevi'si çizer (sayfada alev yok),
##   ölüm patlamasını fx_bpat (Dunya.patlama büyük + araç) ve fx_duman. Vuruş / gövde kutusu aynı.
##   Duvar / tavan montajı bu taret için yok (attrs yalnız bit 0; hiçbir bölümde kullanılmıyor).
extends Dusman

## Pozların açıları (derece, sağa bakarken yukarı +). poz 1 ölçümde pozdan 0'dan ayırt edilemiyor (düz, namlu
## biraz uzun): nişanda hep poz 0 seçilir, bekleme döngüsünde kullanılır.
const POZ_ACI := [0.0, 0.0, 16.9, 31.4, 37.9, 52.8, 73.8, 90.0]
## Her pozda namlu ucu (varlık köküne göre, sağa bakarken; sola bakınca x ters).
const POZ_NAMLU := [Vector2(20.9, 0.7), Vector2(19.7, 1.0), Vector2(18.0, -4.6), Vector2(16.4, -9.0),
	Vector2(16.5, -11.8), Vector2(12.3, -14.7), Vector2(5.8, -17.0), Vector2(0.7, -19.0)]
## Yatay ateş karelerinde (taret_ates_0..3) namlu ucu (tepmeyle geri gelir)
const ATES_NAMLU := [Vector2(23.4, 0.9), Vector2(24.3, 0.9), Vector2(25.2, 1.3), Vector2(24.0, 2.7)]
const DONUS := 2.0                    # derece / kare (nişan dönüş hızı)
const ATES_KARE := 3                  # ateş animasyonunun bir karesi kaç fizik karesi

var _evre := 1
var _bekle := 0
var _ang := 0.0                       # nişan: 0 sağ ... 180 sol (derece, ekran)
var _sola := false
var _poz := 0
var _tepme := -1                      # v5.39: atıştan beri kare (geri tepme)
var _tepme_yon := Vector2.ZERO
var _t := 0
var _ates_t := -1                     # yatay ateş animasyonu (poz 0)
var _enkaz := false


func kur() -> void:
	puan = 1500
	can.kur(10)
	kutular(0, Rect2(-9, 0, 18, 15), Rect2(-9, 0, 18, 15))
	hedef_kutu.monitorable = false
	govde_kutu.monitorable = false
	yere_otur()
	kod = 0x40
	_sola = oyuncu_solda()
	_ang = 180.0 if _sola else 0.0
	anahtar = "taret_bekle_0"


## Oyuncuya olan açı (0 sağ ... 180 sol); yer altı (aşağı) yön yatay sayılır.
func _istenen() -> float:
	var o = en_yakin_oyuncu()
	if o == null:
		return _ang
	var d: Vector2 = (hedef_noktasi(o) + Vector2(0, -2)) - (global_position + Vector2(0, 0.6))
	var aci := rad_to_deg(atan2(-d.y, d.x))
	if aci < 0:
		aci = 0.0 if d.x > 0 else 180.0
	return aci


## Açıya (0..180) en yakın poz (sağa bakan 0..90'a aynalanmış).
static func poz_sec(aci: float) -> int:
	var a := minf(aci, 180.0 - aci)
	var en := 0
	var fark := 999.0
	for i in POZ_ACI.size():
		if i == 1:
			continue
		var f := absf(POZ_ACI[i] - a)
		if f < fark - 0.001:
			fark = f
			en = i
	return en


func _namlu() -> Vector2:
	var n: Vector2 = POZ_NAMLU[_poz]
	if _ates_t >= 0 and _poz == 0:
		n = ATES_NAMLU[mini(_ates_t / ATES_KARE, 3)]
	return Vector2(-n.x if _sola else n.x, n.y)


func _poz_yonu() -> Vector2:
	var a := deg_to_rad(POZ_ACI[_poz])
	return Vector2(-cos(a) if _sola else cos(a), -sin(a))


func _kare_sec() -> void:
	if _enkaz:
		return
	_t += 1
	if _ates_t >= 0:
		_ates_t += 1
		if _ates_t >= 4 * ATES_KARE or _poz != 0:
			_ates_t = -1
	if _ates_t >= 0:
		anahtar = "taret_ates_%d" % mini(_ates_t / ATES_KARE, 3)
	elif _poz == 0 and _evre == 1:
		anahtar = "taret_bekle_%d" % [0, 1, 2, 1][(_t / 16) % 4]
	elif _poz == 0 and _bekle > 20:
		anahtar = "taret_bekle_%d" % [0, 1, 2, 1][(_t / 16) % 4]
	else:
		anahtar = "taret_nisan_%d" % _poz
	kod_attr = (kod_attr & ~0x40) | (0x40 if _sola else 0)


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
				_evre = 3
				_bekle = ilk_ates(0x30)
				hedef_kutu.monitorable = true
		3:
			var ist := _istenen()
			_ang = move_toward(_ang, ist, DONUS)
			# 90 civarında yüz çevirirken titremesin
			if _sola and _ang < 84.0:
				_sola = false
			elif not _sola and _ang > 96.0:
				_sola = true
			_poz = poz_sec(_ang)
			_bekle -= 1
			if _bekle > 0 or attrs & 1 or global_position.x - dunya.cam.x < 32.0:
				_kare_sec()
				return
			# namlu istenen açıdan fazla sapmışsa önce döner
			if absf(ist - _ang) > 8.0:
				_bekle = 4
				_kare_sec()
				return
			var d := _poz_yonu()
			var nm := _namlu()
			var m = dunya.dusman_mermisi(global_position + nm, d * 120.0, tur, true)
			if m:
				dunya.yonlu_ses("turret",global_position.x)
				TaretEfekt.alev(dunya, global_position + nm, d)
				_tepme = 0
				_tepme_yon = d
				if _poz == 0:
					_ates_t = 0
			_bekle = ates_arasi(0x58)
	_kare_sec()


func oldu() -> void:
	olu = true
	dunya.ses("explosion")
	var p := global_position + Vector2(0, 4)
	# v5.54: büyük patlama (fx_bpat) + kısa gecikmeli küçükler; patlama örtünce gövde molozla değişir
	dunya.patlama(p, true, true)
	for i in 3:
		get_tree().create_timer((i + 1) * 7.0 / 60.0, false, true).timeout.connect(func():
			if is_instance_valid(self):
				dunya.patlama(global_position + Vector2(randi_range(-8, 8), randi_range(-4, 10))))
	get_tree().create_timer(8.0 / 60.0, false, true).timeout.connect(func():
		if is_instance_valid(self):
			_enkaz = true
			anahtar = "taret_enkaz"
			kod_attr = 0
			renk = Color(0.8, 0.8, 0.85))
	renk = Color.WHITE
	kod = 0x40
	# v5.39: metal parçalar yay çizip düşer, kararmış gövde tüter
	sprite.position = Vector2.ZERO
	TaretEfekt.parcala(dunya, global_position + Vector2(0, 2), _vurus_yonu if _vurus_yonu != Vector2.ZERO else Vector2.UP, 12)
	if Sprites.has("fx_duman_0"):
		EfektKare.oynat(dunya.efektler, p + Vector2(0, 4), "fx_duman", 8, 7, 0, false, Color(1, 1, 1, 0.85), 1.2)
	TaretEfekt.duman_tuttur(self, Vector2(0, 2), 200)
