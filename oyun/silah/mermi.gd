## v5 motoru: oyuncu mermisi. Area2D: düşmanın HasarKutusu'na değince
## vurur, zemine değince patlar. Davranışı silahın türüne göre: düz, lazer
## (arka arkaya dizilen parçalar), alev (dalgalanan), güdümlü (en yakın
## hedefe döner), roket (hızlanır, patlayınca çevresini vurur).
class_name Mermi
extends Area2D

const ROKET_SON_HIZ := 336.0
const ROKET_IVME := 320.0
const GUDUM_DONUS := 6.6            # rad/s
const ROKET_ALAN := 36.0

var dunya
var sahip                            # ateş eden oyuncu
var veri: SilahVerisi
var hiz := Vector2.ZERO
var hasar := 1
var kizgin := false
var bekle := 0.0                     # lazer parçası: sırası gelene kadar gizli
var omur := 0.0
var hedef: Node2D = null
var _parlak: Sprite2D
var _bitti := false


func kur(d, s, v: SilahVerisi, yon: Vector2, k: bool, gecikme := 0.0) -> void:
	dunya = d
	sahip = s
	veri = v
	hiz = yon.normalized() * v.hiz
	hasar = v.hasar + (1 if k else 0)
	kizgin = k
	bekle = gecikme
	collision_layer = Katman.bit(Katman.OYUNCU_MERMI)
	collision_mask = Katman.maske([Katman.DUSMAN_HASAR, Katman.ZEMIN])
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 3.0 if v.tur != "alev" else 6.0
	cs.shape = sh
	add_child(cs)
	_parlak = Parlak.sprite()
	add_child(_parlak)
	area_entered.connect(_alana_degdi)
	body_entered.connect(func(_b): patla())
	visible = bekle <= 0.0
	monitoring = bekle <= 0.0


func _physics_process(delta: float) -> void:
	if _bitti:
		return
	if bekle > 0.0:
		bekle -= delta
		if bekle <= 0.0:
			visible = true
			monitoring = true
		return
	omur += delta
	match veri.tur:
		"gudumlu":
			_gudum(delta)
			if omur > 1.8:
				queue_free()
		"roket":
			hiz = hiz.normalized() * minf(ROKET_SON_HIZ, hiz.length() + ROKET_IVME * delta)
	position += hiz * delta
	# bir alana girip de henüz vurmadıysa (patronun kaba kutusu) her kare yeniden dene
	for a in get_overlapping_areas():
		_alana_degdi(a)
		if _bitti:
			return
	if not dunya.ekranda(global_position, 8.0):
		queue_free()
		return
	Parlak.goster(_parlak, veri.parlak, hiz)
	if veri.tur == "alev":
		_parlak.scale = Vector2.ONE * (1.0 + 0.15 * sin(omur * 48.0))
	if kizgin:
		_parlak.modulate = Color(1.0, 0.62, 0.38)


func _alana_degdi(a: Area2D) -> void:
	if _bitti:
		return
	var hk = a.get_meta("hasar_kutusu", null)
	if hk == null or not is_instance_valid(hk):
		return
	if hk.vur(hasar, self):
		dunya.isabet += 1
		if dunya.denetci and hk is Dusman:
			dunya.denetci.dusman_vuruldu(dunya, hk)
		patla()


func patla() -> void:
	if _bitti:
		return
	_bitti = true
	if veri.tur == "roket":
		dunya.patlama(global_position, true)
		for a in dunya.alan_icindeki_hedefler(global_position, ROKET_ALAN):
			a.vur(1, self)
	else:
		dunya.kivilcim(global_position)
	queue_free()


func _gudum(delta: float) -> void:
	if hedef == null or not is_instance_valid(hedef):
		hedef = dunya.en_yakin_hedef(global_position, hiz, 260.0)
	if hedef == null:
		return
	var istenen := (hedef.global_position - global_position).angle()
	var a := hiz.angle()
	a += clampf(wrapf(istenen - a, -PI, PI), -GUDUM_DONUS * delta, GUDUM_DONUS * delta)
	hiz = Vector2.from_angle(a) * veri.hiz
