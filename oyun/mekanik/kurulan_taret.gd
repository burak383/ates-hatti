## 12.40: Mühendis'in kurduğu taret (SELECT + ATIL). 8 saniye durur, en yakın düşmana ateş eder, düşman mermilerini
## gövdesiyle karşılar; canı bitince ya da süresi dolunca söner. Havada kurulursa yere iner, hareketli zeminle taşınır.
class_name KurulanTaret
extends CharacterBody2D

const SURE := 480            # kare
const CAN := 6               # düşman mermisi
const ARA := 14              # kare, iki atış arası
const MENZIL := 200.0
const NAMLU := Vector2(0, -14)
const KUR := 14              # kare: açılma

static var _silah: SilahVerisi

var dunya
var sahip
var can := CAN
var t := 0
var aci := 0.0
var _tepme := 0
var _sars := 0
var _alan: Area2D


static func kur(o) -> void:
	if is_instance_valid(o.taret):
		o.taret.sok()
	var n := KurulanTaret.new()
	n.dunya = o.dunya
	n.sahip = o
	n.aci = PI if o.sola else 0.0
	n.position = o.global_position + Vector2(0, -2)
	o.taret = n
	o.dunya.aktorler.add_child(n)
	o.dunya.ses("lift_stop")


static func silah() -> SilahVerisi:
	if _silah == null:
		_silah = Silahlar.al(Silahlar.HIZLI).duplicate()
		_silah.renk = Color("ffc04a")
		_silah.hiz = 380.0
	return _silah


func _ready() -> void:
	z_index = 1
	collision_layer = 0
	collision_mask = Katman.maske([Katman.ZEMIN, Katman.PLATFORM, Katman.SU_ZEMIN])
	floor_snap_length = 6.0
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(12, 14)
	cs.shape = sh
	cs.position = Vector2(0, -7)
	add_child(cs)
	_alan = Kutular.alan(Rect2(-9, -19, 18, 19), Katman.OYUNCU_HASAR, [Katman.DUSMAN_VURUS])
	add_child(_alan)
	material = ShaderMaterial.new()
	material.shader = preload("res://oyun/oyuncu/hd_komando.gdshader")
	Gorunum.giydir(material, "muhendis")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _physics_process(delta: float) -> void:
	t += 1
	velocity.y = minf(velocity.y + Oyuncu.YERCEKIMI * delta, Oyuncu.EN_HIZLI_DUSUS)
	velocity.x = dunya.tekne.hiz(dunya.frame) if dunya.tekne != null and dunya.tekne.ustunde(global_position) else 0.0
	move_and_slide()
	if t >= SURE or can <= 0 or dunya.tamam or global_position.y > dunya.cam.y + Dunya.VIEW.y + 8.0:
		sok()
		return
	_tepme = maxi(0, _tepme - 1)
	_sars = maxi(0, _sars - 1)
	for a in _alan.get_overlapping_areas():
		if a is DusmanMermisi and not a.is_queued_for_deletion():
			Parcacik.kivilcim(a.global_position, Vector2.UP, 4, Color("ffd9a0"))
			a.queue_free()
			can -= 1
			_sars = 6
			dunya.ses("hit")
	if t >= KUR:
		_nisan()
	queue_redraw()


func _nisan() -> void:
	var agiz := global_position + NAMLU
	var hedef = null
	var en := MENZIL
	for e in get_tree().get_nodes_in_group("hedef"):
		var u: float = e.global_position.distance_to(agiz)
		if u < en and e.vurulabilir() and e.global_position.y < agiz.y + 26.0 and dunya.ekranda(e.global_position, 0.0):
			var q := PhysicsRayQueryParameters2D.create(agiz, e.global_position, Katman.bit(Katman.ZEMIN))
			if get_world_2d().direct_space_state.intersect_ray(q).is_empty():
				hedef = e
				en = u
	if hedef == null:
		return
	var yon: float = (hedef.global_position - agiz).angle()
	aci = rotate_toward(aci, yon, 0.16)
	if t % ARA != 0 or absf(angle_difference(aci, yon)) > 0.2:
		return
	var m := Mermi.new()
	m.position = agiz + Vector2.from_angle(yon) * 12.0
	m.kur(dunya, sahip, silah(), Vector2.from_angle(yon), false)
	dunya.aktorler.add_child(m)
	NamluAlevi.ver(dunya, m.position, yon, silah())
	dunya.ses("enemy_fire")
	_tepme = 4


func sok() -> void:
	Parcacik.duman(global_position + Vector2(0, -9), 3, Color(0.6, 0.6, 0.65, 0.6))
	Parcacik.kivilcim(global_position + Vector2(0, -9), Vector2.UP, 8, Color("ffc04a"))
	dunya.ses("vent")
	queue_free()


func _draw() -> void:
	var k := clampf(float(t) / KUR, 0.0, 1.0)
	k = 1.0 - (1.0 - k) * (1.0 - k)
	var x := (1.0 if _sars & 2 else -1.0) if _sars > 0 and not Erisim.sakin() else 0.0
	KahramanParca.ciz(self, "taret_govde", Transform2D(0.0, Vector2(1.0, k), 0.0, Vector2(x, 0)))
	var sol := absf(aci) > PI / 2
	KahramanParca.ciz(self, "taret_namlu", Transform2D(aci, Vector2(k, -k if sol else k), 0.0, NAMLU * k + Vector2(x, 0) - Vector2.from_angle(aci) * _tepme * 0.5))
	# kalan süre ve can
	var dolu := 1.0 - float(t) / SURE
	draw_rect(Rect2(-9, -27, 18, 2.4), Color("0b111c"))
	draw_rect(Rect2(-8.6, -26.6, 17.2 * dolu, 1.6), Color("ffb347") if can > 2 else Color("ff5a4a"))
