## v5.3 NEHİR GEÇİDİ: düşmanın silahlı hücumbotu (akıntıya karşı gelir).
##   attrs 0  SALDIRAN  sağdan gelir, nişanlı ateş eder; tekneye varırsa
##            çarpıp patlar (güvertedekileri vurur). 8 isabet.
##   attrs 1  ÖNCÜ      ekranın sağında teknenin önünde gider, üçlü seri
##            atar, bir süre sonra hızlanıp uzaklaşır. 10 isabet.
## Gövdesi alçakta: yatarak ya da çapraz aşağı ateşle vurulur.
extends Dusman

const GELIS := 40.0                 # px/s akıntıya karşı (dünyada)
var cins := 0
var _t := 0
var _ates := 0
var _resim: Sprite2D
var _kac := false
var _klasor := "res://assets/v53"


func kur() -> void:
	cins = clampi(attrs, 0, 1)
	can.kur(8 if cins == 0 else 10)
	puan = 800 if cins == 0 else 1200
	global_position.y = NehirOrtak.su_y(dunya, global_position.y + 8.0)
	kutular(0, Rect2(-34, -30, 66, 28), Rect2(-28, -20, 56, 16))
	govde_kutu.set_meta("sebep", "dusman_botu")
	_klasor = "res://assets/v57" if ResourceLoader.exists("res://assets/v57/dusman_botu_0.png") else "res://assets/v53"
	_resim = NehirOrtak.resim(_klasor + "/dusman_botu_0.png")
	_resim.position = Vector2(0, -9)
	add_child(_resim)
	anahtar = "-"
	_ates = ilk_ates(50)
	dunya.ses("door")


func davran(delta: float) -> void:
	_t += 1
	var tk = dunya.tekne
	var tv: float = tk.hiz(dunya.frame) if tk else 0.0
	if cins == 0:
		global_position.x -= GELIS * delta
		if tk and global_position.x - 34.0 <= tk.pruva():
			NehirOrtak.tekneye_carpti(dunya, "dusman_botu")
			dunya.puan_ekle(0)
			patla(true)
			return
	else:
		var hedef: float = dunya.cam.x + Dunya.VIEW.x - 70.0
		if _kac or _t > 60 * 9:
			_kac = true
			global_position.x += (tv + 90.0) * delta
		else:
			global_position.x = move_toward(global_position.x, hedef, (tv + 60.0) * delta)
	global_position.y = NehirOrtak.su_y(dunya, global_position.y) + sin(_t * 0.09) * 1.0
	NehirOrtak.doku_ver(_resim, _klasor + "/dusman_botu_%d.png" % ((_t >> 4) & 1))
	# ateş: namlu botun önünde (solda)
	_ates -= 1
	var sx: float = global_position.x - dunya.cam.x
	if _ates <= 0 and sx > 40 and sx < Dunya.VIEW.x - 10:
		var agiz := global_position + Vector2(-34, -20)
		if cins == 0:
			nisanla_ates(agiz, 2)
			_ates = ates_arasi(80)
		else:
			for k in 3:
				_seri.call_deferred(agiz, k * 8)
			_ates = ates_arasi(110)


func _seri(agiz: Vector2, gecikme: int) -> void:
	await get_tree().create_timer(gecikme / 60.0, false).timeout
	if is_instance_valid(self) and not olu:
		nisanla_ates(global_position + Vector2(-34, -20), 2)


func oldu() -> void:
	dunya.salla(0.2)
	patla(true)


func _ekran_disi() -> bool:
	var sx: float = global_position.x - dunya.cam.x
	return sx < -60.0 or sx > Dunya.VIEW.x + (400.0 if not _kac else 60.0)


func _ciz() -> void:
	super._ciz()
	_resim.modulate = Isabet.parlama_rengi(_parla + 1) if _parla > 0 else Color.WHITE    # v5.32
