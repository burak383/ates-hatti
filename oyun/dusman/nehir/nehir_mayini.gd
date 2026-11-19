## v5.3 NEHİR GEÇİDİ: suda yüzen engeller. Tekne çarparsa patlar ve
## güvertedekileri vurur; önceden vurup patlatılmalı (yatarak ya da çapraz
## aşağı ateşle).
##   attrs 0  MAYIN  2 isabet
##   attrs 1  VARİL  4 isabet; patlayınca yakındaki düşmanlara da vurur
extends Dusman

var cins := 0
var _y0 := 0.0
var _t := 0
var _resim: Sprite2D


func kur() -> void:
	cins = clampi(attrs, 0, 1)
	can.kur(2 if cins == 0 else 4)
	puan = 300 if cins == 0 else 500
	_y0 = NehirOrtak.su_y(dunya, global_position.y + 8.0) - 6.0
	global_position.y = _y0
	_t = randi() % 60
	kutular(0, Rect2(-10, -14, 20, 24), Rect2(-7, -8, 14, 14))
	govde_kutu.set_meta("sebep", "mayin" if cins == 0 else "varil")
	_resim = NehirOrtak.resim("res://assets/v53/%s.png" % ("mayin" if cins == 0 else "varil"))
	add_child(_resim)
	anahtar = "-"


func davran(_delta: float) -> void:
	_t += 1
	global_position.y = _y0 + sin(_t * 0.07) * 1.5
	_resim.rotation = sin(_t * 0.05) * 0.12
	var tk = dunya.tekne
	if tk and global_position.x <= tk.pruva() and global_position.x >= tk.global_position.x - 8.0:
		NehirOrtak.tekneye_carpti(dunya, govde_kutu.get_meta("sebep"))
		_patlat()
	elif global_position.x - dunya.cam.x < Dunya.VIEW.x - 20:
		NehirOrtak.ipucu(dunya, "mayin", "YÜZEN MAYIN: YATARAK VUR")


func oldu() -> void:
	_patlat()


func _patlat() -> void:
	if cins == 1:
		# varil: çevresindeki düşmanlara da vurur
		for e in dunya.get_tree().get_nodes_in_group("hedef"):
			if e != self and is_instance_valid(e) and e.has_method("vur") \
					and e.global_position.distance_to(global_position) < 56.0:
				e.vur(4)
	dunya.salla(0.25)
	patla(true)


func _ciz() -> void:
	super._ciz()
	_resim.modulate = Isabet.parlama_rengi(_parla + 1) if _parla > 0 else Color.WHITE    # v5.32
