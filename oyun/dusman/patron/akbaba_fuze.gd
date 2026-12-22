## Patron roketi: bölmeden ileri çıkar, sonra dönüp yerde kırmızıyla
## işaretli noktaya dalar ve patlar. Tek atış düşürür. Doğurulunca
## `velocity` (px/s), `hedef` ve `hiz` (px/kare) verilir.
extends Dusman

var hedef := Vector2.ZERO
var hiz := 2.8
var _t := 0
var _isaret: ColorRect
var _patlama := -1


func kur() -> void:
	puan = 200
	kutular(0, Rect2(-6, -4, 12, 8), Rect2(-6, -4, 12, 8))
	govde_kutu.set_meta("sebep", "akbaba_fuze")
	_isaret = ColorRect.new()
	_isaret.top_level = true
	_isaret.color = Color("ff3040")
	_isaret.size = Vector2(18, 3)
	_isaret.visible = false
	add_child(_isaret)


func _ekran_disi() -> bool:
	var s: Vector2 = global_position - dunya.cam
	return s.x < -60 or s.x > Dunya.VIEW.x + 60 or s.y > Dunya.VIEW.y + 30


func davran(delta: float) -> void:
	_t += 1
	if _patlama >= 0:
		_patlama += 1
		if _patlama == 5:
			govde_kutu.monitorable = false
		var i := _patlama / 5
		if i >= Patlama.YUVARLAK.size():
			queue_free()
			return
		sprite.rotation = 0
		anahtar = ""
		kod = Patlama.YUVARLAK[i] if Ayar.evren != 64 else 0      # HD: boyalı patlama başta bir kez doğar
		kod_attr = 2
		return
	_isaret.visible = hedef != Vector2.ZERO and Erisim.bit(_t, 2) == 0
	_isaret.global_position = hedef + Vector2(-9, 4)
	var v := velocity * delta
	if _t < 16:
		v.y += 0.04
		v *= 0.98
	else:
		v = v.lerp((hedef - global_position).normalized() * hiz, 0.09)
	velocity = v / delta
	position += v
	anahtar = "akbaba_roket_%d" % ((_t >> 1) & 1)
	sprite.rotation = velocity.angle()
	if (_t > 16 and global_position.y >= hedef.y - 2) or (_t > 10 and dunya.fizik.kod_px(global_position + Vector2(0, 2)) != 0) or _t > 260:
		_patla_fuze()


func _patla_fuze() -> void:
	_isaret.visible = false
	_patlama = 0
	if Ayar.evren == 64:
		dunya.patlama(global_position + Vector2(0, -6))
	olu = true
	hedef_kutu.set_deferred("monitorable", false)
	remove_from_group("hedef")
	Kutular.boyutla(govde_kutu, Rect2(-12, -18, 24, 22))
	dunya.salla(3 / 60.0)
	dunya.ses("explosion")


func _physics_process(delta: float) -> void:
	# patlama sürerken de davran() çalışsın (temel sınıf ölüyü durdurur)
	if _patlama >= 0:
		davran(delta)
		_ciz()
		return
	super._physics_process(delta)


func oldu() -> void:
	_isaret.visible = false
	patla(true)
